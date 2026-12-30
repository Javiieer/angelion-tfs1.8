#include "../otpch.h"

#include "../chat.h"
#include "../condition.h"
#include "../configmanager.h"
#include "../container.h"
#include "../database.h"
#include "../databasemanager.h"
#include "../depotchest.h"
#include "../events.h"
#include "../game.h"
#include "../globalevent.h"
#include "../house.h"
#include "../housetile.h"
#include "../inbox.h"
#include "../iologindata.h"
#include "../iomapserialize.h"
#include "../item.h"
#include "../kv/kv.h"
#include "../logger.h"
#include "../player.h"
#include "../save_manager.h"
#include "../scriptmanager.h"
#include "../stash.h"
#include "../tasks.h"
#include "../thread_pool.h"
#include "../tile.h"
#include "../vocation.h"
#include "disposable_database.h"
#include "test_support.h"

#include <atomic>
#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <future>
#include <iostream>
#include <thread>

extern Game g_game;
extern Vocations g_vocations;
extern Chat* g_chat;
extern Events* g_events;
extern GlobalEvents* g_globalEvents;

struct MapHousePersistenceTestAccess
{
	static void setStatus(MapLoadStatus status) { g_game.map.houseLoadStatus = status; }
};

struct ConditionReloadTestAccess
{
	static void activate(Player& player)
	{
		for (auto& condition : player.storedConditionList) {
			CHECK(player.addCondition(std::move(condition)));
		}
		player.storedConditionList.clear();
	}
};

struct TaskReactorTestAccess
{
	static void runOnceAsOwner(TaskReactor& reactor)
	{
		const auto previous = TaskReactor::currentReactor;
		TaskReactor::currentReactor = &reactor;
		reactor.runOnce();
		TaskReactor::currentReactor = previous;
	}
};

struct SaveManagerTestAccess
{
	static bool writeWal(SaveManager& manager, uint32_t guid, IOLoginData::PlayerSaveSnapshot& snapshot)
	{
		return manager.savePendingFlushToDB(guid, snapshot);
	}

	static void retainForRecovery(SaveManager& manager, uint32_t guid,
	                              const IOLoginData::PlayerSaveSnapshot& snapshot, bool confirmed)
	{
		const auto source = confirmed ? SaveManager::RecoverySource::WalConfirmed : SaveManager::RecoverySource::RamOnly;
		manager.retainedFailures.try_emplace(guid, snapshot, source);
		manager.failedRecoveryGuids.insert(guid);
	}

	static bool hasPendingQueued(const SaveManager& manager, uint32_t guid)
	{
		return manager.pendingFlushes.contains(guid);
	}

	static void injectStuckSaveCycle(SaveManager& manager, uint32_t guid)
	{
		manager.saving.store(true, std::memory_order_release);
		manager.pendingSaveFlushes.fetch_add(1, std::memory_order_release);
		manager.flushInFlight.insert(guid);
	}

	static void clearStuckSaveCycle(SaveManager& manager, uint32_t guid)
	{
		manager.flushInFlight.erase(guid);
		manager.pendingSaveFlushes.store(0, std::memory_order_release);
		manager.saving.store(false, std::memory_order_release);
	}
};

namespace {

constexpr uint32_t ACCOUNT_EMPTY = 910001;
constexpr uint32_t ACCOUNT_DATA_A = 910002;
constexpr uint32_t ACCOUNT_DATA_B = 910003;
constexpr uint32_t PLAYER_A = 910011;
constexpr uint32_t PLAYER_B = 910012;
constexpr uint32_t HOUSE_ID = 9101;

uint64_t queryNumber(std::string_view query)
{
	auto row = Database::getInstance().storeQuery(query);
	CHECK(row != nullptr);
	return row->getNumber<uint64_t>("value");
}

void execSql(std::string_view query)
{
	CHECK(Database::getInstance().executeQuery(query));
}

void dispatch(const std::function<void()>& callback)
{
	std::exception_ptr failure;
	bool ran = false;
	CHECK(g_dispatcher.addTask([&] {
		ran = true;
		try {
			callback();
		} catch (...) {
			failure = std::current_exception();
		}
	}));
	TaskReactorTestAccess::runOnceAsOwner(g_reactor);
	CHECK(ran);
	if (failure) {
		std::rethrow_exception(failure);
	}
}

void drainReactorUntil(const std::function<bool()>& done, size_t maxMillis = 5000)
{
	for (size_t i = 0; i < maxMillis && !done(); ++i) {
		TaskReactorTestAccess::runOnceAsOwner(g_reactor);
		std::this_thread::sleep_for(std::chrono::milliseconds(1));
	}
	CHECK(done());
}

void initPlayer(Player& player, uint32_t guid, std::string_view name, uint32_t townId)
{
	player.setGUID(guid);
	player.setName(name);
	player.setGroup(g_game.groups.getSharedGroup(1));
	player.setTown(g_game.map.towns.getSharedTown(townId));
	CHECK(player.setVocation(0));
	player.setBankBalance(1000);
	player.setLastDepotId(townId);
}

struct RuntimeGuard
{
	~RuntimeGuard()
	{
		g_threadPool.shutdown();
		g_dispatcher.stop();
		g_reactor.drain();
		g_dispatcher.shutdown();
		shutdownLogger();
	}
};

struct WorldEventsGuard
{
	GlobalEvents globalEvents;
	Events events;
	Chat chat;
	GlobalEvents* previousGlobalEvents = g_globalEvents;
	Events* previousEvents = g_events;
	Chat* previousChat = g_chat;
	WorldEventsGuard()
	{
		g_globalEvents = &globalEvents;
		g_events = &events;
		g_chat = &chat;
	}
	~WorldEventsGuard()
	{
		g_globalEvents = previousGlobalEvents;
		g_events = previousEvents;
		g_chat = previousChat;
	}
};

} // namespace

TEST_CASE(save_system_audit_database_regressions)
{
	connectDisposableDatabase();
	CHECK(initLogger());
	const auto root = std::filesystem::path(__FILE__).parent_path().parent_path().parent_path();
	std::filesystem::current_path(root);

	CHECK(ScriptingManager::getInstance().loadPreItems());
	CHECK(Item::items.loadFromOtb("data/items/items.otb"));
	CHECK(Item::items.loadFromXml());
	CHECK(g_vocations.loadFromXml());
	CHECK(g_game.groups.load());

	auto town = std::make_shared<Town>(1);
	town->setName("AuditTown");
	town->setTemplePos(Position(100, 100, 7));
	g_game.map.towns.addTown(1, town);

	g_dispatcher.start();
	g_threadPool.start(1);
	RuntimeGuard runtime;
	WorldEventsGuard world;

	// Seed accounts and players in the disposable database.
	execSql(fmt::format("INSERT IGNORE INTO `accounts` (`id`, `name`, `password`) VALUES "
	                    "({}, 'audit_acc_empty', 'x'), ({}, 'audit_acc_a', 'x'), ({}, 'audit_acc_b', 'x')",
	                    ACCOUNT_EMPTY, ACCOUNT_DATA_A, ACCOUNT_DATA_B));
	execSql(fmt::format("INSERT IGNORE INTO `players` (`id`, `name`, `account_id`, `town_id`, `conditions`) VALUES "
	                    "({}, 'AuditPlayerA', {}, 1, ''), ({}, 'AuditPlayerB', {}, 1, '')",
	                    PLAYER_A, ACCOUNT_DATA_A, PLAYER_B, ACCOUNT_DATA_B));

	auto playerA = std::make_shared<Player>(nullptr);
	initPlayer(*playerA, PLAYER_A, "AuditPlayerA", 1);
	playerA->setID();

	// Shadow only this disposable session. No real WAL rows are replayed by these failure probes.
	dispatch([&] {
		SaveManager recovery;
		execSql("CREATE TEMPORARY TABLE player_save_async_pending (guid INT)");
		CHECK(!recovery.recoverPendingFlushes());
		execSql("DROP TEMPORARY TABLE player_save_async_pending");
		execSql("CREATE TEMPORARY TABLE player_save_async_pending (guid INT, query_index INT, query_text TEXT)");
		CHECK(recovery.recoverPendingFlushes());
		execSql("DROP TEMPORARY TABLE player_save_async_pending");
	});

	// Only the disposable fixture. Exercise the stored-condition path without a map or a client.
	dispatch([&] {
		constexpr uint32_t attributePlayer = 910013;
		execSql(fmt::format("INSERT INTO players (id, name, account_id, town_id, conditions) "
		                    "VALUES ({}, 'AuditAttributes', {}, 1, '')", attributePlayer, ACCOUNT_DATA_A));
		ConditionAttributes effect(CONDITIONID_DEFAULT, CONDITION_ATTRIBUTES, 3'596'000, true, 7123);
		CHECK(effect.setParam(CONDITION_PARAM_STAT_MAGICPOINTS, 5));
		PropWriteStream stream;
		effect.serialize(stream);
		stream.write<uint8_t>(CONDITIONATTR_END);
		const std::string canonical(stream.getStream());
		auto legacy = canonical;
		CHECK(legacy.size() >= 21);
		for (size_t pos = legacy.size() - 21; pos < legacy.size() - 1; pos += 5) {
			CHECK(legacy[pos] == CONDITIONATTR_EXPERIENCERATE);
			legacy[pos] = CONDITIONATTR_SPECIALSKILLS;
		}
		const auto seed = [&](std::string_view bytes) {
			execSql(fmt::format("UPDATE players SET maglevel=5, conditions={} WHERE id={}",
			                    Database::getInstance().escapeString(bytes), attributePlayer));
		};
		const auto unchanged = [&](std::string_view bytes) {
			auto row = Database::getInstance().storeQuery(fmt::format("SELECT conditions FROM players WHERE id={}", attributePlayer));
			CHECK(row && row->getString("conditions") == bytes);
		};
		const auto broken = canonical + legacy.substr(0, legacy.size() - 1);
		seed(broken);
		for (bool deferred : {true, false}) {
			Player partial(nullptr);
			CHECK(!IOLoginData::loadPlayerById(&partial, attributePlayer, deferred));
			CHECK(partial.isLoading() && !IOLoginData::buildPlayerSave(&partial));
			unchanged(broken);
		}
		seed(legacy);
		{
			Player offline(nullptr);
			CHECK(IOLoginData::loadPlayerById(&offline, attributePlayer));
			auto pending = IOLoginData::buildPlayerSave(&offline);
			CHECK(pending && IOLoginData::flushPlayerSave(*pending));
			unchanged(legacy);
		}
		for (int pass = 0; pass < 2; ++pass) {
			Player fresh(nullptr);
			CHECK(IOLoginData::loadPlayerById(&fresh, attributePlayer));
			CHECK(fresh.getMagicLevel() == 5);
			ConditionReloadTestAccess::activate(fresh);
			auto restored = fresh.getCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, 7123);
			CHECK(restored && restored->getTicks() == 3'596'000);
			CHECK(fresh.getBaseMagicLevel() == 5 && fresh.getMagicLevel() == 10);
			auto snapshot = IOLoginData::buildPlayerSave(&fresh);
			CHECK(snapshot && IOLoginData::flushPlayerSave(*snapshot));
			unchanged(canonical);
		}
		execSql(fmt::format("DELETE FROM players WHERE id={}", attributePlayer));
	});

	// Each temporary table hides a single collection for this connection only.
	dispatch([&] {
		Player before(nullptr);
		CHECK(IOLoginData::loadPlayerById(&before, PLAYER_A, true));
		CHECK(!before.isLoading());
		for (const char* table : {"player_spells", "player_items", "player_depotitems", "player_inboxitems",
		                          "player_storeinboxitems", "player_rewarditems", "player_autolootconfig",
		                          "player_storage", "account_viplist", "player_outfits", "player_mounts"}) {
			execSql(fmt::format("CREATE TEMPORARY TABLE {} (sentinel INT)", table));
			execSql(fmt::format("INSERT INTO {} VALUES (37)", table));
			for (bool deferred : {false, true}) {
				Player partial(nullptr);
				CHECK(!IOLoginData::loadPlayerById(&partial, PLAYER_A, deferred));
				CHECK(partial.isLoading());
				CHECK(!IOLoginData::buildPlayerSave(&partial));
			}
			CHECK(queryNumber(fmt::format("SELECT sentinel AS value FROM {}", table)) == 37);
			execSql(fmt::format("DROP TEMPORARY TABLE {}", table));
		}
		Player after(nullptr);
		CHECK(IOLoginData::loadPlayerByName(&after, "AuditPlayerA"));
		CHECK(!after.isLoading());
	});

	// DEP-01. Use session-local rows only. A valid nested item must
	// survive, but an unresolved parent must never yield a savable player.
	dispatch([&] {
		for (const char* table : {"player_depotitems", "player_inboxitems"}) {
			execSql(fmt::format("CREATE TEMPORARY TABLE {} (player_id INT, sid INT, pid INT, itemtype INT, "
			                    "count INT, attributes BLOB)", table));
			execSql(fmt::format("INSERT INTO {} VALUES ({},101,99,{},1,''),({},102,101,{},3,'')",
			                    table, PLAYER_A, static_cast<uint16_t>(ITEM_BAG), PLAYER_A,
			                    static_cast<uint16_t>(ITEM_GOLD_COIN)));
			Player valid(nullptr);
			CHECK(IOLoginData::loadPlayerById(&valid, PLAYER_A));
			Container* root = std::string_view(table) == "player_depotitems"
			                      ? static_cast<Container*>(valid.getDepotChest(99, false))
			                      : static_cast<Container*>(valid.getInbox(99));
			CHECK(root != nullptr);
			bool nested = false;
			for (const auto& item : root->getItemList()) {
				if (item->getID() != ITEM_BAG) { continue; }
				auto* bag = item->getContainer();
				CHECK(bag && bag->getItemList().size() == 1);
				const auto& coin = bag->getItemList().front();
				nested = coin->getID() == ITEM_GOLD_COIN && coin->getItemCount() == 3;
			}
			CHECK(nested);
			for (int pid : {100, 102, 999}) {
				execSql(fmt::format("UPDATE {} SET pid={} WHERE sid=102", table, pid));
				for (bool deferred : {false, true}) {
					Player partial(nullptr);
					CHECK(!IOLoginData::loadPlayerById(&partial, PLAYER_A, deferred));
					CHECK(partial.isLoading() && !IOLoginData::buildPlayerSave(&partial));
				}
				CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM {}", table)) == 2);
				CHECK(queryNumber(fmt::format("SELECT pid AS value FROM {} WHERE sid=102", table)) ==
				      static_cast<uint64_t>(pid));
			}
			execSql(fmt::format("DROP TEMPORARY TABLE {}", table));
		}

		for (uint32_t town : {100u, 101u}) {
			for (bool inbox : {false, true}) {
				Player sample(nullptr);
				initPlayer(sample, PLAYER_B, "AuditPlayerB", 1);
				auto* chest = sample.getDepotChest(town, true);
				auto* target = inbox ? static_cast<Container*>(sample.getInbox(town)) : static_cast<Container*>(chest);
				CHECK(chest && target);
				chest->markForSave();
				CHECK(IOLoginData::buildPlayerSave(&sample));
				auto coin = Item::CreateItem(ITEM_GOLD_COIN, 7);
				CHECK(coin != nullptr);
				target->internalAddThing(coin.get());
				CHECK(!IOLoginData::buildPlayerSave(&sample));
				CHECK(coin->getParent() == target && coin->getItemCount() == 7);
				CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}",
				                              PLAYER_B)) == 0);
			}
		}
	});

	// DEP-01 admission. Keep a real source item through rejected adds and
	// moves, then round-trip both ends of the independent box namespace.
	dispatch([&] {
		constexpr uint32_t guid = 910014;
		execSql(fmt::format("INSERT INTO players (id,name,account_id,town_id,conditions) "
		                    "VALUES ({},'DepotAdmission',{},1,'')", guid, ACCOUNT_DATA_B));
		Player sample(nullptr);
		initPlayer(sample, guid, "DepotAdmission", 1);
		auto* source = sample.getInbox(99);
		auto coin = Item::CreateItem(ITEM_GOLD_COIN, 7);
		CHECK(source && coin);
		source->internalAddThing(coin.get());
		CHECK(g_saveManager.savePlayerSync(&sample));
		const auto persisted = [&] {
			return queryNumber(fmt::format("SELECT COALESCE(SUM(count),0) AS value FROM player_inboxitems "
			                               "WHERE player_id={} AND pid=99", guid));
		};
		CHECK(persisted() == 7);
		for (uint32_t town : {100u, 101u, 65536u, 0xFFFFFFFFu}) {
			auto* chest = sample.getDepotChest(town, true);
			auto* inbox = sample.getInbox(town);
			CHECK(chest && inbox);
			for (Container* target : {static_cast<Container*>(inbox), static_cast<Container*>(chest)}) {
				auto extra = Item::CreateItem(ITEM_GOLD_COIN, 4);
				CHECK(extra && target->blocksDepotDeposits());
				const auto size = target->getItemList().size();
				// Index 255 resolves to the root, unlike a chest's box redirect.
				CHECK(g_game.internalAddItem(target, extra.get(), 255, FLAG_NOLIMIT) == RETURNVALUE_NOTPOSSIBLE);
				CHECK(extra->getParent() == nullptr);
				CHECK(g_game.internalMoveItem(source, target, 255, coin.get(), 7, nullptr,
				                              FLAG_NOLIMIT | FLAG_MOVEWHOLE) == RETURNVALUE_NOTPOSSIBLE);
				CHECK(coin->getParent() == source && coin->getItemCount() == 7);
				CHECK(target->getItemList().size() == size);
			}
		}
		CHECK(persisted() == 7 && !g_saveManager.hasFailedRecovery(guid));
		CHECK(!g_saveManager.hasPendingPlayerSave(guid));
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", guid)) == 0);

		const auto box = [](Player& owner, uint32_t town, int index) -> Container* {
			auto* chest = owner.getDepotChest(town, true);
			for (const auto& item : chest->getItemList()) {
				if (item->getID() == ITEM_DEPOT_BOX_1 + index) { return item->getContainer(); }
			}
			return nullptr;
		};
		for (int index : {0, 16}) {
			auto* target = box(sample, 100, index);
			CHECK(target && !target->blocksDepotDeposits());
			auto bag = Item::CreateItem(ITEM_BAG);
			CHECK(bag && bag->getContainer());
			auto nested = Item::CreateItem(ITEM_GOLD_COIN, static_cast<uint16_t>(index + 2));
			CHECK(nested);
			bag->getContainer()->internalAddThing(nested.get());
			CHECK(g_game.internalAddItem(target, bag.get(), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR);
			CHECK(bag->getParent() == target);
		}
		auto* last = box(sample, 107374182u, 7);
		auto* overflow = box(sample, 107374182u, 8);
		CHECK(last && overflow && !last->blocksDepotDeposits() && overflow->blocksDepotDeposits());
		sample.getDepotChest(100, false)->markForSave();
		CHECK(g_saveManager.savePlayerSync(&sample));
		CHECK(persisted() == 7);
		for (int cycle = 0; cycle < 2; ++cycle) {
			Player loaded(nullptr);
			CHECK(IOLoginData::loadPlayerById(&loaded, guid));
			CHECK(loaded.getInbox(99)->size() == 1 && loaded.getInbox(99)->getItemByIndex(0)->getItemCount() == 7);
			for (int index : {0, 16}) {
				auto* target = box(loaded, 100, index);
				CHECK(target && target->size() == 1);
				auto* bag = target->getItemByIndex(0)->getContainer();
				CHECK(bag && bag->size() == 1 && bag->getItemByIndex(0)->getID() == ITEM_GOLD_COIN);
				CHECK(bag->getItemByIndex(0)->getItemCount() == index + 2);
			}
			loaded.getDepotChest(100, false)->markForSave();
			CHECK(g_saveManager.savePlayerSync(&loaded));
		}
	});

	// DEP-01 descendants: synthetic old RAM only; ordinary admission and
	// withdrawals must preserve items, while valid box subtrees stay usable.
	dispatch([&] {
		constexpr uint32_t guid = 910015;
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM players WHERE id={}", guid)) == 0);
		execSql(fmt::format("INSERT INTO players (id,name,account_id,town_id,conditions) "
		                    "VALUES ({},'DepotNestedAdmission',{},1,'')", guid, ACCOUNT_DATA_B));
		const auto box = [](Player& owner, int index) -> Container* {
			auto* chest = owner.getDepotChest(100, true);
			for (const auto& item : chest->getItemList()) {
				if (item->getID() == ITEM_DEPOT_BOX_1 + index) { return item->getContainer(); }
			}
			return nullptr;
		};
		{
			Player sample(nullptr);
			initPlayer(sample, guid, "DepotNestedAdmission", 1);
			auto* source = sample.getInbox(99);
			auto* chest = sample.getDepotChest(100, true);
			auto* inbox = sample.getInbox(100);
			auto coin = Item::CreateItem(ITEM_GOLD_COIN, 7);
			CHECK(source && chest && inbox && coin);
			source->internalAddThing(coin.get());
			CHECK(g_saveManager.savePlayerSync(&sample));
			int legacyIndex = 0;
			for (Container* root : {static_cast<Container*>(chest), static_cast<Container*>(inbox)}) {
				auto historical = Item::CreateItem(ITEM_BAG);
				auto nested = Item::CreateItem(ITEM_GOLD_COIN, 2);
				auto extra = Item::CreateItem(ITEM_GOLD_COIN, 4);
				CHECK(root->blocksDepotDeposits() && historical && nested && extra);
				auto* bag = historical->getContainer();
				CHECK(bag && !bag->blocksDepotDeposits());
				historical->setSpecialDescription(fmt::format("legacy-root-{}", legacyIndex++));
				// Deliberately simulate historical RAM, not a legitimate new deposit.
				root->internalAddThing(historical.get());
				bag->internalAddThing(nested.get());
				chest->markForSave();
				CHECK(historical->getParent() == root && nested->getParent() == bag);
				CHECK(!IOLoginData::buildPlayerSave(&sample));
				const auto* extraParent = extra->getParent();
				CHECK(g_game.internalAddItem(bag, extra.get(), 255, FLAG_NOLIMIT) == RETURNVALUE_NOTPOSSIBLE);
				CHECK(extra->getParent() == extraParent && extra->getItemCount() == 4);
				CHECK(g_game.internalMoveItem(source, bag, 255, coin.get(), 7, nullptr,
				                              FLAG_NOLIMIT | FLAG_MOVEWHOLE) == RETURNVALUE_NOTPOSSIBLE);
				CHECK(coin->getParent() == source && coin->getItemCount() == 7);
				CHECK(bag->size() == 1 && nested->getParent() == bag && nested->getItemCount() == 2);
				CHECK(queryNumber(fmt::format("SELECT COALESCE(SUM(count),0) AS value FROM player_inboxitems "
				                               "WHERE player_id={} AND pid=99", guid)) == 7);
				CHECK(g_game.internalMoveItem(root, source, 255, historical.get(), 1, nullptr,
				                              FLAG_NOLIMIT | FLAG_MOVEWHOLE) == RETURNVALUE_NOERROR);
				CHECK(historical->getParent() == source && nested->getParent() == bag && nested->getItemCount() == 2);
				CHECK(root->getThingIndex(historical.get()) < 0);
				CHECK(IOLoginData::buildPlayerSave(&sample));
			}
			for (int index : {0, 16}) {
				auto* target = box(sample, index);
				auto bag = Item::CreateItem(ITEM_BAG);
				auto nested = Item::CreateItem(ITEM_CRYSTAL_COIN, static_cast<uint16_t>(index + 2));
				CHECK(target && bag && bag->getContainer() && nested);
				bag->setSpecialDescription(fmt::format("valid-box-{}", index));
				CHECK(g_game.internalAddItem(target, bag.get(), 255, FLAG_NOLIMIT) == RETURNVALUE_NOERROR);
				CHECK(bag->getParent() == target);
				if (index == 0) {
					CHECK(g_game.internalAddItem(bag->getContainer(), nested.get(), 255, FLAG_NOLIMIT) == RETURNVALUE_NOERROR);
				} else {
					source->internalAddThing(nested.get());
					CHECK(g_game.internalMoveItem(source, bag->getContainer(), 255, nested.get(), nested->getItemCount(), nullptr,
					                              FLAG_NOLIMIT | FLAG_MOVEWHOLE) == RETURNVALUE_NOERROR);
				}
				CHECK(nested->getParent() == bag->getContainer() && nested->getItemCount() == index + 2);
			}
			chest->markForSave();
			CHECK(g_saveManager.savePlayerSync(&sample));
			CHECK(!g_saveManager.hasFailedRecovery(guid) && !g_saveManager.hasPendingPlayerSave(guid));
		}
		for (int index : {0, 16}) {
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_depotitems p "
			                               "JOIN player_depotitems c ON c.player_id=p.player_id AND c.pid=p.sid "
			                               "WHERE p.player_id={} AND p.pid={} AND p.itemtype={} AND LENGTH(p.attributes)>0 "
			                               "AND c.itemtype={} AND c.count={}", guid, -2001-index,
			                               static_cast<uint16_t>(ITEM_BAG), static_cast<uint16_t>(ITEM_CRYSTAL_COIN), index+2)) == 1);
		}
		Player loaded(nullptr);
		CHECK(IOLoginData::loadPlayerById(&loaded, guid) && !loaded.isLoading());
		auto* low = loaded.getInbox(99);
		CHECK(low && low->size() == 3);
		bool gold = false;
		int legacyBags = 0;
		bool legacy0 = false, legacy1 = false;
		for (const auto& item : low->getItemList()) {
			if (item->getID() == ITEM_GOLD_COIN) { CHECK(!gold && item->getItemCount() == 7); gold = true; continue; }
			auto* bag = item->getContainer();
			CHECK(item->getID() == ITEM_BAG && bag && bag->size() == 1);
			CHECK(item->getSpecialDescription() == "legacy-root-0" || item->getSpecialDescription() == "legacy-root-1");
			if (item->getSpecialDescription() == "legacy-root-0") { CHECK(!legacy0); legacy0 = true; }
			else { CHECK(!legacy1); legacy1 = true; }
			CHECK(bag->getItemByIndex(0)->getID() == ITEM_GOLD_COIN && bag->getItemByIndex(0)->getItemCount() == 2);
			++legacyBags;
		}
		CHECK(gold && legacyBags == 2 && legacy0 && legacy1 && loaded.getInbox(100)->empty());
		for (int index : {0, 16}) {
			auto* target = box(loaded, index);
			CHECK(target && target->size() == 1);
			auto item = target->getItemByIndex(0);
			auto* bag = item->getContainer();
			CHECK(item->getSpecialDescription() == fmt::format("valid-box-{}", index) && bag && bag->size() == 1);
			CHECK(bag->getItemByIndex(0)->getID() == ITEM_CRYSTAL_COIN && bag->getItemByIndex(0)->getItemCount() == index + 2);
		}
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", guid)) == 0);
	});

	// A withdrawal into an occupied equipment slot would put the displaced
	// helmet back into the source bag. Exercise the real exchange branch, then
	// repeat with the very same bag and helmets after a legitimate withdrawal.
	dispatch([&] {
		struct RestoreEquipmentMode {
			bool previous = ConfigManager::getBoolean(ConfigManager::CLASSIC_EQUIPMENT_SLOTS);
			~RestoreEquipmentMode() { ConfigManager::setBoolean(ConfigManager::CLASSIC_EQUIPMENT_SLOTS, previous); }
		} restore;
		CHECK(ConfigManager::setBoolean(ConfigManager::CLASSIC_EQUIPMENT_SLOTS, true));
		const uint16_t helmetId = Item::items.getItemIdByName("leather helmet");
		CHECK(helmetId != 0);
		for (bool inbox : {false, true}) {
			const uint32_t guid = inbox ? 910017 : 910016;
			const std::string name = inbox ? "Swap Inbox" : "Swap Chest";
			execSql(fmt::format("INSERT INTO players (id,name,account_id,town_id,conditions) "
			                    "VALUES ({},'{}',{},1,'')", guid, name, ACCOUNT_DATA_B));
			{
				auto owner = std::make_shared<Player>(nullptr);
				Player& sample = *owner;
				initPlayer(sample, guid, name, 1);
				auto* chest = sample.getDepotChest(100, true);
				Container* root = inbox ? static_cast<Container*>(sample.getInbox(100)) : static_cast<Container*>(chest);
				CHECK(root && chest && root->blocksDepotDeposits());
				chest->setMaxDepotItems(2000); // Synthetic chest: this test does not load depot limits from config.
				const auto boxId = inbox ? ITEM_DEPOT_BOX_17 : ITEM_DEPOT_BOX_1;
				Container* box = nullptr;
				for (const auto& item : chest->getItemList()) {
					if (item->getID() == boxId) { box = item->getContainer(); break; }
				}
				CHECK(box && !box->blocksDepotDeposits() && box->empty());

				auto equipped = Item::CreateItem(helmetId);
				auto incoming = Item::CreateItem(helmetId);
				auto bagItem = Item::CreateItem(ITEM_BAG);
				CHECK(equipped && incoming && bagItem && bagItem->getContainer());
				CHECK(!incoming->isStackable() && !incoming->getContainer() && (incoming->getSlotPosition() & SLOTP_HEAD));
				auto* bag = bagItem->getContainer();
				equipped->setSpecialDescription("swap-original");
				incoming->setSpecialDescription("swap-incoming");
				auto& slots = static_cast<Cylinder&>(sample);
				slots.internalAddThing(CONST_SLOT_HEAD, equipped.get());
				CHECK(sample.getInventoryItem(CONST_SLOT_HEAD) == equipped.get());
				CHECK(g_saveManager.savePlayerSync(&sample));
				const auto originalRow = fmt::format(
				    "SELECT COUNT(*) AS value FROM player_items WHERE player_id={} AND pid={} AND itemtype={} "
				    "AND LOCATE('swap-original', attributes)>0", guid, static_cast<int>(CONST_SLOT_HEAD), helmetId);
				CHECK(queryNumber(originalRow) == 1);

				bag->internalAddThing(incoming.get());
				root->internalAddThing(bagItem.get()); // synthetic old RAM, never a legal deposit
				chest->markForSave();
				CHECK(!bag->blocksDepotDeposits() && bag->getRealParent() == root);
				const auto exchange = [&] {
					int32_t index = CONST_SLOT_HEAD;
					Item* displaced = nullptr;
					uint32_t flags = 0; // FLAG_MOVEWHOLE would bypass the exchange path
					CHECK(slots.queryDestination(index, *incoming, &displaced, flags, 0) == &slots);
					CHECK(displaced == equipped.get() && index == CONST_SLOT_HEAD);
					CHECK(slots.queryAdd(index, *incoming, 1, flags, nullptr) == RETURNVALUE_NEEDEXCHANGE);
					return g_game.internalMoveItem(bag, &slots, index, incoming.get(), 1, nullptr, flags);
				};
				// In the chest case the bag itself would accept the reverse leg.
				// An Inbox may independently restrict insertion without FLAG_NOLIMIT.
				if (!inbox) {
					CHECK(bag->queryAdd(bag->getThingIndex(incoming.get()), *equipped, 1, 0) == RETURNVALUE_NOERROR);
				}
				CHECK(exchange() == RETURNVALUE_NOTPOSSIBLE);
				CHECK(queryNumber(originalRow) == 1);
				CHECK(sample.getInventoryItem(CONST_SLOT_HEAD) == equipped.get() && equipped->getParent() == &slots);
				CHECK(bag->size() == 1 && bag->getItemByIndex(0) == incoming && incoming->getParent() == bag);
				CHECK(bag->getThingIndex(equipped.get()) == -1 && bag->getRealParent() == root);
				CHECK(!IOLoginData::buildPlayerSave(&sample));
				CHECK(!g_saveManager.hasPendingPlayerSave(guid) && !g_saveManager.hasFailedRecovery(guid));
				CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", guid)) == 0);
				CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_depotitems WHERE player_id={}", guid)) == 0);
				CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_inboxitems WHERE player_id={}", guid)) == 0);

				CHECK(g_game.internalMoveItem(root, box, 255, bagItem.get(), 1, nullptr,
				                              FLAG_NOLIMIT | FLAG_MOVEWHOLE) == RETURNVALUE_NOERROR);
				CHECK(bag->getRealParent() == box && root->getThingIndex(bagItem.get()) == -1);
				CHECK(exchange() == RETURNVALUE_NOERROR);
				CHECK(sample.getInventoryItem(CONST_SLOT_HEAD) == incoming.get() && incoming->getParent() == &slots);
				CHECK(bag->size() == 1 && bag->getItemByIndex(0) == equipped && equipped->getParent() == bag);
				CHECK(bag->getThingIndex(incoming.get()) == -1);
				chest->markForSave();
				CHECK(g_saveManager.savePlayerSync(&sample));
				CHECK(queryNumber(originalRow) == 0);
				CHECK(!g_saveManager.hasPendingPlayerSave(guid) && !g_saveManager.hasFailedRecovery(guid));
			}
			Player reloaded(nullptr);
			CHECK(IOLoginData::loadPlayerById(&reloaded, guid));
			const auto* helmet = reloaded.getInventoryItem(CONST_SLOT_HEAD);
			CHECK(helmet && helmet->getID() == helmetId && helmet->getSpecialDescription() == "swap-incoming");
			auto* chest = reloaded.getDepotChest(100, false);
			CHECK(chest);
			unsigned matches = 0;
			for (const auto& item : chest->getItemList()) {
				if (item->getID() != (inbox ? ITEM_DEPOT_BOX_17 : ITEM_DEPOT_BOX_1)) { continue; }
				const auto* box = item->getContainer();
				CHECK(box && box->size() == 1);
				const auto bag = box->getItemByIndex(0);
				CHECK(bag && bag->getID() == ITEM_BAG && bag->getContainer() && bag->getContainer()->size() == 1);
				const auto original = bag->getContainer()->getItemByIndex(0);
				CHECK(original && original->getID() == helmetId && original->getSpecialDescription() == "swap-original");
				++matches;
			}
			CHECK(matches == 1);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_items WHERE player_id={}", guid)) == 1);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_inboxitems WHERE player_id={}", guid)) == 0);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_depotitems WHERE player_id={}", guid)) == 2);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", guid)) == 0);
			std::cout << "[admit-swap] rejected, rescued, exchanged and reloaded " << name << '\n';
		}
	});

	// Probe failed house reads with empty synthetic tables on this session only.
	dispatch([&] {
		const std::pair<const char*, const char*> tables[] = {
		    {"houses", "id INT, type INT, owner INT, paid INT, warnings INT, is_protected INT"},
		    {"house_lists", "house_id INT, listid INT, list TEXT"},
		    {"house_guests", "house_id INT, player_id INT"},
		    {"tile_store", "house_id INT, data BLOB"}};
		for (const auto& [table, columns] : tables) {
			execSql(fmt::format("CREATE TEMPORARY TABLE {} ({}, world_id INT)", table, columns));
		}
		CHECK(IOMapSerialize::loadHouses(&g_game.map));
		for (const auto& [table, columns] : tables) {
			execSql(fmt::format("DROP TEMPORARY TABLE {}", table));
			execSql(fmt::format("CREATE TEMPORARY TABLE {} (sentinel INT)", table));
			CHECK(!IOMapSerialize::loadHouses(&g_game.map));
			execSql(fmt::format("DROP TEMPORARY TABLE {}", table));
			execSql(fmt::format("CREATE TEMPORARY TABLE {} ({}, world_id INT)", table, columns));
		}
		for (const auto& entry : tables) {
			execSql(fmt::format("DROP TEMPORARY TABLE {}", entry.first));
		}
	});

	// Fail before the first read and after a successful world read. Never write through either failure.
	dispatch([&] {
		g_game.setStorageValue(92001, 17);
		execSql("CREATE TEMPORARY TABLE game_storage (sentinel INT)");
		CHECK(!g_game.loadStartupStorage());
		CHECK(!g_game.saveGameStorageValues());
		execSql("DROP TEMPORARY TABLE game_storage");
		execSql("CREATE TEMPORARY TABLE game_storage (`key` INT, `value` INT, world_id INT)");
		execSql("INSERT INTO game_storage VALUES (92001, 44, 1), (92001, 88, 2)");
		execSql("CREATE TEMPORARY TABLE account_storage (sentinel INT)");
		CHECK(!g_game.loadStartupStorage());
		CHECK(g_game.getStorageValue(92001) == 17);
		CHECK(!g_game.saveGameStorageValues());
		CHECK(!g_game.saveAccountStorageValues());
		CHECK(queryNumber("SELECT `value` FROM game_storage WHERE world_id=1") == 44);
		execSql("DROP TEMPORARY TABLE account_storage");
		CHECK(g_game.loadStartupStorage());
		CHECK(g_game.getStorageValue(92001) == 44);
		CHECK(g_game.saveGameStorageValues());
		CHECK(queryNumber("SELECT `value` FROM game_storage WHERE world_id=2") == 88);
		execSql("DROP TEMPORARY TABLE game_storage");
		g_game.setStorageValue(92001, std::nullopt);
	});

	// 1. Monotonic WAL generation prevents ABA collision (S1 -> S2 -> S3 with identical SQL to S1).
	dispatch([&] {
		playerA->setBankBalance(1000);
		auto s1 = IOLoginData::buildPlayerSave(playerA.get());
		CHECK(s1.has_value());
		CHECK(SaveManagerTestAccess::writeWal(g_saveManager, PLAYER_A, *s1));

		playerA->setBankBalance(2000);
		auto s2 = IOLoginData::buildPlayerSave(playerA.get());
		CHECK(s2.has_value());
		CHECK(SaveManagerTestAccess::writeWal(g_saveManager, PLAYER_A, *s2));

		// Revert to identical SQL state as S1.
		playerA->setBankBalance(1000);
		auto s3 = IOLoginData::buildPlayerSave(playerA.get());
		CHECK(s3.has_value());
		CHECK(SaveManagerTestAccess::writeWal(g_saveManager, PLAYER_A, *s3));
		CHECK(s1->walClearQuery != s3->walClearQuery);

		// Executing S1 must NOT delete S3's newer WAL generation.
		CHECK(IOLoginData::flushPlayerSaveChecked(*s1) == IOLoginData::FlushResult::Committed);
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM `player_save_async_pending` WHERE `guid`={}", PLAYER_A)) > 0);

		// Executing S3 clears its own matching WAL generation.
		CHECK(IOLoginData::flushPlayerSaveChecked(*s3) == IOLoginData::FlushResult::Committed);
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM `player_save_async_pending` WHERE `guid`={}", PLAYER_A)) == 0);
	});

	// 2. 100 rapid saves coalesce cleanly with final balance, nested container, and stackable count preserved.
	{
		std::promise<void> releaseGate;
		auto gate = releaseGate.get_future().share();
		auto blocker = g_threadPool.submit_task([gate] { gate.wait(); });

		dispatch([&] {
			auto bag = Item::CreateItem(ITEM_BAG);
			CHECK(bag != nullptr);
			auto coins = Item::CreateItem(ITEM_GOLD_COIN, 75);
			CHECK(coins != nullptr);
			bag->getContainer()->internalAddThing(coins.get());
			static_cast<Cylinder&>(*playerA).internalAddThing(CONST_SLOT_BACKPACK, bag.get());

			for (uint64_t i = 1; i <= 100; ++i) {
				playerA->setBankBalance(10000 + i);
				CHECK(g_saveManager.savePlayer(playerA.get()));
			}
		});

		releaseGate.set_value();
		blocker.get();
		drainReactorUntil([&] { return !g_saveManager.hasPendingPlayerSave(PLAYER_A); });

		dispatch([&] {
			CHECK(queryNumber(fmt::format("SELECT `balance` AS value FROM `players` WHERE `id`={}", PLAYER_A)) == 10100);
			CHECK(queryNumber(fmt::format("SELECT COALESCE(SUM(`count`),0) AS value FROM `player_items` WHERE `player_id`={} AND `itemtype`={}",
			                              PLAYER_A, static_cast<uint16_t>(ITEM_GOLD_COIN))) == 75);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM `player_save_async_pending` WHERE `guid`={}", PLAYER_A)) == 0);
		});
	}

	// 3. Offline savePlayerSync while an async flush is in flight must reject WITHOUT queueing stale state.
	{
		std::promise<void> releaseGate;
		auto gate = releaseGate.get_future().share();
		auto blocker = g_threadPool.submit_task([gate] { gate.wait(); });

		dispatch([&] {
			playerA->setBankBalance(55555);
			CHECK(g_saveManager.savePlayer(playerA.get()));
			CHECK(g_saveManager.hasPendingPlayerSave(PLAYER_A));

			Player staleOffline(nullptr);
			CHECK(staleOffline.isOffline());
			initPlayer(staleOffline, PLAYER_A, "AuditPlayerA", 1);
			staleOffline.setBankBalance(11111);

			// Must return false and MUST NOT overwrite pendingFlushes/WAL with stale offline state.
			CHECK(!g_saveManager.savePlayerSync(&staleOffline));
			CHECK(!SaveManagerTestAccess::hasPendingQueued(g_saveManager, PLAYER_A));
		});

		releaseGate.set_value();
		blocker.get();
		drainReactorUntil([&] { return !g_saveManager.hasPendingPlayerSave(PLAYER_A); });

		dispatch([&] {
			CHECK(queryNumber(fmt::format("SELECT `balance` AS value FROM `players` WHERE `id`={}", PLAYER_A)) == 55555);
		});
	}

	// 4. DepotChest modified directly (without opening DepotLocker) must still persist to player_depotitems.
	dispatch([&] {
		Player depotPlayer(nullptr);
		initPlayer(depotPlayer, PLAYER_B, "AuditPlayerB", 1);
		DepotChest* chest = depotPlayer.getDepotChest(1, true);
		CHECK(chest != nullptr);
		auto gold = Item::CreateItem(ITEM_GOLD_COIN, 42);
		CHECK(gold != nullptr);
		CHECK(g_game.internalAddItem(chest, gold.get(), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR);
		CHECK(g_saveManager.savePlayerSync(&depotPlayer));
		CHECK(queryNumber(fmt::format("SELECT COALESCE(SUM(`count`),0) AS value FROM `player_depotitems` WHERE `player_id`={} AND `itemtype`={}",
		                              PLAYER_B, static_cast<uint16_t>(ITEM_GOLD_COIN))) == 42);

		// Removing the item must also persist (no ghost depot dupe on relog).
		CHECK(g_game.internalRemoveItem(gold.get(), 42) == RETURNVALUE_NOERROR);
		CHECK(g_saveManager.savePlayerSync(&depotPlayer));
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM `player_depotitems` WHERE `player_id`={}", PLAYER_B)) == 0);
	});

	// The first stow from a clean depot must be fully recoverable before any worker flush.
	{
		const uint16_t supplyId = Item::items.getItemIdByName("health potion");
		CHECK(supplyId != 0);
		const auto countDepotSupplies = [&] {
			return queryNumber(fmt::format(
			    "SELECT COUNT(*) AS value FROM `player_depotitems` WHERE `player_id`={} AND `itemtype`={}",
			    PLAYER_B, supplyId));
		};
		const auto countStowedSupplies = [&] {
			return queryNumber(fmt::format(
			    "SELECT COALESCE(SUM(`amount`), 0) AS value FROM `player_supplystash` WHERE `player_id`={} AND `itemtype`={}",
			    PLAYER_B, supplyId));
		};

		dispatch([&] {
			execSql(fmt::format("DELETE FROM `player_supplystash` WHERE `player_id`={}", PLAYER_B));
			Player seed(nullptr);
			initPlayer(seed, PLAYER_B, "AuditPlayerB", 1);
			auto* depot = seed.getDepotChest(1, true);
			auto supply = Item::CreateItem(supplyId, 1);
			auto coins = Item::CreateItem(ITEM_GOLD_COIN, 7);
			CHECK(depot && supply && coins);
			CHECK(g_game.internalAddItem(depot, supply.get(), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR);
			CHECK(g_game.internalAddItem(depot, coins.get(), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR);
			CHECK(g_saveManager.savePlayerSync(&seed));
			CHECK(countDepotSupplies() == 1);
		});

		std::promise<void> releaseWorker;
		auto gate = releaseWorker.get_future().share();
		auto blocker = g_threadPool.submit_task([gate] { gate.wait(); });
		{
			struct ReleaseWorker
			{
				std::promise<void>& signal;
				~ReleaseWorker() { signal.set_value(); }
			} release{releaseWorker};

			dispatch([&] {
				{
					Player session(nullptr);
					CHECK(IOLoginData::loadPlayerById(&session, PLAYER_B));
					session.setID();
					auto* depot = session.getDepotChest(1, false);
					CHECK(depot && !depot->needsSave());
					CHECK(!session.getDepotLocker(1)->needsSave());
					auto* supply = g_game.findItemOfType(depot, supplyId);
					CHECK(supply);
					CHECK(Stash::stow(session, {supply}) == RETURNVALUE_NOERROR);
					CHECK(g_saveManager.hasPendingPlayerSave(PLAYER_B));
				}

				// Simulate restart from the first stow's WAL while SQL still has the old depot.
				CHECK(countDepotSupplies() == 1);
				CHECK(countStowedSupplies() == 0);
				SaveManager recovered;
				CHECK(recovered.recoverPendingFlushes());
				CHECK(!recovered.hasFailedRecovery(PLAYER_B));
				CHECK(countDepotSupplies() == 0);
				CHECK(countStowedSupplies() == 1);
				CHECK(queryNumber(fmt::format(
				    "SELECT COALESCE(SUM(`count`),0) AS value FROM `player_depotitems` WHERE `player_id`={} AND `itemtype`={}",
				    PLAYER_B, static_cast<uint16_t>(ITEM_GOLD_COIN))) == 7);
			});
		}
		blocker.get();
		drainReactorUntil([&] { return !g_saveManager.hasPendingPlayerSave(PLAYER_B); });
	}

	// 4b. Game::saveGameState reentrancy guard ignores nested calls cleanly.
	dispatch([&] {
		g_game.saveGameState(false, "manual");
		CHECK(!g_game.isSavingGameState());
	});

	// 5. Daily reward storage save while async flush is in flight routes through ordered SaveManager queue.
	{
		std::promise<void> releaseGate;
		auto gate = releaseGate.get_future().share();
		auto blocker = g_threadPool.submit_task([gate] { gate.wait(); });

		dispatch([&] {
			playerA->setStorageValue(STORAGE_DAILY_REWARD_STREAK, 1);
			CHECK(g_saveManager.savePlayer(playerA.get()));

			playerA->setStorageValue(STORAGE_DAILY_REWARD_STREAK, 2);
			CHECK(IOLoginData::savePlayerDailyRewardStorages(playerA.get()));
		});

		releaseGate.set_value();
		blocker.get();
		drainReactorUntil([&] { return !g_saveManager.hasPendingPlayerSave(PLAYER_A); });

		dispatch([&] {
			CHECK(queryNumber(fmt::format("SELECT `value` AS value FROM `player_storage` WHERE `player_id`={} AND `key`={}",
			                              PLAYER_A, static_cast<uint32_t>(STORAGE_DAILY_REWARD_STREAK))) == 2);
		});
	}

	// 6. Account storage save does not break on empty account map + mandatory degraded saveAll still persists world state.
	dispatch([&] {
		// Create an empty entry for ACCOUNT_EMPTY and non-empty entries for A and B.
		g_game.setAccountStorageValue(ACCOUNT_EMPTY, 500, 1);
		g_game.setAccountStorageValue(ACCOUNT_EMPTY, 500, -1);
		g_game.setAccountStorageValue(ACCOUNT_DATA_A, 501, 111);
		g_game.setAccountStorageValue(ACCOUNT_DATA_B, 502, 222);
		g_game.setStorageValue(91001, 777);
		g_game.setStorageValue(91002, 888);
		KVStore::getInstance().set("audit.degraded.key", ValueWrapper(int32_t{4242}));

		// Inject a stuck earlier save cycle and trigger mandatory saveAll.
		SaveManagerTestAccess::injectStuckSaveCycle(g_saveManager, 999999);
		// Non-mandatory saveAll must report that no cycle started while a flush is pending.
		CHECK(!g_saveManager.saveAll("manual", false));
		CHECK(g_saveManager.isPlayerPersistenceBusy(999999));
		CHECK(g_saveManager.saveAll("shutdown", true));
		CHECK(!g_saveManager.finishMandatorySave(true));
		CHECK(g_saveManager.isPlayerPersistenceBusy(999999));
		SaveManagerTestAccess::clearStuckSaveCycle(g_saveManager, 999999);

		CHECK(queryNumber(fmt::format("SELECT `value` AS value FROM `account_storage` WHERE `account_id`={} AND `key`=501", ACCOUNT_DATA_A)) == 111);
		CHECK(queryNumber(fmt::format("SELECT `value` AS value FROM `account_storage` WHERE `account_id`={} AND `key`=502", ACCOUNT_DATA_B)) == 222);
		CHECK(queryNumber("SELECT `value` AS value FROM `game_storage` WHERE `key`=91001") == 777);
		CHECK(queryNumber("SELECT `value` AS value FROM `game_storage` WHERE `key`=91002") == 888);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM `kv_store` WHERE `key_name`='audit.degraded.key'") == 1);
	});

	// 7. House transfer aborts cleanly if offline owner has a pending async save, and payHouses updates online owners directly.
	{
		std::promise<void> releaseGate;
		auto gate = releaseGate.get_future().share();
		auto blocker = g_threadPool.submit_task([gate] { gate.wait(); });

		auto house = std::make_shared<House>(HOUSE_ID);
		house->setName("Audit House");
		house->setTownId(1);
		house->setRent(500);
		house->setPaidUntil(1);
		execSql(fmt::format("INSERT IGNORE INTO `houses` (`id`, `owner`, `paid`, `warnings`, `name`, `rent`, `town_id`, `size`, `beds`) "
		                    "VALUES ({}, {}, 1, 0, 'Audit House', 500, 1, 1, 0)", HOUSE_ID, PLAYER_B));

		dispatch([&] {
			CHECK(house->setOwner(PLAYER_B, false));
			auto playerB = std::make_shared<Player>(nullptr);
			initPlayer(*playerB, PLAYER_B, "AuditPlayerB", 1);
			playerB->setID();
			playerB->setBankBalance(7777);
			CHECK(g_saveManager.savePlayer(playerB.get()));
			// Offline owner PLAYER_B has an async save in flight: setOwner(0, true) must abort before touching DB.
			CHECK(!house->setOwner(0, true));
			CHECK(house->getOwner() == PLAYER_B);
			CHECK(queryNumber(fmt::format("SELECT `owner` AS value FROM `houses` WHERE `id`={}", HOUSE_ID)) == PLAYER_B);
		});

		releaseGate.set_value();
		blocker.get();
		drainReactorUntil([&] { return !g_saveManager.hasPendingPlayerSave(PLAYER_B); });
	}

	// 8. Login barrier (drainPlayerFlushAsync) waits for in-flight flush and WAL recovery is idempotent.
	{
		std::promise<void> releaseGate;
		auto gate = releaseGate.get_future().share();
		auto blocker = g_threadPool.submit_task([gate] { gate.wait(); });

		std::atomic<bool> barrierFired{false};
		bool barrierResult = false;
		dispatch([&] {
			playerA->setBankBalance(88888);
			CHECK(g_saveManager.savePlayer(playerA.get()));
			g_saveManager.drainPlayerFlushAsync(PLAYER_A, [&](bool ok) {
				barrierResult = ok;
				barrierFired.store(true, std::memory_order_release);
			});
		});

		TaskReactorTestAccess::runOnceAsOwner(g_reactor);
		CHECK(!barrierFired.load(std::memory_order_acquire));

		releaseGate.set_value();
		blocker.get();
		drainReactorUntil([&] { return barrierFired.load(std::memory_order_acquire); });
		CHECK(barrierResult);
		CHECK(queryNumber(fmt::format("SELECT `balance` AS value FROM `players` WHERE `id`={}", PLAYER_A)) == 88888);

		// Leave a durable WAL row and verify recoverPendingFlushes replays it idempotently.
		dispatch([&] {
			playerA->setBankBalance(99998);
			auto snap = IOLoginData::buildPlayerSave(playerA.get());
			CHECK(snap.has_value());
			CHECK(SaveManagerTestAccess::writeWal(g_saveManager, PLAYER_A, *snap));
			CHECK(g_saveManager.isPlayerPersistenceBusy(PLAYER_A)); // durable WAL row
			// A prepared header alone grants no permission to replay. Reject
			// unknown exports, different generations and different payloads.
			for (int mode = 0; mode < 3; ++mode) {
				SaveManager guarded;
				auto retained = *snap;
				if (mode == 1) { retained.walHeader = "'-- tfs-save:0:different'"; }
				if (mode == 2) { retained.queries.emplace_back("different"); }
				SaveManagerTestAccess::retainForRecovery(guarded, PLAYER_A, retained, mode != 0);
				CHECK(guarded.recoverPendingFlushes());
				CHECK(guarded.hasFailedRecovery(PLAYER_A));
				CHECK(queryNumber(fmt::format("SELECT balance AS value FROM players WHERE id={}", PLAYER_A)) == 88888);
				CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", PLAYER_A)) > 0);
			}
			SaveManager matching;
			SaveManagerTestAccess::retainForRecovery(matching, PLAYER_A, *snap, true);
			CHECK(matching.recoverPendingFlushes());
			CHECK(!matching.hasFailedRecovery(PLAYER_A));
			CHECK(queryNumber(fmt::format("SELECT balance AS value FROM players WHERE id={}", PLAYER_A)) == 99998);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_save_async_pending WHERE guid={}", PLAYER_A)) == 0);
			// Restore the existing independent cold recovery case with a fresh WAL.
			playerA->setBankBalance(99999);
			snap = IOLoginData::buildPlayerSave(playerA.get());
			CHECK(snap.has_value());
			CHECK(SaveManagerTestAccess::writeWal(g_saveManager, PLAYER_A, *snap));

			SaveManager recovered;
			CHECK(recovered.recoverPendingFlushes());
			CHECK(!recovered.hasFailedRecovery(PLAYER_A));
			CHECK(queryNumber(fmt::format("SELECT `balance` AS value FROM `players` WHERE `id`={}", PLAYER_A)) == 99999);
			// Recovery must not restore stale values over a newer committed balance.
			execSql(fmt::format("UPDATE `players` SET `balance`=12345 WHERE `id`={}", PLAYER_A));
			CHECK(recovered.recoverPendingFlushes());
			CHECK(!recovered.hasFailedRecovery(PLAYER_A));
			CHECK(queryNumber(fmt::format("SELECT `balance` AS value FROM `players` WHERE `id`={}", PLAYER_A)) == 12345);
			CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM `player_save_async_pending` WHERE `guid`={}", PLAYER_A)) == 0);
		});
	}

	// A failed tile phase must also roll back metadata and the access-list clear.
	// This runs last: the synthetic house remains in the test map until teardown.
	dispatch([&] {
		execSql("CREATE TEMPORARY TABLE houses (id INT PRIMARY KEY, type INT, owner INT, paid BIGINT, "
		        "warnings INT, is_protected INT, name TEXT, town_id INT, rent INT, size INT, beds INT, world_id INT) ENGINE=InnoDB");
		execSql("CREATE TEMPORARY TABLE house_lists (house_id INT, listid INT, list TEXT, world_id INT) ENGINE=InnoDB");
		execSql("CREATE TEMPORARY TABLE tile_store (house_id INT, data BLOB, world_id INT) ENGINE=InnoDB");
		execSql("INSERT INTO houses (id, paid, world_id) VALUES (707, 17, 1)");
		execSql("INSERT INTO house_lists VALUES (707, 12, 'before', 1)");
		execSql("INSERT INTO tile_store VALUES (707, 'before', 1)");
		CHECK(g_game.map.houses.getHouses().empty());
		CHECK(g_game.map.getHouseLoadStatus() == MapLoadStatus::SKIPPED);
		CHECK(g_game.map.save());
		MapHousePersistenceTestAccess::setStatus(MapLoadStatus::FAILED);
		CHECK(!g_game.map.save());
		MapHousePersistenceTestAccess::setStatus(MapLoadStatus::LOADED);
		CHECK(g_game.map.save());
		MapHousePersistenceTestAccess::setStatus(MapLoadStatus::SKIPPED);
		auto house = g_game.map.houses.addHouse(707);
		CHECK(!g_game.map.save());
		CHECK(!IOMapSerialize::saveHouse(house.get()));
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM house_lists WHERE list='before'") == 1);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE data='before'") == 1);
		MapHousePersistenceTestAccess::setStatus(MapLoadStatus::LOADED);
		house->setName("Synthetic");
		house->setPaidUntil(42);
		auto live = std::make_shared<HouseTile>(100, 102, 7, house);
		house->addTile(live);
		auto firstCoin = Item::CreateItem(ITEM_CRYSTAL_COIN);
		CHECK(firstCoin);
		live->internalAddThing(firstCoin.get());
		house->addTile(std::make_shared<HouseTile>(101, 102, 7, house)); // expired after a live tile
		CHECK(!IOMapSerialize::saveHouse(house.get()));
		CHECK(!Database::getInstance().isInTransaction());
		{
			DBTransaction outer;
			CHECK(outer.begin());
			execSql("UPDATE houses SET paid=99 WHERE id=707");
			CHECK(!IOMapSerialize::saveHouseInTransaction(house.get(), {}));
			CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE data='before'") == 1);
			CHECK(outer.rollback());
		}
		CHECK(!IOMapSerialize::saveHouses());
		CHECK(queryNumber("SELECT paid AS value FROM houses WHERE id=707") == 17);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM house_lists WHERE list='before'") == 1);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE data='before'") == 1);

		auto tile = std::make_shared<HouseTile>(101, 102, 7, house);
		house->addTile(tile); // prunes the expired weak reference
		execSql("INSERT INTO tile_store VALUES (708, 'neighbor', 1)");
		for (int pass = 0; pass < 2; ++pass) {
			CHECK(IOMapSerialize::saveHouse(house.get()));
			CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE house_id=707 AND LENGTH(data)>6") == 1);
			CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE data='neighbor'") == 1);
		}
		house->removeTile(live.get()); // explicit removal, only an empty live tile remains
		CHECK(IOMapSerialize::saveHouse(house.get()));
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE house_id=707") == 0);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE data='neighbor'") == 1);
		execSql("DELETE FROM tile_store WHERE house_id=708");
		auto coin = Item::CreateItem(ITEM_CRYSTAL_COIN);
		CHECK(coin);
		tile->internalAddThing(coin.get());
		CHECK(g_game.map.save());
		CHECK(queryNumber("SELECT paid AS value FROM houses WHERE id=707") == 42);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM house_lists WHERE list='before'") == 0);
		CHECK(queryNumber("SELECT COUNT(*) AS value FROM tile_store WHERE house_id=707 AND LENGTH(data)>6") == 1);
		execSql("DROP TEMPORARY TABLE tile_store, house_lists, houses");
	});
}

int main()
{
	if (!std::getenv("TFS_TEST_DB_NAME")) {
		std::cout << "[SKIP] TFS_TEST_DB_NAME is required for real MySQL save-system tests\n";
		return 77;
	}
	return tfs::tests::run();
}

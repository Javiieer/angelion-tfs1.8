#include "../otpch.h"
#include "disposable_player_qa.h"
#include "depot_binding_probe.h"
#include "../market.h"

namespace {
// The native market API takes an already reserved offer. This synthetic
// entitlement tests routing, not client access, inventory reservation or fees.
bool expiryCase(uint32_t guid, uint32_t town, bool legacy)
{
	execSql(fmt::format("INSERT INTO players (id,name,account_id,town_id,balance,conditions) "
	                    "VALUES ({},'Probe {}',932001,2,300,'')", guid, guid));
	auto actor = std::make_shared<Player>(nullptr);
	CHECK(IOLoginData::loadPlayerById(actor.get(), guid));
	CHECK(!actor->getTile());
	const auto last = depot_probe::throughLua(*actor, town);
	const auto destination = Market::getInboxDepotId(*actor);
	MarketOfferRecord offer;
	offer.playerId = guid;
	offer.sale = 1;
	offer.itemId = ITEM_BAG;
	offer.amount = 1;
	offer.price = 100;
	offer.created = 1; // deliberately expired
	const auto saved = Market::createOfferAndSave(actor.get(), offer);
	CHECK(saved.has_value());
	const auto offers = Market::getOwnOffers(guid, 2);
	std::cout << fmt::format("[route] guid={} input={} last={} chosen={} created={} legacy={}\n",
	                         guid, town, last, destination, *saved, legacy) << std::flush;
	CHECK(destination == town && last == static_cast<int64_t>(town));
	if (town <= Market::MAX_INBOX_DEPOT_ID) {
		CHECK(*saved);
	} else {
		CHECK(!*saved);
	}
	if (!*saved) {
		CHECK(offers.empty());
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM market_delivery_pending WHERE player_id={}", guid)) == 0);
		CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_inboxitems WHERE player_id={}", guid)) == 0);
		CHECK(queryNumber(fmt::format("SELECT balance AS value FROM players WHERE id={}", guid)) == 300);
		CHECK(!g_saveManager.isPlayerPersistenceBusy(guid));
		return true;
	}
	CHECK(offers.size() == 1 && offers.front().deliveryDepotId == std::optional<uint32_t>{destination});
	const uint32_t id = offers.front().id;
	if (legacy) {
		execSql(fmt::format("UPDATE market_offers SET delivery_depot_id=NULL WHERE id={}", id));
		const auto old = Market::getOffer(id);
		CHECK(old && !old->deliveryDepotId);
	}
	const uint32_t expected = legacy ? 0 : destination;
	actor->setLastDepotId(14); // expiry must not follow a later visit
	CHECK(Market::settleOffer(nullptr, id, 1, 1, 2, 30).value_or(false));
	const auto pending = Market::getDeliveryStatus(guid, id);
	CHECK(pending && !pending->applied && pending->depotId == expected && pending->amount == 1);
	CHECK(Market::processDeliveries(actor.get()));
	CHECK(Market::processDeliveries(actor.get()));
	const auto receipt = Market::getDeliveryStatus(guid, id);
	CHECK(receipt && receipt->applied && receipt->depotId == expected);
	CHECK(!Market::getOffer(id));
	CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM market_delivery_pending WHERE player_id={} "
	                              "AND delivered_amount=1 AND state='applied'", guid)) == 1);
	CHECK(queryNumber(fmt::format("SELECT COUNT(*) AS value FROM player_inboxitems WHERE player_id={}", guid)) == 1);
	CHECK(queryNumber(fmt::format("SELECT pid AS value FROM player_inboxitems WHERE player_id={}", guid)) == expected);
	CHECK(!g_saveManager.isPlayerPersistenceBusy(guid));
	actor.reset();
	Player cold(nullptr);
	CHECK(IOLoginData::loadPlayerById(&cold, guid));
	auto* inbox = cold.getInbox(expected);
	CHECK(inbox && inbox->size() == 1 && cold.getBankBalance() == 300);
	const auto bag = inbox->getItemByIndex(0);
	CHECK(bag && bag->getID() == ITEM_BAG && bag->getRealParent() == inbox);
	const bool projected = town > Market::MAX_INBOX_DEPOT_ID;
	std::cout << fmt::format("[route-reload] guid={} input={} pid={} legacy={} high_to_low={}\n",
	                         guid, town, expected, legacy, projected) << std::flush;
	return !projected;
}
} // namespace

TEST_CASE(depot_market_destination_after_lua_and_expiry)
{
	connectDisposableDatabase();
	CHECK(initLogger());
	std::filesystem::current_path(std::filesystem::path(__FILE__).parent_path().parent_path().parent_path());
	CHECK(ScriptingManager::getInstance().loadPreItems());
	CHECK(Item::items.loadFromOtb("data/items/items.otb"));
	CHECK(Item::items.loadFromXml());
	CHECK(g_vocations.loadFromXml());
	CHECK(g_game.groups.load());
	for (uint32_t id : {1u, 2u, 14u, 20u, 21u}) {
		auto town = std::make_shared<Town>(id);
		town->setTemplePos(Position(100, 100, 7));
		CHECK(g_game.map.towns.addTown(id, town));
	}
	g_dispatcher.start();
	g_threadPool.start(1);
	RuntimeGuard runtime;
	WorldEventsGuard world;
	dispatch([] {
		execSql("INSERT INTO accounts (id,name,password) VALUES (932001,'route_fixture','x')");
		uint32_t guid = 932010;
		for (uint32_t id : {0u, 1u, 14u, 20u, 21u, 99u, 100u, 32767u}) {
			CHECK(expiryCase(++guid, id, false));
		}
		CHECK(expiryCase(++guid, 21, true));
		std::cout << "[route] controls including explicit and legacy zero completed\n" << std::flush;
		unsigned projections = 0;
		for (uint32_t id : {32768u, 65535u, 65536u, 65537u, 65635u, 65636u, UINT32_MAX}) {
			if (!expiryCase(++guid, id, false)) { ++projections; }
		}
		// High identity is preserved and the market's existing max-99 gate
		// must refuse it; no projected low-city offer or delivery may succeed.
		CHECK(projections == 0);
		std::cout << fmt::format("[route] completed high_to_low_count={}\n", projections) << std::flush;
	});
}

int main()
{
	if (!std::getenv("TFS_TEST_DB_NAME")) {
		std::cout << "[SKIP] disposable SQL fixture required\n";
		return 77;
	}
	return tfs::tests::run();
}

#include "../otpch.h"
#include "../game.h"
#include "../logger.h"
#include "../market.h"
#include "../scriptmanager.h"
#include "../tile.h"
#include "depot_binding_probe.h"

#include <filesystem>
#include <iostream>

extern Game g_game;

TEST_CASE(depot_keys_lua_session_and_physical_choice)
{
	CHECK(initLogger());
	struct StopLog { ~StopLog() { shutdownLogger(); } } stopLog;
	std::filesystem::current_path(std::filesystem::path(__FILE__).parent_path().parent_path().parent_path());
	CHECK(ScriptingManager::getInstance().loadPreItems());
	CHECK(Item::items.loadFromOtb("data/items/items.otb"));
	CHECK(Item::items.loadFromXml());
	auto owner = std::make_shared<Player>(nullptr);
	auto& player = *owner;
	auto group = std::make_shared<Group>();
	group->id = 1;
	player.setGroup(group);
	player.setTown(std::make_shared<Town>(2));
	CHECK(player.getLastDepotId() == -1 && Market::getInboxDepotId(player) == 0);
	CHECK(player.getInbox() == player.getInbox(2) && player.getInbox(0) != player.getInbox());
	for (uint32_t town : {0u,1u,2u,3u,4u,5u,6u,7u,8u,9u,10u,11u,12u,13u,14u,20u,21u,99u}) {
		CHECK(depot_probe::throughLua(player, town) == town);
		CHECK(player.getDepotLocker(town)->getDepotId() == town);
		CHECK(!player.getInbox(town)->blocksDepotDeposits());
		CHECK(Market::getInboxDepotId(player) == town);
	}
	std::cout << "[identity] explicit zero, 16 classic towns and 99 verified\n";
	// Malformed explicit depot IDs must neither create an aliased chest nor
	// update the selected market city. Omitted/nil Inbox still means home.
	auto invalidOwner = std::make_shared<Player>(nullptr);
	invalidOwner->setGroup(group);
	invalidOwner->setTown(std::make_shared<Town>(2));
	invalidOwner->setLastDepotId(14);
	auto* L = g_luaEnvironment.getLuaState();
	CHECK(L && !invalidOwner->getDepotChest(0, false) && !invalidOwner->getDepotChest(UINT32_MAX, false));
	const int stackTop = lua_gettop(L);
	CHECK(luaL_loadstring(L, R"(
		local p = ...
		for _, id in ipairs({-1, 4294967296, 4294967297, 1.5, false, "not-an-id"}) do
			assert(p:getDepotChest(id, true) == false)
			assert(p:getDepotBox(id, 17) == nil)
			assert(p:getInbox(id) == false)
			assert(p:getLastDepotId() == 14)
		end
		assert(p:getDepotChest(nil, true) == false)
		assert(p:getDepotBox(nil, 17) == nil)
		return p:getInbox(), p:getInbox(nil), p:getLastDepotId()
	)") == LUA_OK);
	Lua::pushUserdata<Player>(L, invalidOwner.get());
	Lua::setMetatable(L, -1, "Player");
	if (lua_pcall(L, 1, 3, 0) != LUA_OK) {
		const char* error = lua_tostring(L, -1);
		throw std::runtime_error(error ? error : "invalid depot Lua call failed");
	}
	CHECK(Lua::getItemUserdata<Container>(L, -3) == invalidOwner->getInbox(2));
	CHECK(Lua::getItemUserdata<Container>(L, -2) == invalidOwner->getInbox(2));
	CHECK(lua_tointeger(L, -1) == 14);
	lua_settop(L, stackTop);
	CHECK(invalidOwner->getLastDepotId() == 14 && Market::getInboxDepotId(*invalidOwner) == 14);
	CHECK(!invalidOwner->getDepotChest(0, false) && !invalidOwner->getDepotChest(1, false) &&
	      !invalidOwner->getDepotChest(UINT32_MAX, false));
	std::cout << "[identity] malformed IDs rejected, explicit last selection preserved\n";



	// Synthetic high keys remain accessible but may never project to a different market destination.
	for (uint32_t town : {100u,32767u,32768u,65535u,65536u,65537u,65635u,65636u,4294967295u}) {
		const auto last = depot_probe::throughLua(player, town);
		auto* locker = player.getDepotLocker(town);
		CHECK(locker && player.getInbox(town)->blocksDepotDeposits());
		const auto low = static_cast<uint16_t>(town);
		if (town != low) {
			CHECK(locker != player.getDepotLocker(low));
			CHECK(player.getDepotChest(town, false) != player.getDepotChest(low, true));
			CHECK(player.getInbox(town) != player.getInbox(low));
		}
		const auto chosen = Market::getInboxDepotId(player);
		CHECK(last == static_cast<int64_t>(town) && chosen == town);
		CHECK(chosen > Market::MAX_INBOX_DEPOT_ID);
		std::cout << fmt::format("[identity-lua] id={} display={} last={} no_locker={} in_range={}\n",
		                         town, locker->getDepotId(), last, chosen, chosen <= Market::MAX_INBOX_DEPOT_ID);
	}
	// No map file or network. Only three synthetic tiles in this test process.
	const Position center(3100, 3100, 7), west(3099, 3100, 7), east(3101, 3100, 7);
	for (const auto& pos : {center, west, east}) {
		g_game.map.setTile(pos, std::make_unique<StaticTile>(pos.x, pos.y, pos.z));
	}
	auto a = std::make_shared<DepotLocker>(ITEM_LOCKER);
	g_game.map.getTile(west)->internalAddThing(a.get());
	player.setParent(g_game.map.getTile(center));
	player.setLastDepotId(2);
	for (uint16_t town : {0, 1, 20, 21, 99, 100, 32768, 65535}) {
		a->setDepotId(town);
		CHECK(Market::getInboxDepotId(player) == town);
	}
	a->setDepotId(1);
	auto b = std::make_shared<DepotLocker>(ITEM_LOCKER);
	b->setDepotId(2);
	g_game.map.getTile(east)->internalAddThing(b.get());
	CHECK(Market::getInboxDepotId(player) == 2);
	player.setLastDepotId(-1);
	CHECK(Market::getInboxDepotId(player) == 1);
	const auto last = depot_probe::throughLua(player, 65538);
	CHECK(last == 65538 && Market::getInboxDepotId(player) == 1);
	std::cout << fmt::format("[identity-tie] id=65538 last={} chosen={}\n", last, Market::getInboxDepotId(player));
	auto closest = std::make_shared<DepotLocker>(ITEM_LOCKER);
	closest->setDepotId(21);
	g_game.map.getTile(center)->internalAddThing(closest.get());
	CHECK(Market::getInboxDepotId(player) == 21);
	player.setParent(nullptr);
	std::cout << "[identity] physical priority verified\n";
}
TFS_TEST_MAIN()

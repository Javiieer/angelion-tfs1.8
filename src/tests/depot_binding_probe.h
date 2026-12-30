#pragma once
#include "../depotchest.h"
#include "../depotlocker.h"
#include "../inbox.h"
#include "../luascript.h"
#include "../player.h"
#include "test_support.h"

extern LuaEnvironment g_luaEnvironment;

namespace depot_probe {
// Exercise the registered methods, not a test-side cast of the town.
// Keep a strong Player owner at the call site for the Lua lifetime token.
inline int64_t throughLua(Player& player, uint32_t town)
{
	auto* L = g_luaEnvironment.getLuaState();
	CHECK(L);
	struct StackGuard {
		lua_State* state;
		int top;
		~StackGuard() { lua_settop(state, top); }
	} stack{L, lua_gettop(L)};
	CHECK(luaL_loadstring(L, R"(
		local p, id = ...
		local before = p:getLastDepotId()
		local box = assert(p:getDepotBox(id, 17))
		local inbox = assert(p:getInbox(id))
		assert(p:getLastDepotId() == before)
		local chest = assert(p:getDepotChest(id, true))
		return chest, box, inbox, p:getLastDepotId()
	)") == LUA_OK);
	Lua::pushUserdata<Player>(L, &player);
	Lua::setMetatable(L, -1, "Player");
	lua_pushinteger(L, town);
	if (lua_pcall(L, 2, 4, 0) != LUA_OK) {
		const char* error = lua_tostring(L, -1);
		throw std::runtime_error(error ? error : "depot Lua call failed");
	}
	auto* chest = Lua::getItemUserdata<Container>(L, -4);
	auto* box = Lua::getItemUserdata<Container>(L, -3);
	auto* inbox = Lua::getItemUserdata<Container>(L, -2);
	CHECK(chest && chest == player.getDepotChest(town, false));
	CHECK(box && box->getRealParent() == chest && box->getID() == ITEM_DEPOT_BOX_17);
	CHECK(inbox && inbox == player.getInbox(town));
	CHECK(lua_isnumber(L, -1));
	const auto last = lua_tointeger(L, -1);
	CHECK(last == player.getLastDepotId() && last == static_cast<int64_t>(town));
	return last;
}
} // namespace depot_probe

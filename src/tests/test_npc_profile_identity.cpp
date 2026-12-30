// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#include "../otpch.h"
#include "../npc.h"
#include "test_support.h"

#include <chrono>
#include <filesystem>
#include <fstream>

namespace {
struct SyntheticProfiles
{
	std::filesystem::path original = std::filesystem::current_path();
	std::filesystem::path root = std::filesystem::temp_directory_path() /
	    ("tfs-npc-profiles-" + std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));

	SyntheticProfiles()
	{
		CHECK(std::filesystem::create_directory(root));
		CHECK(std::filesystem::create_directories(root / "data/npc"));
		std::filesystem::current_path(root);
		Npcs::clearNpcTypes();
	}

	~SyntheticProfiles()
	{
		Npcs::clearNpcTypes();
		std::error_code error;
		std::filesystem::current_path(original, error);
		std::filesystem::remove_all(root, error);
	}

	void write(const std::string& key, const std::string& display, const std::string& marker)
	{
		std::ofstream file(root / "data/npc" / (key + ".xml"));
		file << "<npc name=\"" << display << "\" script=\"" << marker << ".lua\"><parameters>"
		     << "<parameter key=\"profile\" value=\"" << marker << "\"/></parameters></npc>";
		file.close();
		CHECK(file.good());
	}
};
} // namespace

TEST_CASE(xml_profile_identity_survives_equal_displays_in_both_load_orders)
{
	SyntheticProfiles profiles;
	profiles.write("Port", "Merchant", "fish");
	profiles.write("Merchant", "Merchant", "tools");
	profiles.write("Hill", "Merchant", "cloth");
	for (bool reverse : {false, true}) {
		Npcs::clearNpcTypes();
		auto first = Npcs::resolveNpcType(reverse ? "Merchant" : "Port");
		auto next = Npcs::resolveNpcType(reverse ? "Port" : "Merchant");
		auto hill = Npcs::resolveNpcType("Hill");
		CHECK(first && next && hill && first != next && next != hill && first != hill);
		auto port = Npcs::getNpcType("Port");
		auto merchant = Npcs::getNpcType("Merchant");
		CHECK(port && merchant && port->name == merchant->name && hill->name == port->name);
		CHECK(port->parameters.at("profile") == "fish" && port->scriptFilename == "fish.lua");
		CHECK(merchant->parameters.at("profile") == "tools" && merchant->scriptFilename == "tools.lua");
		CHECK(hill->parameters.at("profile") == "cloth");
		CHECK(Npcs::resolveNpcType("Port") == port && Npcs::resolveNpcType("PORT") == port);
		CHECK(Npcs::getNpcTypes().size() == 3);
		CHECK(!Npcs::resolveNpcType("Missing") && Npcs::getNpcTypes().size() == 3);
	}
}

TEST_CASE(registered_lua_profile_is_not_replaced_by_an_xml_display)
{
	SyntheticProfiles profiles;
	auto script = std::make_shared<NpcType>();
	script->name = "Merchant";
	script->fromLua = true;
	Npcs::addNpcType("Merchant", script);
	profiles.write("Merchant", "Merchant", "unused");
	profiles.write("Port", "Merchant", "fish");
	CHECK(Npcs::resolveNpcType("Merchant") == script);
	auto port = Npcs::resolveNpcType("Port");
	CHECK(port && !port->fromLua && port->scriptFilename == "fish.lua");
	CHECK(Npcs::resolveNpcType("merchant") == script);
	CHECK(Npcs::getNpcTypes().size() == 2);
}

TEST_CASE(ambiguous_fold_does_not_select_by_map_order)
{
	SyntheticProfiles profiles;
	auto first = std::make_shared<NpcType>();
	auto second = std::make_shared<NpcType>();
	Npcs::addNpcType("Trader", first);
	Npcs::addNpcType("TRADER", second);
	CHECK(Npcs::getNpcType("Trader") == first && Npcs::getNpcType("TRADER") == second);
	CHECK(!Npcs::getNpcType("trader"));
	Npcs::clearNpcTypes();
	profiles.write("East", "Seller", "a");
	auto east = Npcs::resolveNpcType("East");
	CHECK(east);
	if (!std::filesystem::exists("data/npc/east.xml")) {
		profiles.write("east", "Seller", "b");
		auto other = Npcs::resolveNpcType("east");
		CHECK(other && other != east && other->scriptFilename == "b.lua");
		CHECK(!Npcs::getNpcType("EAST"));
	}
}

TFS_TEST_MAIN()

// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#include "../otpch.h"
#include "../shutdown_players.h"
#include "test_support.h"

#include <mutex>

namespace {
struct OnlineFixture {
	struct Session {
		uint32_t id;
		unsigned calls = 0;
	};
	std::shared_mutex mutex;
	std::unordered_map<uint32_t, std::weak_ptr<Session>> online;
	std::vector<std::shared_ptr<Session>> owners;

	void add(uint32_t id)
	{
		owners.push_back(std::make_shared<Session>(Session{id}));
		online[id] = owners.back();
	}
};
} // namespace

TEST_CASE(shutdown_population_sweep)
{
	for (uint32_t count : {0u, 100u, 500u, 1000u, 5000u, 10000u}) {
		OnlineFixture f;
		for (uint32_t i = 1; i <= count; ++i) {
			f.add(i);
		}
		unsigned kicks = 0;
		const bool done = shutdown_players::drain(f.online, f.mutex, [&](auto& session) {
			std::unique_lock lock(f.mutex);
			CHECK(++session.calls == 1);
			CHECK(f.online.erase(session.id) == 1);
			++kicks;
		});
		CHECK(done && kicks == count && f.online.empty());
		std::cout << "synthetic sessions=" << count << " kicks=" << kicks << '\n';
	}
}

TEST_CASE(one_stalled_player_does_not_starve_other_logouts)
{
	OnlineFixture f;
	for (uint32_t i=1; i<=100; ++i) {
		f.add(i);
	}
	const auto stuck = f.online.begin()->first;
	const bool done = shutdown_players::drain(f.online, f.mutex, [&](auto& session) {
		++session.calls;
		if (session.id != stuck) {
			f.online.erase(session.id);
		}
	});
	CHECK(!done && f.online.size() == 1);
	for (const auto& s : f.owners) {
		CHECK(s->calls == (s->id == stuck ? 4u : 1u));
	}
}

TEST_CASE(reentrant_logout_skips_stale_identities)
{
	OnlineFixture f;
	f.add(1);
	f.add(2);
	auto old = f.owners;
	unsigned calls = 0;
	const bool done = shutdown_players::drain(f.online, f.mutex, [&](auto& player) {
		++player.calls;
		if (++calls == 1) {
			f.online.clear(); // the other old object remains alive outside the registry
			f.add(player.id == 1 ? 2 : 1);
		} else {
			CHECK(&player == f.owners.back().get());
			f.online.erase(player.id);
		}
	});
	CHECK(done && calls == 2 && old[0]->calls + old[1]->calls == 1);
}

TEST_CASE(expired_entries_and_retries_are_bounded)
{
	OnlineFixture f;
	f.add(1);
	f.owners.clear();
	f.add(2);
	const bool done = shutdown_players::drain(f.online, f.mutex, [&](auto& session) {
		CHECK(session.id == 2);
		if (++session.calls == 4) {
			f.online.erase(2);
		}
	});
	CHECK(done && f.owners.back()->calls == 4);
	unsigned attempts = 0;
	f.add(3);
	CHECK(!shutdown_players::drain(f.online, f.mutex, [&](auto& session) {
		++attempts;
		f.add(session.id);
	}));
	CHECK(attempts == 4);
}

TFS_TEST_MAIN()

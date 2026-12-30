// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#include "../otpch.h"
#include "../otserv.h"
#include "../thread_pool.h"
#include "../world.h"
#include "../shutdown_watchdog.h"
#include "test_support.h"

TEST_CASE(closed_admission_is_not_writer_quiescence)
{
	using namespace std::chrono_literals;
	std::promise<void> release, entered;
	auto gate = release.get_future().share();
	std::atomic<int> writes{0};
	g_threadPool.start(1);
	auto running = g_threadPool.submit_task([&] {
		entered.set_value();
		if (gate.wait_for(5s) != std::future_status::ready) {
			return false;
		}
		++writes;
		return true;
	});
	auto queued = g_threadPool.submit_task([&] { ++writes; });
	auto joined = std::async(std::launch::async, [] { g_threadPool.shutdown(); });
	CHECK(entered.get_future().wait_for(2s) == std::future_status::ready);
	const auto limit = std::chrono::steady_clock::now() + 2s;
	while (!g_threadPool.isStopped() && std::chrono::steady_clock::now() < limit) {
		std::this_thread::yield();
	}
	CHECK(g_threadPool.isStopped() && !g_threadPool.workersJoined());
	const bool drained = running.wait_for(1ms) == std::future_status::ready;
	CHECK(!drained && writes == 0);
	GameWorlds world;
	CHECK(!world.releaseCurrentWorldClaim()); // early release rejected before any SQL
	release.set_value();
	CHECK(joined.wait_for(2s) == std::future_status::ready);
	joined.get();
	CHECK(running.get());
	queued.get();
	CHECK(writes == 2 && g_threadPool.workersJoined());
	CHECK(world.releaseCurrentWorldClaim()); // no claim in a single-world run
	CHECK(serverExitCode(true, drained) == 2);
	CHECK(serverExitCode(true, true) == EXIT_SUCCESS);
	CHECK(serverExitCode(false, true) == EXIT_FAILURE);
}

TEST_CASE(child_progress_cannot_move_the_sql_deadline)
{
	using namespace shutdown_watchdog;
	CHECK(deadline.load() == 0);
	{
		Barrier barrier;
		const auto end = deadline.load();
		CHECK(barrier.remainingMs() > 0);
		CHECK(!expired(shutdownWatchdogLastBeatMs() + stallMs - 1));
		CHECK(expired(shutdownWatchdogLastBeatMs() + stallMs));
		shutdownWatchdogBeat();
		CHECK(deadline.load() == end && expired(end));
	}
	CHECK(deadline.load() == 0);
}

TFS_TEST_MAIN()

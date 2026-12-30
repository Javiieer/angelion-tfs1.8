// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#pragma once

#include <atomic>
#include <cstdint>

void shutdownWatchdogBeat() noexcept;
int64_t shutdownWatchdogLastBeatMs() noexcept;
int64_t shutdownWatchdogNowMs() noexcept;

// One dispatcher, two non-overlapping shutdown barriers. The detached monitor
// must never dereference a DatabaseTasks instance or take any of its locks.
namespace shutdown_watchdog {
inline constexpr int64_t stallMs = 120'000;
inline constexpr int64_t barrierMs = 180'000;
inline std::atomic<int64_t> deadline{0};

inline bool expired(int64_t now) noexcept
{
	const auto end = deadline.load();
	return (end && now >= end) || now - shutdownWatchdogLastBeatMs() >= stallMs;
}

class Barrier
{
public:
	Barrier() : end(shutdownWatchdogNowMs() + barrierMs)
	{
		deadline.store(end);
		shutdownWatchdogBeat();
	}
	Barrier(const Barrier&) = delete;
	Barrier& operator=(const Barrier&) = delete;
	~Barrier() { deadline.store(0); }
	int64_t remainingMs() const { return end - shutdownWatchdogNowMs(); }

private:
	const int64_t end;
};
} // namespace shutdown_watchdog

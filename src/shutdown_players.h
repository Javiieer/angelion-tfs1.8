// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#pragma once

#include <cstdint>
#include <memory>
#include <shared_mutex>
#include <unordered_map>
#include <utility>
#include <vector>

namespace shutdown_players {
// Dispatcher only. A logout hook can remove another player or replace an ID.
// Keep weak references between kicks and never enter a hook with the lock held.
template <class PlayerType, class Kick>
bool drain(const std::unordered_map<uint32_t, std::weak_ptr<PlayerType>>& players,
           std::shared_mutex& mutex, Kick kick)
{
	constexpr unsigned maxPasses = 4;
	std::vector<std::pair<uint32_t, std::weak_ptr<PlayerType>>> pending;
	for (unsigned pass = 0; pass <= maxPasses; ++pass) {
		pending.clear();
		{
			std::shared_lock lock(mutex);
			pending.reserve(players.size());
			for (const auto& [id, player] : players) {
				if (!player.expired()) {
					if (pass == maxPasses) {
						return false; // final verification only
					}
					pending.emplace_back(id, player);
				}
			}
		}
		if (pending.empty()) {
			return true;
		}

		for (const auto& [id, weak] : pending) {
			auto player = weak.lock();
			if (!player) {
				continue;
			}
			{
				std::shared_lock lock(mutex);
				const auto found = players.find(id);
				if (found == players.end() || found->second.lock() != player) {
					continue;
				}
			}
			kick(*player);
		}
	}
	return false;
}
} // namespace shutdown_players

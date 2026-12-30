// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.
#pragma once

#include "networkmessage.h"

#include <algorithm>
#include <cstdint>
#include <limits>

namespace protocol_stats {
// Keep the existing signed experience ceiling. Clamp at source width before
// reducing to the wire field, including for the shared OTC stats prefix.
inline void addProgress(NetworkMessage& msg, uint64_t experience, uint32_t level)
{
	msg.add<uint32_t>(static_cast<uint32_t>(std::min<uint64_t>(experience, std::numeric_limits<int32_t>::max())));
	msg.add<uint16_t>(static_cast<uint16_t>(std::min<uint32_t>(level, std::numeric_limits<uint16_t>::max())));
}

inline void addClassicSkill(NetworkMessage& msg, uint16_t level)
{
	msg.addByte(static_cast<uint8_t>(std::min<uint16_t>(level, std::numeric_limits<uint8_t>::max())));
}
} // namespace protocol_stats

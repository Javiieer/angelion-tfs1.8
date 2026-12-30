// Copyright 2023 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#ifndef FS_IOMAPSERIALIZE_H
#define FS_IOMAPSERIALIZE_H

#include "database.h"
#include "house.h"
#include "map.h"

class IOMapSerialize
{
public:
	[[nodiscard]] static bool loadHouses(Map* map);
	[[nodiscard]] static bool saveHouses();

	[[nodiscard]] static bool saveHouse(const House* house);
	// Caller owns the transaction and must roll it back on false.
	[[nodiscard]] static bool saveHouseInTransaction(const House* house, const std::unordered_set<const BedItem*>& releasedBeds);

	// Exact IDs always match. Different IDs only match when item metadata
	// proves that they are transform states of the same static fixture.
	static bool isSamePersistentFixtureFamily(const ItemType& mapType, const ItemType& persistedType);

private:
	friend struct IOMapSerializeTestAccess;
	static bool saveHouseInfo(); // empty-world bootstrap only
	static bool saveHouseInfoInTransaction();
	static bool saveHouseItemsInTransaction();
	static bool loadHouseItems(Map* map, const std::unordered_set<uint32_t>& loadedHouses);
	static void saveItem(PropWriteStream& stream, const Item* item,
	                     const std::unordered_set<const BedItem*>* releasedBeds = nullptr);
	static void saveTile(PropWriteStream& stream, const Tile* tile,
	                     const std::unordered_set<const BedItem*>* releasedBeds = nullptr);

	static bool loadContainer(PropStream& propStream, Container* container);
	static bool loadItem(PropStream& propStream, Cylinder* parent, std::vector<Item*>* restoredMapBeds = nullptr);
};

#endif

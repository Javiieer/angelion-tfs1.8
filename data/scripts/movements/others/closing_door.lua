-- Level and quests closing door (onStepIn).
-- This prevents a player who has not yet done the quest, from crossing the player who has already done so, skipping the entire quest and going straight to the final reward.
local closingDoor = MoveEvent()

local doorIds = {}
for index, value in ipairs(QuestDoorTable) do
    if not table.contains(doorIds, value.openDoor) then
        table.insert(doorIds, value.openDoor)
    end
end
for index, value in ipairs(LevelDoorTable) do
    if not table.contains(doorIds, value.openDoor) then
        table.insert(doorIds, value.openDoor)
    end
end

-- Royal mailbox entrances confirmed by the classic map and quest references.
local royalPostmanDoors = {
	["32448,31965,10"] = {5105, 100},
	["32459,31965,10"] = {5105, 100},
	["32453,31975,10"] = {5114, 100},
	["32455,31975,10"] = {5114, 100},
	["32423,32096,15"] = {5105, 100},
	["32995,32447,7"] = {5105, 100},
	["32008,32863,5"] = {5290, 100},
	["32386,32951,7"] = {5290, 100},
	["32535,31970,7"] = {1645, 0},
	["31921,32652,8"] = {5123, 100},
	["32101,31264,7"] = {7041, 100},
	["32148,31122,11"] = {7050, 100},
	["33083,32185,8"] = {5105, 100},
	["32971,31778,7"] = {1643, 100},
	["33271,31657,8"] = {5105, 100},
	["32962,31487,6"] = {8262, 100},
	["32615,31435,7"] = {5290, 100},
}
local function isRoyalPostmanDoor(item, pos)
	local entry = royalPostmanDoors[string.format("%d,%d,%d", pos.x, pos.y, pos.z)]
	return entry and item.itemid == entry[1] and item.actionid == entry[2] or false
end

function closingDoor.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return
	end

    for index, value in ipairs(QuestDoorTable) do
		 if value.openDoor == item.itemid then
			local isWaldoDoor = item.itemid == 5114 and position.x == 32515 and position.y == 32248 and position.z == 8
			local postman = Storage and Storage.Quest and Storage.Quest.U7_24 and Storage.Quest.U7_24.ThePostmanMissions
			local waldoStage = isWaldoDoor and postman and player:getStorageValue(postman.Mission08) or -1
			local isSantaDoor = item.itemid == 1645 and position.x == 32567 and position.y == 32023 and position.z == 6
			local santaStage = isSantaDoor and postman and player:getStorageValue(postman.Mission09) or -1
			local isPresentDoor = item.itemid == 1645 and position.x == 32569 and position.y == 32023 and position.z == 6
			local presentStage = isPresentDoor and postman and player:getStorageValue(postman.Mission05) or -1
			local isGobletDoor = item.itemid == 1699 and position.x == 32550 and position.y == 32652 and position.z == 10
			local thieves = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
			local gobletAllowed = isGobletDoor and thieves and player:getStorageValue(thieves.Questline) >= 5 and player:getStorageValue(thieves.Mission05) >= 1
			local isThievesRewardDoor = item.itemid == 1643 and item.actionid == 0 and position.x == 32314 and position.y == 32210 and position.z == 8
			local thievesRewardAllowed = isThievesRewardDoor and thieves and player:getStorageValue(thieves.Questline) == 9 and player:getStorageValue(thieves.Mission08) == 3 and player:getStorageValue(thieves.Door) == 1
			local isTheatreDoor = item.itemid == 9364 and item.actionid == 0 and position.x == 32367 and position.y == 31782 and position.z == 8
			local theatreAllowed = isTheatreDoor and thieves and player:getStorageValue(thieves.TheatreScript) >= 0
			local isRoyalDoor = isRoyalPostmanDoor(item, position)
			local royalAllowed = isRoyalDoor and postman and player:getStorageValue(postman.Rank) == 5 and player:getStorageValue(postman.Door) == 1
			if (isWaldoDoor and waldoStage >= 1 and waldoStage <= 3) or (isSantaDoor and santaStage >= 1 and santaStage <= 4) or (isPresentDoor and presentStage >= 1 and presentStage <= 4) or royalAllowed or gobletAllowed or thievesRewardAllowed or theatreAllowed or (not isTheatreDoor and not isThievesRewardDoor and not isWaldoDoor and not isSantaDoor and not isPresentDoor and not isRoyalDoor and not isGobletDoor and player:getStorageValue(item.actionid) ~= -1) then
				return true
			else
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The door seems to be sealed against unwanted intruders.")
				player:teleportTo(fromPosition, true, CONST_ME_NONE)
			return false
			end
		end
	end
	if item.actionid >= 150001 and item.actionid <= 150999 then
		local requiredResets = item.actionid - 150000
		if player:getResetCount() >= requiredResets then
			return true
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
				string.format("You need %d reset(s) to pass here.", requiredResets))
			player:teleportTo(fromPosition, true)
			return false
		end
	end

	for index, value in ipairs(LevelDoorTable) do
		 if value.openDoor == item.itemid then
			if item.actionid > 0 and player:getLevel() >= item.actionid - 1000 then
				return true
			else
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only the worthy may pass.")
				player:teleportTo(fromPosition, true, CONST_ME_NONE)
				return false
			end
		end
	end
	return true
end

for index, value in ipairs(doorIds) do
    closingDoor:id(value)
end

closingDoor:register()

-- Level and quests closing door (onStepOut).
-- This closes the door after the player passes through it.
local closingDoor = MoveEvent()

local doorIds = {}
for index, value in ipairs(QuestDoorTable) do
    if not table.contains(doorIds, value.openDoor) then
        table.insert(doorIds, value.openDoor)
    end
end
for index, value in ipairs(LevelDoorTable) do
    if not table.contains(doorIds, value.openDoor) then
        table.insert(doorIds, value.openDoor)
    end
end

function closingDoor.onStepOut(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return
	end

	local tile = Tile(position)
	if tile:getCreatureCount() > 0 then
		return true
	end

	local newPosition = {x = position.x + 1, y = position.y, z = position.z}
	local query = Tile(newPosition):queryAdd(creature)
	if query ~= RETURNVALUE_NOERROR or query == RETURNVALUE_NOTENOUGHROOM then
		newPosition.x = newPosition.x - 1
		newPosition.y = newPosition.y + 1
		query = Tile(newPosition):queryAdd(creature)
	end

	if query == RETURNVALUE_NOERROR or query ~= RETURNVALUE_NOTENOUGHROOM then
		doRelocate(position, newPosition)
	end

	local i, tileItem, tileCount = 1, true, tile:getThingCount()
	while tileItem and i < tileCount do
		tileItem = tile:getThing(i)
		if tileItem and tileItem:getUniqueId() ~= item.uid and tileItem:getType():isMovable() then
			doRelocate(position, creature:getPosition())
		else
			i = i + 1
		end
	end

	for index, value in ipairs(LevelDoorTable) do
		if value.openDoor == item.itemid then
			item:transform(value.closedDoor)
		end
	end
	for index, value in ipairs(QuestDoorTable) do
		if value.openDoor == item.itemid then
			item:transform(value.closedDoor)
		end
	end
	return true
end

for index, value in ipairs(doorIds) do
    closingDoor:id(value)
end

closingDoor:register()

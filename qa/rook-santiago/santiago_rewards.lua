-- Opt-in reconstruction; not a script from the 0.4 donor.
-- Coordinate checks are a second guard, not a global ItemID registration.
local M = {}
local CHEST, BAG, COAT, CLUB, LEG, FISH = 7757, 2853, 3562, 3270, 7882, 3578

local function advance(player, keys, stage, log)
	player:setStorageValue(keys.stage, stage)
	player:setStorageValue(keys.log, log)
end

function M.claimChest(player, chest, keys)
	local pos = chest:getPosition()
	if chest:getId() ~= CHEST or pos.x ~= 32034 or pos.y ~= 32276 or pos.z ~= 5 then
		return "not_tutorial_chest"
	end
	local stage = player:getStorageValue(keys.stage)
	if stage > 2 then
		return "already_claimed"
	elseif stage ~= 2 then
		return "talk_to_santiago"
	end
	-- A single container transfer means the empty character needs only one slot.
	local bag = Game.createItem(BAG, 1)
	if not bag then
		return "unavailable"
	end
	if not bag:addItem(COAT, 1) then
		bag:remove()
		return "unavailable"
	end
	if player:addItemEx(bag, false) ~= RETURNVALUE_NOERROR then
		bag:remove()
		return "no_space"
	end
	advance(player, keys, 3, 3)
	return "received"
end

function M.claimWeapon(player, keys)
	local stage = player:getStorageValue(keys.stage)
	if stage ~= 3 and stage ~= 4 then
		return "not_ready"
	end
	local armor = player:getSlotItem(CONST_SLOT_ARMOR)
	if not armor or armor:getId() ~= COAT then
		return "wear_coat"
	end
	if not player:addItem(CLUB, 1, false) then
		return "no_space"
	end
	advance(player, keys, 5, 4)
	return "received"
end

function M.turnInLegs(player, keys)
	local stage = player:getStorageValue(keys.stage)
	if stage ~= 5 and stage ~= 6 then
		return "not_ready"
	end
	if player:getItemCount(LEG) < 3 or not player:removeItem(LEG, 3) then
		return "missing_legs"
	end
	player:addExperience(100, true)
	advance(player, keys, 7, 5)
	return "received"
end

function M.claimFish(player, keys)
	if player:getStorageValue(keys.stage) ~= 10 then
		return "not_ready"
	end
	if not player:addItem(FISH, 1, false) then
		return "no_space"
	end
	advance(player, keys, 11, 9)
	return "received"
end

return M

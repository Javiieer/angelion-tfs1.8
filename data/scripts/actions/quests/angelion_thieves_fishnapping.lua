-- The Thieves Guild, mission 6 (Theodore Loveless' room, Liberty Bay).
-- Reference: zimbadev/crystalserver bf510561e00eb0fe6a511e67e8c58ea46dd90bdc,
-- actions_fish_napping_key.lua, actions_fish_napping_door.lua, quest_system2.lua.
-- The native Angelion map uses AID 1001 on door 7941 and goldfish bowl 7938.
-- Same keys in Crystal and in the default XML profile.
local quest = { Questline = 1279985507, Mission06 = 1492493523 }
local doorway = Position(32359, 32787, 6)
local inside = Position(32359, 32788, 6)
local outside = Position(32359, 32786, 6)
local fishPosition = Position(32359, 32791, 6)
local function exact(position, expected)
    return position.x == expected.x and position.y == expected.y and position.z == expected.z
end
local function active(player, stage)
    return player:getStorageValue(quest.Questline) == 6 and player:getStorageValue(quest.Mission06) == stage
end
local function inRange(position, center)
    return position.z == center.z and math.max(math.abs(position.x-center.x), math.abs(position.y-center.y)) <= 1
end
local function isDoor(item)
    return item and item:isItem() and item:getId() == 7941 and item:getActionId() == 1001 and exact(item:getPosition(), doorway)
end

local key = Action()
function key.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local origin = player:getPosition()
    if item:getId() ~= 7934 or item:getTopParent() ~= player or not isDoor(target) then return false end
    if player:isPersistenceQuarantined() or not active(player, 2) or not inRange(origin, doorway) or origin.y >= doorway.y then return true end
    if player:teleportTo(inside) then
        if exact(player:getPosition(), inside) and item:remove(1) then
            player:say("In your haste you break the key while slipping in.", TALKTYPE_MONSTER_SAY)
        else
            if not player:teleportTo(origin) or not exact(player:getPosition(), origin) then
                player:quarantinePersistence("thieves-key-position-rollback")
            end
        end
    end
    return true
end
key:id(7934)
key:register()

local bowl = Action()
function bowl.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 7938 or not exact(item:getPosition(), fishPosition) then return false end
    if player:isPersistenceQuarantined() or not active(player, 2) then return true end
    -- A player carrying the fish after an interrupted older quest can recover
    -- the stage at the real bowl without receiving a duplicate reward.
    if player:getItemCount(7936) > 0 then
        player:setStorageValue(quest.Mission06, 3)
        return true
    end
    local fish = player:addItem(7936, 1, false)
    if fish then
        player:setStorageValue(quest.Mission06, 3)
        if player:getStorageValue(quest.Mission06) ~= 3 then
            if not fish:remove() or player:getItemCount(7936) ~= 0 then
                player:quarantinePersistence("thieves-fish-rollback")
            end
            return true
        end
        player:say("To buy some time you replace the fish with a piece of carrot.", TALKTYPE_MONSTER_SAY)
    else
        player:sendCancelMessage("You don't have enough room to carry the goldfish.")
    end
    return true
end
bowl:position(fishPosition)
bowl:register()

local exit = Action()
function exit.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local origin = player:getPosition()
    if not isDoor(item) then return false end
    if inRange(origin, doorway) and origin.y > doorway.y and active(player, 3) and player:getItemCount(7936) > 0 then
        if player:teleportTo(outside) then
            player:say("You slip through the door.", TALKTYPE_MONSTER_SAY)
        end
    else
        player:say("The fish must be somewhere in this room.", TALKTYPE_MONSTER_SAY)
    end
    return true
end
exit:position(doorway)
exit:register()

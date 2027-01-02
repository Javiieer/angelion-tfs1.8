-- The Thieves Guild, mission 2 (Carlin).
-- Behavior adapted from opentibiabr/canary 42a9b1ad, GPL-compatible:
-- data-otservbr-global/scripts/quests/the_thieves_guild_quest/actions_climbing_vine.lua
-- data-otservbr-global/scripts/actions/tools/lock_pick.lua
-- The converted 8.60 map has these exact objects but not the donor action IDs.
-- Match the historic Crystal keys directly in either NPC backend.
local quest = {Questline = 1279985507, Mission02 = 1492493519}

local function at(position, x, y, z)
    return position.x == x and position.y == y and position.z == z
end

local vine = Action()
function vine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local pos = item:getPosition()
    local destination
    if item:getId() == 7890 and at(pos, 32337, 31814, 7) then
        destination = Position(32336, 31813, 6)
    elseif item:getId() == 7891 and at(pos, 32337, 31814, 6) then
        destination = Position(32337, 31815, 7)
    else
        return false
    end
    if player:isPzLocked() then
        player:sendCancelMessage("You can not enter a protection zone after attacking another player.")
        return true
    end
    if Tile(destination) then
        player:teleportTo(destination)
    end
    return true
end
vine:position(Position(32337, 31814, 7))
vine:position(Position(32337, 31814, 6))
vine:register()

local lockPick = Action()
function lockPick.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 7889 or item:getTopParent() ~= player or not target or not target:isItem() or target:getId() ~= 7892 or not at(target:getPosition(), 32337, 31812, 6) then
        return false
    end
    if player:getStorageValue(quest.Questline) ~= 2 or player:getStorageValue(quest.Mission02) ~= 1 then
        return true
    end
    -- Source rule: on a 30% successful attempt the tool survives;
    -- on failure one lock pick breaks. Do not grant progress without the vase.
    if math.random(100) <= 30 then
        local vase = player:addItem(227, 1, false)
        if vase then
            player:setStorageValue(quest.Mission02, 2)
            if player:getStorageValue(quest.Mission02) == 2 then
                player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your lock pick opens this chest!")
            else
                assert(vase:remove(), "Sarina: vase rollback failed")
            end
        else
            player:sendCancelMessage("You do not have enough room for the vase.")
        end
    elseif item:remove(1) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your lock pick broke.")
    end
    return true
end
lockPick:id(7889)
lockPick:register()

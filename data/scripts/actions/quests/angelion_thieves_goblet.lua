-- The Thieves Guild, mission 5 (Tiquanda smugglers' cave).
-- Reference: zimbadev/crystalserver bf510561e00eb0fe6a511e67e8c58ea46dd90bdc,
-- data-global/startup/tables/chest.lua, item 2469 at 32551,32652,10,
-- classic stolen goblet 7870 and GoldenGoblet storage (not decorative goblet 7369).
local quest = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
if not quest then return end
local goblet = Action()
function goblet.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local pos = item:getPosition()
    if item:getId() ~= 2469 or pos.x ~= 32551 or pos.y ~= 32652 or pos.z ~= 10 then return false end
    if player:getStorageValue(quest.Questline) ~= 5 or player:getStorageValue(quest.Mission05) ~= 1 or player:getStorageValue(quest.GoldenGoblet) >= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The box is empty.")
        return true
    end
    if player:addItem(7870, 1, false) then
        player:setStorageValue(quest.GoldenGoblet, 1)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a stolen golden goblet.")
    else
        player:sendCancelMessage("You do not have enough room to carry the goblet.")
    end
    return true
end
goblet:position(Position(32551, 32652, 10))
goblet:register()

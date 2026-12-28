-- Classic theatre prop room, connected to Percybald's request.
-- Reference: zimbadev/crystalserver bf510561e00eb0fe6a511e67e8c58ea46dd90bdc,
-- data-global/startup/tables/chest.lua, storage 6272, box 2473 at 32367,31781,8.
local quest = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
if not quest then return end
local script = Action()
function script.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local pos = item:getPosition()
    if item:getId() ~= 2473 or pos.x ~= 32367 or pos.y ~= 31781 or pos.z ~= 8 then return false end
    if player:getStorageValue(quest.TheatreScript) < 0 or player:getStorageValue(6272) >= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The box is empty.")
        return true
    end
    if player:addItem(8117, 1, false) then
        player:setStorageValue(6272, 1)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a theatre script.")
    else
        player:sendCancelMessage("You do not have enough room to carry the script.")
    end
    return true
end
script:position(Position(32367,31781,8))
script:register()

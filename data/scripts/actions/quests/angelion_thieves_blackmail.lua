-- The Thieves Guild, mission 7 (Venore guard barracks).
-- Reference: zimbadev/crystalserver bf510561e00eb0fe6a511e67e8c58ea46dd90bdc,
-- data-global/startup/tables/chest.lua, drawer 2433 at 32902,32143,4,
-- reward 7935, CompromisingLetter claim. The native map has this exact drawer.
local quest = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
if not quest then return end
local letter = Action()
function letter.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local p = item:getPosition()
    if item:getId() ~= 2433 or p.x ~= 32902 or p.y ~= 32143 or p.z ~= 4 then return false end
    if player:getStorageValue(quest.Questline) ~= 7 or player:getStorageValue(quest.Mission07) ~= 1 or player:getStorageValue(quest.CompromisingLetter) >= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The drawer is empty.")
        return true
    end
    if player:addItem(7935, 1, false) then
        player:setStorageValue(quest.CompromisingLetter, 1)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a compromising letter.")
    else
        player:sendCancelMessage("You do not have enough room to carry the letter.")
    end
    return true
end
letter:position(Position(32902, 32143, 4))
letter:register()

-- The Postman Missions: mission 5, present for Dermot.
local quest = Storage and Storage.Quest and Storage.Quest.U7_24 and Storage.Quest.U7_24.ThePostmanMissions
if not quest then return end
local chest = Action()
function chest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 2472 then
        return false
    end
    if player:getStorageValue(quest.Mission05) ~= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
        return true
    end
    if not player:addItem(3218, 1, false) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a present, but cannot carry it.")
        return true
    end
    player:setStorageValue(quest.Mission05, 2)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a present.")
    return true
end
chest:position(Position(32569, 32024, 6))
chest:register()


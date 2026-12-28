-- The Postman Missions: mission 9, Dear Santa.
local quest = Storage and Storage.Quest and Storage.Quest.U7_24 and Storage.Quest.U7_24.ThePostmanMissions
if not quest then return end
local chest = Action()
function chest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 2472 then
        return false
    end
    if player:getStorageValue(quest.Mission09) ~= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
        return true
    end
    if not player:addItem(3217, 1, false) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a letterbag, but cannot carry it.")
        return true
    end
    player:setStorageValue(quest.Mission09, 2)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a letterbag.")
    return true
end
chest:position(Position(32567, 32024, 6))
chest:register()

local mail = Action()
function mail.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not target or not target:isItem() or target:getId() ~= 3221 or item:getTopParent() ~= player then
        return false
    end
    local pos = target:getPosition()
    if pos.x ~= 31948 or pos.y ~= 31711 or pos.z ~= 6 or player:getStorageValue(quest.Mission09) ~= 2 then
        return false
    end
    item:transform(2859)
    if item:getId() ~= 2859 then
        return false
    end
    player:setStorageValue(quest.Mission09, 3)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You deliver the letters to Santa Claus.")
    return true
end
mail:id(3217)
mail:register()

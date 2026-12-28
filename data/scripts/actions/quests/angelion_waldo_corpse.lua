-- The Postman Missions: mission 8, the missing courier.
-- The donor map contains an untagged dead human at this exact location.
local postman = Storage and Storage.Quest and Storage.Quest.U7_24 and Storage.Quest.U7_24.ThePostmanMissions
if not postman then return end
local waldoCorpse = Action()
function waldoCorpse.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 4240 then
        return false
    end
    local mission = postman.Mission08
    if player:getStorageValue(mission) ~= 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You find nothing else.")
        return true
    end
    if not player:addItem(3219, 1, false) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a posthorn, but cannot carry it.")
        return true
    end
    player:setStorageValue(mission, 2)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found Waldo's posthorn.")
    return true
end
waldoCorpse:position(Position(32514, 32248, 8))
waldoCorpse:register()

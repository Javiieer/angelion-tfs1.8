local flower = Action()

function flower.onUse(player, item)
    local pos = item:getPosition()
    if player:getInstanceId() ~= 0 or item:getId() ~= 9226 or item.actionid ~= 1800 or
        pos.x ~= 32005 or pos.y ~= 32139 or pos.z ~= 3 then
        return false
    end

    local quest = player:kv():scoped("angelion-rook")
    -- Legacy claim storage 22001 (any value other than -1 means already claimed).
    if player:getStorageValue(22001) ~= -1 or quest:get("honey-flower") then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "There are no more honey flowers.")
        return true
    end

    if not player:addItem(2984, 1, false) then
        player:sendCancelMessage("You don't have enough room for the honey flower.")
        return true
    end
    quest:set("honey-flower", true)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a honey flower.")
    return true
end

flower:aid(1800)
flower:register()

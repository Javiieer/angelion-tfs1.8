return function(player, prize)
    if prize.arena and player:getStorageValue(42355) < prize.arena then
        player:sendCancelMessage("Complete this arena level first.")
        return true
    end
    local current = player:getStorageValue(prize.key)
    if (current ~= -1 and not ((prize.allowZero or prize.arena) and current == 0)) or
        (prize.key == 61904 and player:getStorageValue(61905) > 0) then
        player:sendTextMessage(MESSAGE_INFO_DESCR, prize.empty)
        return true
    end
    local function grant()
        if not prize.contents and not prize.text and not prize.aid then
            return player:addItemExact(prize.item, prize.count)
        end
        local gift = Game.createItem(prize.item, 1)
        if not gift then return false end
        if prize.aid then gift:setActionId(prize.aid) end
        if prize.text then gift:setAttribute(ITEM_ATTRIBUTE_TEXT, prize.text) end
        for _, child in ipairs(prize.contents or {}) do
            local nested = gift:isContainer() and gift:addItem(child[1], child[2])
            if nested and child[3] then nested:setAttribute(ITEM_ATTRIBUTE_TEXT, child[3]) end
            if not nested then
                gift:remove()
                return false
            end
        end
        if player:addItemEx(gift, false) ~= RETURNVALUE_NOERROR then
            gift:remove()
            return false
        end
        return true
    end
    if not grant() then
        player:sendCancelMessage("You do not have enough room or capacity.")
        return true
    end
    player:setStorageValue(prize.key, 1)
    if prize.effect then player:getPosition():sendMagicEffect(prize.effect) end
    if prize.outfit then
        player:addOutfitAddon(player:getSex() == 1 and 289 or 288, 3)
        player:getPosition():sendMagicEffect(49)
    end
    player:sendTextMessage(MESSAGE_INFO_DESCR, prize.message)
    return true
end

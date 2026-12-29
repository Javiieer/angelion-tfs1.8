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
        -- This one donor ring auto-equips as 3099. The generic exact
        -- helper counts 3097 after insertion and can report a false failure
        -- despite the same actual object already in the ring slot.
        if prize.key == 11191 and prize.item == 3097 and prize.count == 1 then
            local ring = Game.createItem(3097, 1)
            if not ring then return false end
            if player:addItemEx(ring, false) ~= RETURNVALUE_NOERROR then
                ring:remove()
                return false
            end
            local id = ring:getId()
            if ring:getTopParent() == player and ring:getCount() == 1 and
                (id == 3097 or (id == 3099 and player:getSlotItem(CONST_SLOT_RING) == ring)) then
                return true
            end
            -- Never accept a foreign object, unexpected transform, or
            -- misplaced ring as a successful grant. Revoke only this gift.
            ring:remove()
            return false
        end
        -- POI UID10547 has the same native auto-equip identity issue:
        -- the exact helper counts only 6529, but equipping transforms
        -- this very item into 3549. Verify the specific gift, never count
        -- another equipped object or grant the active form directly.
        if prize.key == 10547 and prize.item == 6529 and prize.count == 1 then
            local boots = Game.createItem(6529, 1)
            if not boots then return false end
            if player:addItemEx(boots, false) ~= RETURNVALUE_NOERROR then
                boots:remove()
                return false
            end
            local id = boots:getId()
            if boots:getTopParent() == player and boots:getCount() == 1 and
                (id == 6529 or (id == 3549 and player:getSlotItem(CONST_SLOT_FEET) == boots)) then
                return true
            end
            -- Roll back this gift only, not pre-existing equipment.
            boots:remove()
            return false
        end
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

-- Guard a registration against reused identifiers and displaced map objects.
return function(kind, selector, number, anchors, callback)
    local action = kind == 'Use'
    local event = action and Action() or MoveEvent()
    if not action then event:type(kind:lower()) end
    local object = kind=='AddItem' or kind=='RemoveItem'
    if object then event:tileItem(true) end
    local function dispatch(creature, item, position, ...)
        if (not object and not creature:isPlayer()) or not item then return not action end
        local actual = selector == 'uid' and item:getUniqueId() or item:getActionId()
        if actual ~= number then return not action end
        local id = item:getId()
        if action and number==24151 and position.x==CONTAINER_POSITION and id==Angelion18.client(11073) then
            return callback(creature,item,position,...)
        end
        if action and number==18899 and position.x==CONTAINER_POSITION and id==Angelion18.client(2006) then
            return callback(creature,item,position,...)
        end
        for _, anchor in ipairs(anchors) do
            local p = anchor[1]
            if p[1] == position.x and p[2] == position.y and p[3] == position.z
                and ((not action and (number < 1001 or number > 1006)) or id == anchor[2]
                or ((anchor[2] == 2772 or anchor[2] == 2773) and (id == 2772 or id == 2773))) then
                local result = callback(creature, item, position, ...)
                return result ~= false and result ~= 0
            end
        end
        return not action
    end
    event['on' .. kind] = dispatch
    event[selector](event, number)
    assert(event:register(), 'Angelion ' .. kind .. ' ' .. selector .. ' ' .. number)
end

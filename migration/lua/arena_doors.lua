-- Physical Arena doors: never convert an absent native use target to a legacy thing.
return function(player, door, position)
    local function deny(message)
        player:sendTextMessage(MESSAGE_INFO_DESCR, message)
        return true
    end
    if not door then
        return deny("You can not enter room.")
    end
    local aid = door:getActionId()
    local paid = aid == 42357
    local rank = player:getStorageValue(42355)
    local allowed = (paid and player:getStorageValue(42351) == 1)
        or (aid == 42366 and rank >= 1)
        or (aid == 42376 and rank >= 2)
        or (aid == 42386 and rank == 3)
    if not allowed then
        return deny(paid and "You must pay first." or "You can not enter room.")
    end

    local at = door:getPosition()
    local from = player:getPosition()
    -- Use the real door and actor positions, not a potentially absent use target.
    -- The donor doors are crossed east/west; a north/south or remote use has no
    -- unambiguous opposite side. An adjacent diagonal retains donor behavior.
    if not position or position.x ~= at.x or position.y ~= at.y or position.z ~= at.z
        or from.z ~= at.z or math.abs(from.x - at.x) ~= 1 or math.abs(from.y - at.y) > 1 then
        return deny("You can not enter room.")
    end
    local destination = Position(at.x + (from.x < at.x and 1 or -1), at.y, at.z)
    local tile = Tile(destination)
    if not tile or not tile:getGround() or tile:hasProperty(CONST_PROP_BLOCKSOLID)
        or tile:queryAdd(player, 0) ~= RETURNVALUE_NOERROR then
        return deny("You can not enter room.")
    end

    if not player:teleportTo(destination, true, CONST_ME_NONE) then
        return deny("You can not enter room.")
    end
    return true
end

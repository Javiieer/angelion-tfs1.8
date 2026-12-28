return function(player,item,pos,from)
    local aid=item:getActionId()
    local coords=destinations[aid]
    if not coords or not player:isPlayer() or item:getId()~=1949 then return true end
    local to=Position(table.unpack(coords))
    if player:getStorageValue(62378)~=1 or not Tile(to) or not player:teleportTo(to) then
        if from and from.x~=CONTAINER_POSITION and Tile(from) then player:teleportTo(from,true) end
        return true
    end
    for _,point in ipairs({pos,to}) do
        point:sendMagicEffect(CONST_ME_POISONAREA)
        point:sendMagicEffect(CONST_ME_TELEPORT)
    end
    if aid==62376 then player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"You discovered a secret tunnel.") end
    if aid==62377 then player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"You entered the tunnel to deeper Banuta.") end
    return true
end

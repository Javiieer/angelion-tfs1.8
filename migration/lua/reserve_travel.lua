-- Only used by modules outside data. No inferred trigger positions.
return function(player,item,pos,from)
    if not player:isPlayer() or not item then return true end
    local id=spec.uid and item:getUniqueId() or item:getActionId()
    if id~=spec.id then return true end
    if spec.town then
        local town=Town(spec.town)
        if town and player:setTown(town) then
            player:sendTextMessage(MESSAGE_INFO_DESCR,"Welcome to Rookgaard!")
        end
        return true
    end
    local function back()
        if from and from.x~=CONTAINER_POSITION and Tile(from) then player:teleportTo(from,true) end
        return true
    end
    local destination=Position(table.unpack(spec.destination))
    if spec.cost and player:getItemCount(spec.cost)<1 then return back() end
    if not Tile(destination) or not player:teleportTo(destination,true) then return back() end
    if spec.cost and not player:removeItem(spec.cost,1) then return back() end
    if spec.storage then player:setStorageValue(spec.storage,1) end
    if spec.id==32772 then
        player:say("HISSSSSSSSSSSSSSSS",TALKTYPE_MONSTER_SAY)
        Position(32888,32632,11):sendMagicEffect(20)
    end
    destination:sendMagicEffect(spec.effect or CONST_ME_TELEPORT)
    return true
end

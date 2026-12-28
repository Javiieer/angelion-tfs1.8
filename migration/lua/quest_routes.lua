-- Giorox 8.60. The event dispatcher has already checked the source tile.
return function(player,item,p,from)
    local uid=item:getUniqueId()
    local unique=uid>0 and uid<=65535
    local row=routes[unique and uid or item:getActionId()]
    if not row or (row.selector=="uid")~=unique or item:getId()~=row.cid then return true end
    if row.temporary and not item:getCustomAttribute("angelion-inquisition") then return true end
    local function back()
        if from and Tile(from) then player:teleportTo(from,true,CONST_ME_NONE) end
    end
    if row.minimum and player:getStorageValue(56123)<row.minimum then
        back()
        player:getPosition():sendMagicEffect(10)
        player:say("You don't have enough energy to enter this portal",TALKTYPE_MONSTER_SAY)
        return true
    end
    if row.book and player:getItemCount(row.book)<1 then
        back()
        p:sendMagicEffect(10)
        return true
    end
    local dest=Position(table.unpack(row.dest))
    local tile=Tile(dest)
    -- Native teleport uses FLAG_NOLIMIT; explicitly refuse a solid or groundless arrival.
    if not tile or not tile:getGround() or tile:hasProperty(CONST_PROP_BLOCKSOLID) or not player:teleportTo(dest,row.push or false,CONST_ME_NONE) then
        back()
        return true
    end
    local reached=player:getPosition()
    if reached.x~=dest.x or reached.y~=dest.y or reached.z~=dest.z then return true end
    if row.grant and player:getStorageValue(56123)<row.grant then
        player:setStorageValue(56123,row.grant)
    end
    if row.originEffect then p:sendMagicEffect(row.originEffect) end
    if row.effect then dest:sendMagicEffect(row.effect) end
    if row.text then player:say(row.text,TALKTYPE_MONSTER_SAY) end
    return true
end

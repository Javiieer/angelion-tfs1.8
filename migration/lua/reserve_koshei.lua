-- Neither of the source AIDs is present. Never clean a room by deleting its occupants.
return function(player,item,pos)
    if not player:isPlayer() or not item or item:getActionId()~=spec.id or
            player:getItemCount(Angelion18.client(8266))<1 then return true end
    local spawn=Position(pos.x,pos.y-10,pos.z)
    if spawn.z~=12 or spawn.x<33264 or spawn.x>33278 or spawn.y<32402 or spawn.y>32417 then return true end
    local tile=Tile(spawn)
    if not tile or tile:getCreatureCount()>0 then return true end
    for _,creature in ipairs(Game.getSpectators(Position(33271,32409,12),false,false,7,7,7,8)) do
        if creature:getId()~=player:getId() then return true end
    end
    Game.createMonster("Koshei the Deathless",spawn,false,false)
    return true
end

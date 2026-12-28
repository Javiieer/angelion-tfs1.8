-- Old task gates remain unregistered until the absent AIDs are located.
return function(player,item,pos,from)
    if not player:isPlayer() or not item or item:getActionId()~=spec.id then return true end
    local exit=Position(table.unpack(spec.exit))
    local function reject(reason)
        player:sendCancelMessage(reason)
        if Tile(exit) then player:teleportTo(exit,true)
        elseif from and Tile(from) then player:teleportTo(from,true) end
        return true
    end
    if player:getStorageValue(spec.required)~=1 then return reject("Complete the task first.") end
    if player:getStorageValue(spec.used)~=-1 then return reject("You already had your chance.") end
    local spawn=Position(table.unpack(spec.spawn))
    local dest=Position(table.unpack(spec.destination))
    if not Tile(dest) or not Tile(spawn) or not Tile(exit) then return reject("The arena is unavailable.") end
    if Tile(dest):getCreatureCount()>0 or Tile(spawn):getCreatureCount()>0 then
        return reject("The arena is occupied.")
    end
    for _,creature in ipairs(Game.getSpectators(spawn,false,false,12,12,12,12)) do
        if creature:isMonster() and creature:getName()==spec.name then return reject("The boss is busy.") end
    end
    local boss=Game.createMonster(spec.name,spawn,false,false)
    if not boss then return reject("The boss is unavailable.") end
    if not player:teleportTo(dest) then
        boss:remove()
        return reject("The entrance is blocked.")
    end
    player:setStorageValue(spec.used,1)
    dest:sendMagicEffect(CONST_ME_TELEPORT)
    return true
end

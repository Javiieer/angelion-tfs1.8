-- Room coordinates and lists come from movements/scripts/tasks.lua.
return function(rooms, player, item, from)
    local uid = item:getUniqueId()
    local room = rooms[uid]
    local key = uid < 14500 and uid + 100 or uid
    local function reject(reason)
        if from and from.x~=CONTAINER_POSITION and Tile(from) then player:teleportTo(from, true) end
        player:sendCancelMessage(reason)
        return true
    end
    if item:getId()~=1949 or not room or player:getStorageValue(key) ~= 1 then
        return reject('You do not have access to this room.')
    end
    local dest, spawn = Position(room.telePos), Position(room.spawnPos)
    if not Tile(dest) or not Tile(spawn) then return reject('This room is unavailable.') end
    for x = room.from.x, room.to.x do
        for y = room.from.y, room.to.y do
            local tile = Tile(Position(x,y,room.from.z))
            if tile and tile:getCreatureCount() > 0 then
                return reject('Someone else is in the room.')
            end
        end
    end
    local boss = Game.createMonster(room.monsters[math.random(#room.monsters)], spawn)
    if not boss then return reject('The boss is unavailable.') end
    if not player:teleportTo(dest) then
        boss:remove()
        return reject('The destination is blocked.')
    end
    player:setStorageValue(key, 2)
    spawn:sendMagicEffect(CONST_ME_TELEPORT)
    return true
end

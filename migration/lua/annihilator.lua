-- UID 5000. Only clean up monsters spawned by this lever.
local demons = {}
-- Four original spawn centers contain solid coal basins in the preserved map.
-- Prefer the adjacent open tile in each original lane; never reserve a team destination.
local spots = {{33219,31657},{33221,31657},{33220,31661},{33222,31661},{33223,31659},{33224,31659}}
local function cleanup()
    for _, id in ipairs(demons) do
        local monster = Monster(id)
        if monster and monster:getName():lower() == 'demon' then monster:remove() end
    end
    demons = {}
end
return function(player, lever)
    local function reject(text)
        player:sendCancelMessage(text)
        return true
    end
    local room = Game.getSpectators(Position(33221,31659,13),false,false,4,3,4,4)
    for _, other in ipairs(room) do
        if other:isPlayer() then return reject('There is already a team in the quest room.') end
    end
    if lever:getId() == 2773 then
        cleanup()
        lever:transform(2772)
        return true
    end
    if #room > 0 then return reject('The quest room is occupied.') end
    local team = {}
    for i=1,4 do
        local origin = Position(33226-i,31671,13)
        local dest = Position(33223-i,31659,13)
        local tile = Tile(origin)
        local member = tile and tile:getTopCreature()
        if not member or not member:isPlayer() or member:getLevel() < 100 then
            return reject('You need four players of level 100 or higher.')
        end
        if not Tile(dest) then return reject('The destination is missing.') end
        team[i] = {member=member,origin=origin,dest=dest}
    end
    local gate = Tile(Position(33225,31659,13))
    local closed = Angelion18.client(5108)
    local door = gate and (gate:getItemById(closed) or gate:getItemById(Angelion18.client(5109))
        or gate:getItemById(Angelion18.client(5107)))
    if not door then return reject('The quest gate is missing.') end
    for _, point in ipairs(spots) do
        local spawn = Position(point[1],point[2],13)
        local tile = Tile(spawn)
        if not tile or tile:hasProperty(CONST_PROP_BLOCKSOLID) or tile:getTopCreature() then
            cleanup()
            return reject('Could not prepare the encounter.')
        end
        local monster = Game.createMonster('Demon', spawn)
        if not monster then
            cleanup()
            return reject('Could not prepare the encounter.')
        end
        demons[#demons+1] = monster:getId()
        -- The engine may otherwise randomly relocate a monster onto a team destination.
        local actual = monster:getPosition()
        if actual.x ~= spawn.x or actual.y ~= spawn.y or actual.z ~= spawn.z then
            cleanup()
            return reject('Could not prepare the encounter.')
        end
    end
    for i, entry in ipairs(team) do
        if not entry.member:teleportTo(entry.dest, false) then
            cleanup()
            for j=1,i-1 do team[j].member:teleportTo(team[j].origin,true) end
            return reject('The destination is blocked.')
        end
    end
    -- The donor closes the open gate for each new team. The preserved OTBM instead
    -- starts with its locked variant; prepare the same closed, usable door in both cases.
    if door:getId() ~= closed then
        door:transform(closed)
        if not gate:getItemById(closed) then
            cleanup()
            for _, entry in ipairs(team) do entry.member:teleportTo(entry.origin, true) end
            return reject('Could not prepare the quest gate.')
        end
    end
    lever:transform(2773)
    return true
end

-- UID 5000. Only clean up monsters spawned by this lever.
local demons = {}
local spots = {{33220,31657},{33222,31657},{33219,31661},{33221,31661},{33223,31659},{33224,31659}}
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
    for _, point in ipairs(spots) do
        local monster = Game.createMonster('Demon', Position(point[1],point[2],13))
        if not monster then
            cleanup()
            return reject('Could not prepare the encounter.')
        end
        demons[#demons+1] = monster:getId()
    end
    for i, entry in ipairs(team) do
        if not entry.member:teleportTo(entry.dest, false) then
            cleanup()
            for j=1,i-1 do team[j].member:teleportTo(team[j].origin,true) end
            return reject('The destination is blocked.')
        end
    end
    local gate = Tile(Position(33225,31659,13))
    local door = gate and gate:getItemById(Angelion18.client(5109))
    if door then door:transform(Angelion18.client(5108)) end
    lever:transform(2773)
    return true
end

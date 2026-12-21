-- Svargrond. Keep occupancy by numeric player and monster IDs for this process only.
local rooms, sessions = {}, {}
local exit = Position(32222,31080,6)
local function release(id)
    local slot = sessions[id]
    if not slot then return end
    rooms[slot.room], sessions[id] = nil, nil
    if slot.monster then
        local monster = Monster(slot.monster)
        if monster then monster:remove() end
    end
end
local function finish(player, success)
    local level = math.max(0, player:getStorageValue(42355))
    release(player:getId())
    player:setStorageValue(42352, 0)
    player:setStorageValue(42350, 0)
    if success then
        player:setStorageValue(42355, level+1)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'Arena level completed. Claim your reward!')
    else
        for i = 0,9 do player:setStorageValue(42300+level*10+i, 0) end
    end
end
local function leave(player, success)
    if player:teleportTo(exit, true) then finish(player, success) end
    return true
end
local kill = CreatureEvent('AngelionArenaKill')
function kill.onKill(player, target)
    local slot = sessions[player:getId()]
    if slot and target:getId() == slot.monster then
        slot.monster = nil
        player:setStorageValue(slot.key, 1)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You can enter the next room!')
    end
    return true
end
kill:register()
local login = CreatureEvent('AngelionArenaLogin')
function login.onLogin(player)
    player:registerEvent('AngelionArenaKill')
    if player:getStorageValue(42355) < 0 then player:setStorageValue(42355, 0) end
    if player:getStorageValue(42352) == 1 then leave(player, false) end
    return true
end
login:register()
local tick = GlobalEvent('AngelionArenaClock')
function tick.onThink()
    for id, slot in pairs(sessions) do
        local player = Player(id)
        if not player then
            release(id)
        elseif player:getHealth() <= 0 then
            finish(player, false)
        elseif os.time() >= slot.deadline then
            leave(player, false)
        end
    end
    return true
end
tick:interval(1000)
tick:register()

local function step(player, item, pos, from)
    local aid, id = item:getActionId(), player:getId()
    local previous = sessions[id]
    local function reject(text)
        player:teleportTo(from, true)
        player:sendCancelMessage(text)
        return true
    end
    if aid >= 42321 and aid <= 42330 then
        if previous then return leave(player, false) end
        return reject('You are not in the arena.')
    end
    local level = math.max(0, player:getStorageValue(42355))
    if level >= 3 then return reject('You have completed all arena levels.') end
    if aid == 42300 then
        if previous or player:getStorageValue(42351) ~= 1 then return reject('Speak to Halvar first.') end
    elseif not previous or previous.room + 1 ~= aid or previous.monster then
        return reject('Defeat the current opponent first.')
    end
    if aid == 42310 then return leave(player, true) end
    if rooms[aid] then return reject('The next arena room is occupied.') end
    local key = aid + level*10
    local coords = locations[aid]
    local spawn = Position(coords[1]-1, coords[2]-1, coords[3])
    local monster = Game.createMonster(names[key], spawn)
    if not monster then return reject('This room is unavailable.') end
    if not player:teleportTo(Position(table.unpack(coords)), true) then
        monster:remove()
        return reject('This room is blocked.')
    end
    release(id)
    local deadline = os.time()+240
    rooms[aid] = id
    sessions[id] = {room=aid, key=key, monster=monster:getId(), deadline=deadline}
    player:setStorageValue(42350, deadline)
    player:setStorageValue(42351, 0)
    player:setStorageValue(42352, 1)
    return true
end
return step

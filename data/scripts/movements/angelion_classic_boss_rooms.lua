-- Angelion / Giorox (GPL-3.0), original movements/scripts/tasks.lua.
-- Only rooms with a permit granted by the restored classic task progression.
-- The opt-in generated migration profile owns its corresponding UID handlers.
if Angelion18 and Angelion18.tasks then return end
local rooms = {
    [14001] = { entrance = Position(31926, 31071, 10), destination = Position(31914, 31071, 10), spawn = Position(31905, 31071, 10), first = Position(31900, 31064, 10), last = Position(31918, 31081, 10), monsters = { "Leviathan" } },
    [14002] = { entrance = Position(32842, 32660, 11), destination = Position(32842, 32668, 11), spawn = Position(32842, 32673, 11), first = Position(32836, 32665, 11), last = Position(32849, 32677, 11), monsters = { "The Noxious Spawn" } },
    [14003] = { entrance = Position(33046, 32439, 11), destination = Position(33028, 32427, 12), spawn = Position(33028, 32421, 12), first = Position(33020, 32415, 12), last = Position(33035, 32430, 12), monsters = { "Necropharus" } },
    [14004] = { entrance = Position(32450, 31988, 9), destination = Position(32458, 31993, 9), spawn = Position(32458, 32004, 9), first = Position(32453, 31992, 9), last = Position(32464, 32008, 9), monsters = { "The Horned Fox" } },
    [14005] = { entrance = Position(31977, 32853, 1), destination = Position(31975, 32896, 0), spawn = Position(31982, 32896, 0), first = Position(31972, 32890, 0), last = Position(31988, 32904, 0), monsters = { "Lethal Lissy", "Ron The Ripper", "Deadeye Devious", "Brutus Bloodbeard" } },
    [14007] = { entrance = Position(32608, 32714, 8), destination = Position(32610, 32724, 8), spawn = Position(32611, 32727, 8), first = Position(32606, 32720, 8), last = Position(32620, 32733, 8), monsters = { "The Snapper" } },
    [14008] = { entrance = Position(32822, 32693, 8), destination = Position(32815, 32704, 8), spawn = Position(32816, 32708, 8), first = Position(32810, 32701, 8), last = Position(32824, 32713, 8), monsters = { "Hide" } },
    [14012] = { entrance = Position(32104, 31116, 2), destination = Position(32102, 31125, 2), spawn = Position(32101, 31130, 2), first = Position(32095, 31122, 2), last = Position(32108, 31136, 2), monsters = { "Shardhead" } },
    [14019] = { entrance = Position(32758, 31245, 9), destination = Position(32759, 31253, 9), spawn = Position(32759, 31256, 9), first = Position(32755, 31250, 9), last = Position(32764, 31259, 9), monsters = { "Esmeralda" } },
    [14020] = { entrance = Position(32814, 32280, 8), destination = Position(32804, 32280, 8), spawn = Position(32800, 32280, 8), first = Position(32794, 32273, 8), last = Position(32807, 32288, 8), monsters = { "The Old Widow" } },
    [14021] = { entrance = Position(32920, 32883, 8), destination = Position(32921, 32894, 8), spawn = Position(32921, 32899, 8), first = Position(32915, 32891, 8), last = Position(32927, 32904, 8), monsters = { "The Many" } },
    [14022] = { entrance = Position(33251, 31719, 14), destination = Position(33259, 31695, 15), spawn = Position(33257, 31702, 15), first = Position(33252, 31691, 15), last = Position(33266, 31708, 15), monsters = { "Stonecracker" } },
}
local roomEvent = MoveEvent()
function roomEvent.onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then return true end
    local uid = item:getUniqueId()
    local room = rooms[uid]
    if not room or item:getId() ~= 1949 or position.x ~= room.entrance.x or position.y ~= room.entrance.y or position.z ~= room.entrance.z then return true end
    local key = uid + 100
    local function reject(reason)
        player:teleportTo(fromPosition, true)
        player:sendCancelMessage(reason)
        return true
    end
    if player:getStorageValue(key) ~= 1 then return reject('You do not have access to this room.') end
    if not Tile(room.destination) or not Tile(room.spawn) then return reject('This room is unavailable.') end
    for x=room.first.x,room.last.x do
        for y=room.first.y,room.last.y do
            local tile=Tile(Position(x,y,room.first.z))
            if tile and tile:getCreatureCount()>0 then
                -- The original Necropharus arena has four mapped Necromancers.
                if uid ~= 14003 then return reject('Someone else is in the room.') end
                for _, occupant in ipairs(tile:getCreatures() or {}) do
                    if not occupant:isMonster() or occupant:getName():lower() ~= 'necromancer' or occupant:getMaster() then
                        return reject('Someone else is in the room.')
                    end
                end
            end
        end
    end
    local boss = Game.createMonster(room.monsters[math.random(#room.monsters)], room.spawn)
    if not boss then return reject('The boss is unavailable.') end
    if not player:teleportTo(room.destination) then
        boss:remove()
        return reject('The destination is blocked.')
    end
    player:setStorageValue(key,2)
    room.spawn:sendMagicEffect(CONST_ME_TELEPORT)
    return true
end
roomEvent:type('stepin')
for uid in pairs(rooms) do roomEvent:uid(uid) end
roomEvent:register()

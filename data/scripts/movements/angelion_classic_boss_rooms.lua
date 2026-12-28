-- Angelion / Giorox (GPL-3.0), original movements/scripts/tasks.lua.
-- First verified room from the classic task sequence; generated profile owns its own UID handlers.
if Angelion18 and Angelion18.tasks then return end
local entrance = Position(32608, 32714, 8)
local destination = Position(32610, 32724, 8)
local spawn = Position(32611, 32727, 8)
local room = MoveEvent()
function room.onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then return true end
    if item:getUniqueId() ~= 14007 or item:getId() ~= 1949 or position.x ~= entrance.x or position.y ~= entrance.y or position.z ~= entrance.z then return true end
    local function reject(reason)
        player:teleportTo(fromPosition, true)
        player:sendCancelMessage(reason)
        return true
    end
    if player:getStorageValue(14107) ~= 1 then return reject('You do not have access to this room.') end
    if not Tile(destination) or not Tile(spawn) then return reject('This room is unavailable.') end
    for x=32606,32620 do
        for y=32720,32733 do
            local tile=Tile(Position(x,y,8))
            if tile and tile:getCreatureCount()>0 then return reject('Someone else is in the room.') end
        end
    end
    local boss = Game.createMonster('The Snapper', spawn)
    if not boss then return reject('The boss is unavailable.') end
    if not player:teleportTo(destination) then
        boss:remove()
        return reject('The destination is blocked.')
    end
    player:setStorageValue(14107,2)
    spawn:sendMagicEffect(CONST_ME_TELEPORT)
    return true
end
room:type("stepin")
room:uid(14007)
room:register()

-- Only the two AID 4214 gates present in Angelion's converted global map.
local door = Action()
function door.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local gate = item:getPosition()
    local origin = player:getPosition()
    if player:getInstanceId() ~= 0 or item:getId() ~= 1646 or item.actionid ~= 4214 or
        gate.x ~= 32282 or gate.z ~= 9 or (gate.y ~= 32211 and gate.y ~= 32214) or
        origin.z ~= gate.z or origin.y ~= gate.y or math.abs(origin.x - gate.x) ~= 1 then
        return false
    end
    local entering = origin.x < gate.x
    if entering then
        -- The two-room footprint lies west of the dividing wall.
        for x = 32283, 32285 do
            for y = gate.y - 1, gate.y do
                local tile = Tile(Position(x, y, gate.z))
                for _, creature in ipairs(tile and tile:getCreatures() or {}) do
                    if creature:isPlayer() and creature:getInstanceId() == 0 then
                        player:sendCancelMessage("This training room is occupied.")
                        return true
                    end
                end
            end
        end
    end
    local dest = Position(gate.x + (entering and 1 or -1), gate.y, gate.z)
    local tile = Tile(dest)
    if not tile or tile:getCreatureCount() > 0 or tile:queryAdd(player) ~= RETURNVALUE_NOERROR or
        not player:teleportTo(dest, false, CONST_ME_NONE) then
        player:sendCancelMessage("The training doorway is blocked.")
        return true
    end
    origin:sendMagicEffect(CONST_ME_LOSEENERGY)
    gate:sendMagicEffect(CONST_ME_ENERGYHIT)
    dest:sendMagicEffect(CONST_ME_HITAREA)
    return true
end
door:aid(4214)
door:register()

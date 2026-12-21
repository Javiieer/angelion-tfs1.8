-- The non-native teleport on this tile stores destination (0,0,0).
-- Angelion legacy's MoveEvent owns the route and requires four approved forms.
local portalPosition = Position(32732, 32264, 15)
local thronePosition = Position(32786, 32308, 15)
local approachPosition = Position(32732, 32265, 15)
local formsStorage = 356

local pumin = MoveEvent()
function pumin.onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player or position ~= portalPosition or player:getPosition() ~= position then
        return true
    end

    if player:getStorageValue(formsStorage) == 2 then
        return player:teleportTo(thronePosition, true, CONST_ME_NONE)
    end

    -- A reconnect on the portal may not have a valid previous square.
    local previous = fromPosition
    if previous == position or previous.z ~= position.z or
        math.abs(previous.x - position.x) > 1 or math.abs(previous.y - position.y) > 1 then
        previous = approachPosition
    end
    local returned = player:teleportTo(previous, true, CONST_ME_NONE)
    if not returned and previous ~= approachPosition then
        returned = player:teleportTo(approachPosition, true, CONST_ME_NONE)
    end
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_ORANGE, "You do not have access to Pumin's Throne Room.")
    return returned
end

pumin:type("stepin")
pumin:uid(9900)
pumin:register()

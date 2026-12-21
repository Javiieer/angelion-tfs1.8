-- Only the two original StepIn registrations. Leave StepOut to the
-- native wooden-floor handler (453 -> 452).
local bridge = MoveEvent()
local rows = {[8800] = 32192, [8801] = 32193}

function bridge.onStepIn(creature, item, position)
    local y = rows[item.uid]
    local id = item:getId()
    if not y or position.x ~= 32057 or position.y ~= y or position.z ~= 7 or
        (id ~= 452 and id ~= 453) then
        return true
    end

    local player = creature:getPlayer()
    if not player or player:getInstanceId() ~= 0 then
        return true
    end

    if player:isPremium() then
        if id == 452 then
            item:transform(453)
        end
        return true
    end

    -- Both rows have a donor-defined return tile on the free (east) side.
    local dest = Position(32060, y, 7)
    if not player:teleportTo(dest, false, CONST_ME_NONE) then
        -- A changed map can invalidate the landing. The neighboring row
        -- has a second verified landing on the same side of the bridge.
        dest = Position(32060, y == 32192 and 32193 or 32192, 7)
        if not player:teleportTo(dest, false, CONST_ME_NONE) then
            player:sendCancelMessage("The bridge return position is not available.")
            return false
        end
    end
    dest:sendMagicEffect(CONST_ME_MAGIC_BLUE)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sorry, you don't have a premium account.")
    return true
end

bridge:type("stepin")
bridge:uid(8800, 8801)
bridge:register()

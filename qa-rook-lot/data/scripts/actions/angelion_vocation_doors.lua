-- Only the four original doors; their traversable axis is north/south.
local doors = {
    [4531] = {x=32085, y=32003, z=8, id=1676, voc=1, promoted=5, name="sorcerers"},
    [4532] = {x=32111, y=32003, z=8, id=6203, voc=2, promoted=6, name="druids"},
    [4533] = {x=32112, y=31988, z=8, id=1644, voc=3, promoted=7, name="paladins"},
    [4534] = {x=32085, y=31988, z=8, id=1644, voc=4, promoted=8, name="knights"},
}
local action = Action()
function action.onUse(player, item)
    local gate = doors[item.actionid]
    local pos, origin = item:getPosition(), player:getPosition()
    if not gate or player:getInstanceId() ~= 0 or item:getId() ~= gate.id or
        pos.x ~= gate.x or pos.y ~= gate.y or pos.z ~= gate.z then
        return false
    end
    if origin.x ~= pos.x or origin.z ~= pos.z or math.abs(origin.y - pos.y) ~= 1 then
        player:sendCancelMessage("Stand directly in front of the door.")
        return true
    end
    local vocation = player:getVocation()
    local id = vocation and vocation:getId()
    if id ~= gate.voc and id ~= gate.promoted then
        player:sendCancelMessage("Only " .. gate.name .. " may pass.")
        return true
    end

    local dest = Position(pos.x, pos.y + (pos.y - origin.y), pos.z)
    local tile = Tile(dest)
    if not tile or not tile:getGround() or tile:getCreatureCount() > 0 or
        tile:queryAdd(player) ~= RETURNVALUE_NOERROR or not player:teleportTo(dest, false, CONST_ME_NONE) then
        player:sendCancelMessage("The other side of the door is blocked.")
        return true
    end
    pos:sendMagicEffect(CONST_ME_TELEPORT)
    return true
end
action:aid(4531, 4532, 4533, 4534)
action:register()

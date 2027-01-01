-- Four exact wooden floor border cells in the current Angelion map.
-- Historical R2 native proof covered east lanes only; the physical donor
-- border has four equivalent lanes and the original donor had four missing UIDs.
-- Register positions only: no map selector conversion, no global tile behavior.
local STAGE, LOG, TRADE = 819110686, 1350865139, 1483689099
local Y, Z, XMIN, XMAX = 32252, 6, 32073, 32076
local rollingBack = {}

local function lane(x) return x >= XMIN and x <= XMAX end
local function plainGround(position, id)
    local tile = Tile(position)
    local ground = tile and tile:getGround()
    return tile and not tile:getHouse() and ground and ground:getId() == id
        and ground:getActionId() == 0
        and not ground:hasAttribute(ITEM_ATTRIBUTE_UNIQUEID)
end

local function reject(player, position, fromPosition, reason)
    player:sendCancelMessage(reason)
    -- StepIn is post-move. Roll back only an adjacent ordinary step from
    -- one of the four verified lanes, never a distant or unknown tile.
    local dx, dy = math.abs(fromPosition.x - position.x), math.abs(fromPosition.y - Y)
    if fromPosition.z == Z and lane(fromPosition.x) and dx <= 1 and dy <= 1
        and (dx ~= 0 or dy ~= 0) and plainGround(fromPosition, dy == 0 and 7886 or 486) then
        local origin = Tile(fromPosition)
        if not origin or origin:getCreatureCount() ~= 0 or origin:hasProperty(CONST_PROP_BLOCKSOLID) then
            return false -- no alternative relocation, no progress
        end
        -- A lateral return itself enters a registered border cell. Permit
        -- only that exact synchronous return and do not run progress logic.
        local cid = player:getId()
        rollingBack[cid] = fromPosition
        local ok, moved = pcall(function()
            return player:teleportTo(fromPosition, true, CONST_ME_NONE)
        end)
        rollingBack[cid] = nil
        if not ok or not moved then return false end
        local actual = player:getPosition()
        if actual.x ~= fromPosition.x or actual.y ~= fromPosition.y
            or actual.z ~= fromPosition.z then return false end
    end
    return false
end

local function correctTown(player)
    local town = Town(6)
    if not town or town:getId() ~= 6 or town:getName() ~= "Rookgaard" then
        return false
    end
    local temple = town:getTemplePosition()
    local home = player:getTown()
    -- Current ordinary tutorial actors already belong to town 6. The old
    -- donor's town 15 is wrong; historical V20 also started with town 6.
    -- Do not relocate a character's home if a mismatched/unknown town appears.
    return temple.x == 32097 and temple.y == 32219 and temple.z == 7
        and home and home:getId() == 6
end

local gate = MoveEvent()
function gate.onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player or player:getGroup():getAccess() or player:getVocation():getId() ~= 0 then
        return true
    end
    local pending = rollingBack[player:getId()]
    if pending then
        return position.x == pending.x and position.y == pending.y and position.z == pending.z
    end
    if position.z ~= Z or position.y ~= Y or not lane(position.x) then
        return false
    end
    if not plainGround(position, 7886) then
        return reject(player, position, fromPosition, "The tutorial border is unavailable.")
    end
    if fromPosition.z ~= Z or not lane(fromPosition.x)
        or math.abs(fromPosition.x - position.x) > 1 then
        return reject(player, position, fromPosition, "Use the bridge to enter Rookgaard.")
    end
    local stage, log, trade = player:getStorageValue(STAGE),
        player:getStorageValue(LOG), player:getStorageValue(TRADE)
    local completed = stage == 8 and log == 8 and trade == 0
    if fromPosition.y == Y then
        -- Lateral movement between the equivalent border cells does not
        -- grant progress. Legitimate completed players may change lanes.
        if completed and fromPosition.x ~= position.x and plainGround(fromPosition, 7886) then
            return true
        end
        return reject(player, position, fromPosition, "Complete Carlos's trading lesson before entering Rookgaard.")
    end
    if math.abs(fromPosition.y - Y) ~= 1 or not plainGround(fromPosition, 486) then
        return reject(player, position, fromPosition, "Use the bridge to enter Rookgaard.")
    end
    if fromPosition.y == Y - 1 then
        if completed then
            return reject(player, position, fromPosition,
                "You have completed your tutorial. Continue in Rookgaard village.")
        end
        -- Preserve the original R2 return to the tutorial from the north
        -- until the lesson has been completed; never write progress here.
        return true
    end
    if completed then
        -- Northward re-entry does not pay or send another tutorial.
        return true
    end
    if stage ~= 8 or log ~= 7 or trade ~= 0 or not correctTown(player) then
        return reject(player, position, fromPosition,
            "Complete Carlos's trading lesson before entering Rookgaard.")
    end
    player:setStorageValue(LOG, 8)
    if player:getStorageValue(LOG) ~= 8 then
        return reject(player, position, fromPosition, "The tutorial could not be saved.")
    end
    player:sendTutorial(14)
    return true
end
gate:type("stepin")
gate:position(Position(32073, Y, Z), Position(32074, Y, Z),
    Position(32075, Y, Z), Position(32076, Y, Z))
assert(gate:register(), "Carlos tutorial border registration failed")

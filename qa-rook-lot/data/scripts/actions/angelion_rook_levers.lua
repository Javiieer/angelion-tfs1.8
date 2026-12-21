-- Six wall levers and the Katana door from the original Angelion map.
local gates = {
    [4501] = { {32088,32148,9}, {32088,32149,10}, 1282 },
    [4502] = { {32090,32148,9}, {32090,32149,10}, 1282 },
    [4503] = { {32092,32148,9}, {32092,32149,10}, 1282 },
    [4504] = { {32094,32148,9}, {32094,32149,10}, 1282 },
    [4505] = { {32093,32174,8}, {32095,32173,8}, 1271 },
    [4507] = { {32148,32105,11}, {32145,32101,11}, 1791 },
    [60048] = { {32182,32145,11}, {32177,32148,11}, 5107, 5108 },
}

local function same(pos, xyz)
    return pos.x == xyz[1] and pos.y == xyz[2] and pos.z == xyz[3]
end

local function blocked(player)
    player:sendCancelMessage("Sorry, not possible.")
    return true
end

local levers = Action()

function levers.onUse(player, item)
    local gate = gates[item.uid]
    local leverId = item:getId()
    if not gate or not same(item:getPosition(), gate[1]) or player:getInstanceId() ~= 0 or
        (leverId ~= 2772 and leverId ~= 2773) then
        return false
    end

    local dest = Position(table.unpack(gate[2]))
    local tile = Tile(dest)
    if not tile or not tile:getGround() then
        return blocked(player)
    end

    -- The Katana lever starts at 2773; the six wall levers start at 2772.
    local opensAt = gate[4] and 2773 or 2772
    local opening = leverId == opensAt
    local closedItem = tile:getItemById(gate[3])
    if not opening and tile:getCreatureCount() > 0 then
        return blocked(player)
    end

    if gate[4] then
        local openItem = tile:getItemById(gate[4])
        if (closedItem and openItem) or not (opening and closedItem or not opening and openItem) then
            return blocked(player)
        end
        local door = opening and closedItem or openItem
        local newId = opening and gate[4] or gate[3]
        if not door:transform(newId) or door:getId() ~= newId then
            return blocked(player)
        end
    elseif opening then
        if not closedItem or not closedItem:remove(1) then
            return blocked(player)
        end
    else
        if closedItem or tile:hasProperty(CONST_PROP_BLOCKSOLID) or not Game.createItem(gate[3], 1, dest) then
            return blocked(player)
        end
    end

    item:transform(leverId == 2772 and 2773 or 2772)
    return true
end

for uid in pairs(gates) do
    levers:uid(uid)
end
levers:register()

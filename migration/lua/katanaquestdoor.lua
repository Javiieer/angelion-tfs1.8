local gatePosition = Position(32177, 32148, 11)
local closedGate, openGate = Angelion18.client(5108), Angelion18.client(5109)
local closeLever, openLever = Angelion18.client(1945), Angelion18.client(1946)

return function(player, lever)
    local function reject()
        player:sendCancelMessage("Sorry not possible.")
        return true
    end
    if lever:getUniqueId() ~= 60048 then return reject() end
    local tile = Tile(gatePosition)
    if not tile then return reject() end
    local leverId = lever:getId()
    local fromGate, toGate, toLever
    if leverId == openLever then
        fromGate, toGate, toLever = closedGate, openGate, closeLever
    elseif leverId == closeLever then
        if tile:getCreatureCount() ~= 0 then return reject() end
        fromGate, toGate, toLever = openGate, closedGate, openLever
    else
        return reject()
    end
    local gate = tile:getItemById(fromGate)
    if not gate or tile:getItemById(toGate) then return reject() end
    gate:transform(toGate)
    local changed = tile:getItemById(toGate)
    if not changed then return reject() end
    lever:transform(toLever)
    if lever:getId() ~= toLever then
        changed:transform(fromGate)
        return reject()
    end
    return true
end

-- Temporary approach to the stalagmite lever, from donor movement AID 43200.
local platePosition = Position(32854, 32326, 11)
local bridgePosition = Position(32851, 32309, 11)
local lavaId, bridgeId = Angelion18.client(598), Angelion18.client(5770)
local owned, pending = false, false

local function plateHeld()
    local tile = Tile(platePosition)
    if not tile then return false end
    for _, creature in ipairs(tile:getCreatures() or {}) do
        if creature:isPlayer() then return true end
    end
    return false
end

local function close()
    pending = false
    if not owned or plateHeld() then return end
    local tile = Tile(bridgePosition)
    local ground = tile and tile:getGround()
    if not ground or ground:getId() ~= bridgeId then
        owned = false
        return
    end
    if tile:getCreatureCount() > 0 then
        pending = true
        addEvent(close, 500)
        return
    end
    ground:transform(lavaId)
    local restored = tile:getGround()
    if restored and restored:getId() == lavaId then owned = false end
end

return {
    stepin = function()
        local tile = Tile(bridgePosition)
        local ground = tile and tile:getGround()
        if ground and ground:getId() == lavaId and not ground:hasAttribute(ITEM_ATTRIBUTE_UNIQUEID)
            and not ground:hasAttribute(ITEM_ATTRIBUTE_ACTIONID) then
            ground:transform(bridgeId)
            local opened = tile:getGround()
            owned = opened and opened:getId() == bridgeId or false
        end
        return true
    end,
    stepout = function()
        if not pending then close() end
        return true
    end
}

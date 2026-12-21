-- Exact pads and unblocked training targets derived from the converted map.
local anchors = {
    ["32246:32223:9"] = {9003, 410, {{32246, 32224, 9}, {32247, 32224, 9}}},
    ["32247:32209:8"] = {9002, 410, {{32246, 32208, 8}, {32247, 32208, 8}}},
    ["32247:32211:9"] = {9002, 410, {{32246, 32210, 9}, {32247, 32210, 9}}},
    ["32247:32211:10"] = {9000, 410, {{32247, 32210, 10}, {32248, 32210, 10}}},
    ["32247:32220:10"] = {9003, 410, {{32247, 32221, 10}, {32248, 32221, 10}}},
    ["32249:32209:8"] = {9000, 410, {{32249, 32208, 8}, {32250, 32208, 8}}},
    ["32249:32210:11"] = {9000, 410, {{32249, 32209, 11}, {32250, 32209, 11}}},
    ["32249:32211:9"] = {9000, 410, {{32249, 32210, 9}, {32250, 32210, 9}}},
    ["32249:32225:11"] = {9003, 410, {{32249, 32226, 11}, {32250, 32226, 11}}},
    ["32250:32211:10"] = {9000, 410, {{32250, 32210, 10}, {32251, 32210, 10}}},
    ["32250:32220:10"] = {9003, 410, {{32250, 32221, 10}, {32251, 32221, 10}}},
    ["32250:32223:9"] = {9001, 410, {{32249, 32224, 9}, {32250, 32224, 9}}},
    ["32252:32210:11"] = {9000, 410, {{32252, 32209, 11}, {32253, 32209, 11}}},
    ["32252:32223:9"] = {9003, 410, {{32252, 32224, 9}, {32253, 32224, 9}}},
    ["32252:32225:11"] = {9003, 410, {{32252, 32226, 11}, {32253, 32226, 11}}},
    ["32253:32209:8"] = {9002, 410, {{32252, 32208, 8}, {32253, 32208, 8}}},
    ["32253:32211:9"] = {9002, 410, {{32252, 32210, 9}, {32253, 32210, 9}}},
    ["32253:32211:10"] = {9000, 410, {{32253, 32210, 10}, {32254, 32210, 10}}},
    ["32253:32220:10"] = {9003, 410, {{32253, 32221, 10}, {32254, 32221, 10}}},
    ["32255:32209:8"] = {9000, 410, {{32255, 32208, 8}, {32256, 32208, 8}}},
    ["32255:32210:11"] = {9000, 410, {{32255, 32209, 11}, {32256, 32209, 11}}},
    ["32255:32211:9"] = {9000, 410, {{32255, 32210, 9}, {32256, 32210, 9}}},
    ["32255:32225:11"] = {9003, 410, {{32255, 32226, 11}, {32256, 32226, 11}}},
    ["32256:32211:10"] = {9000, 410, {{32256, 32210, 10}, {32257, 32210, 10}}},
    ["32256:32220:10"] = {9003, 410, {{32256, 32221, 10}, {32257, 32221, 10}}},
    ["32256:32223:9"] = {9001, 410, {{32255, 32224, 9}, {32256, 32224, 9}}},
    ["32258:32210:11"] = {9000, 410, {{32258, 32209, 11}, {32259, 32209, 11}}},
    ["32258:32223:9"] = {9003, 410, {{32258, 32224, 9}, {32259, 32224, 9}}},
    ["32258:32225:11"] = {9003, 410, {{32258, 32226, 11}, {32259, 32226, 11}}},
    ["32259:32209:8"] = {9002, 410, {{32258, 32208, 8}, {32259, 32208, 8}}},
    ["32259:32211:9"] = {9002, 410, {{32258, 32210, 9}, {32259, 32210, 9}}},
    ["32259:32220:10"] = {9003, 410, {{32259, 32221, 10}, {32260, 32221, 10}}},
    ["32261:32209:8"] = {9000, 410, {{32261, 32208, 8}, {32262, 32208, 8}}},
    ["32261:32210:11"] = {9000, 410, {{32261, 32209, 11}, {32262, 32209, 11}}},
    ["32261:32211:9"] = {9000, 410, {{32261, 32210, 9}, {32262, 32210, 9}}},
    ["32261:32225:11"] = {9003, 410, {{32261, 32226, 11}, {32262, 32226, 11}}},
    ["32262:32220:10"] = {9003, 410, {{32262, 32221, 10}, {32263, 32221, 10}}},
    ["32262:32223:9"] = {9001, 410, {{32261, 32224, 9}, {32262, 32224, 9}}},
    ["32264:32210:11"] = {9000, 410, {{32264, 32209, 11}, {32265, 32209, 11}}},
    ["32264:32211:10"] = {9002, 410, {{32263, 32210, 10}, {32264, 32210, 10}}},
    ["32264:32223:9"] = {9003, 410, {{32264, 32224, 9}, {32265, 32224, 9}}},
    ["32264:32225:11"] = {9003, 410, {{32264, 32226, 11}, {32265, 32226, 11}}},
    ["32265:32209:8"] = {9002, 410, {{32264, 32208, 8}, {32265, 32208, 8}}},
    ["32265:32211:9"] = {9002, 410, {{32264, 32210, 9}, {32265, 32210, 9}}},
    ["32265:32220:10"] = {9003, 410, {{32265, 32221, 10}, {32266, 32221, 10}}},
    ["32267:32210:11"] = {9000, 410, {{32267, 32209, 11}, {32268, 32209, 11}}},
    ["32267:32211:10"] = {9002, 410, {{32266, 32210, 10}, {32267, 32210, 10}}},
    ["32267:32225:11"] = {9003, 410, {{32267, 32226, 11}, {32268, 32226, 11}}},
    ["32268:32220:10"] = {9003, 410, {{32268, 32221, 10}, {32269, 32221, 10}}},
    ["32268:32223:9"] = {9001, 410, {{32267, 32224, 9}, {32268, 32224, 9}}},
    ["32270:32210:11"] = {9000, 410, {{32270, 32209, 11}, {32271, 32209, 11}}},
    ["32270:32211:10"] = {9002, 410, {{32269, 32210, 10}, {32270, 32210, 10}}},
    ["32270:32223:9"] = {9003, 410, {{32270, 32224, 9}, {32271, 32224, 9}}},
    ["32270:32225:11"] = {9003, 410, {{32270, 32226, 11}, {32271, 32226, 11}}},
    ["32271:32220:10"] = {9003, 410, {{32271, 32221, 10}, {32272, 32221, 10}}},
    ["32273:32211:10"] = {9002, 410, {{32272, 32210, 10}, {32273, 32210, 10}}},
    ["32274:32223:9"] = {9001, 410, {{32273, 32224, 9}, {32274, 32224, 9}}},
    ["32275:32211:9"] = {9000, 410, {{32275, 32210, 9}, {32276, 32210, 9}}},
    ["32283:32211:9"] = {9004, 429, {{32284, 32210, 9}, {32284, 32211, 9}}},
    ["32283:32214:9"] = {9004, 429, {{32284, 32213, 9}, {32284, 32214, 9}}},
}

-- No periodic work while rooms are empty. Keep only IDs, not creature userdata.
local active = {}
local generation = 0
local targetName = "Alvo"

local function key(pos)
    return pos.x .. ":" .. pos.y .. ":" .. pos.z
end

local function release(k, state)
    if active[k] ~= state then return end
    active[k] = nil
    for _, id in ipairs(state.ids) do
        local monster = Monster(id)
        if monster and monster:getName() == targetName and monster:getInstanceId() == 0 then
            local pos = monster:getPosition()
            monster:remove()
            pos:sendMagicEffect(CONST_ME_POFF)
        end
    end
end

local function checkOwner(k, nonce)
    local state = active[k]
    if not state or state.nonce ~= nonce then return end
    local owner = Player(state.id)
    if not owner or owner:getInstanceId() ~= 0 or key(owner:getPosition()) ~= k then
        release(k, state)
    else
        addEvent(checkOwner, 5000, k, nonce)
    end
end

local enter = MoveEvent()
function enter.onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    local k = key(position)
    local row = anchors[k]
    if not row or not player or player:getInstanceId() ~= 0 or key(player:getPosition()) ~= k or
        item.actionid ~= row[1] or item:getId() ~= row[2] then
        return true
    end
    if active[k] then return true end

    -- Validate every square first; never push or remove a creature occupying it.
    local targets = {}
    for _, xyz in ipairs(row[3]) do
        local pos = Position(xyz[1], xyz[2], xyz[3])
        local tile = Tile(pos)
        if not tile or not tile:getGround() or tile:getCreatureCount() ~= 0 or
            tile:hasFlag(TILESTATE_BLOCKSOLID) or tile:hasFlag(TILESTATE_PROTECTIONZONE) or
            not position:isSightClear(pos, true) then
            player:sendCancelMessage("The training targets are blocked. Leave the pad and try again.")
            return true
        end
        targets[#targets + 1] = pos
    end

    generation = generation + 1
    local state = {id = player:getId(), ids = {}, nonce = generation}
    active[k] = state
    for _, pos in ipairs(targets) do
        local monster = Game.createMonster(targetName, pos, false, false, CONST_ME_NONE, 0)
        if monster then state.ids[#state.ids + 1] = monster:getId() end
        -- TFS can try neighboring tiles when placement fails. Don't accept a fallback.
        if not monster or key(monster:getPosition()) ~= key(pos) then
            release(k, state)
            player:sendCancelMessage("The training targets could not be placed. Try again.")
            return true
        end
        monster:setTarget(player)
    end
    addEvent(checkOwner, 5000, k, state.nonce)
    return true
end

local exit = MoveEvent()
function exit.onStepOut(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    local k = key(position)
    local state = active[k]
    if player and player:getInstanceId() == 0 and state and player:getId() == state.id then
        release(k, state)
    end
    return true
end

enter:type("stepin")
exit:type("stepout")
for _, id in ipairs({9000, 9001, 9002, 9003, 9004}) do
    enter:aid(id)
    exit:aid(id)
end
enter:register()
exit:register()

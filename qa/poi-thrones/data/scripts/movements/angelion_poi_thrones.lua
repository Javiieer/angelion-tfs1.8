-- Original map UIDs are unchanged. Store new progress under a dedicated
-- namespace: the old numeric keys overlap TFS Forge and legacy Paradox.
local thrones = {
    [10001] = {"verminor", "Verminor", 20, {32840, 32324, 15}, {32840, 32327, 15}},
    [10002] = {"infernatil", "Infernatil", 15, {32909, 32207, 15}, {32909, 32211, 15}},
    [10003] = {"tafariel", "Tafariel", 2, {32757, 32243, 15}, {32761, 32243, 15}},
    [10004] = {"apocalypse", "Apocalypse", 4, {32875, 32264, 15}, {32875, 32267, 15}},
    [10005] = {"pumin", "Pumin", 7, {32785, 32275, 15}, {32785, 32279, 15}},
    [10007] = {"ashfalor", "Ashfalor", 17, {32839, 32305, 15}, {32839, 32310, 15}},
    [10008] = {"bazir", "Bazir", 11, {32717, 32381, 13}, {32745, 32385, 15}},
}
local gates = {
    [14334] = {10001, 32230},
    [14333] = {10002, 32229},
    [14332] = {10003, 32228},
    [14339] = {10004, 32227},
    [14330] = {10005, 32226},
    [14329] = {10007, 32225},
    [14328] = {10008, 32224},
}
local function location(p)
    return Position(p[1], p[2], p[3])
end

local event = MoveEvent()
function event.onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player or not item or player:getPosition() ~= position then
        return true
    end

    local uid = item.uid
    local throne, gate = thrones[uid], gates[uid]
    if (throne and position ~= location(throne[4])) or
        (gate and position ~= Position(32824, gate[2], 12)) or
        (not throne and not gate) then
        return true
    end
    local progress = player:kv():scoped("angelion-poi"):scoped("thrones")
    if gate then
        if progress:get(thrones[gate[1]][1]) == true then
            return true
        end
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sorry, but you did not absorb enough energy!")
        if not player:teleportTo(Position(32824, 32231, 12), false, CONST_ME_NONE) then
            return false
        end
        player:getPosition():sendMagicEffect(51)
        return true
    end

    local first = progress:get(throne[1]) ~= true
    if first then
        if not progress:set(throne[1], true) then
            return false
        end
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
            "You have touched " .. throne[2] .. "'s throne and absorbed some of his spirit.")
        player:getPosition():sendMagicEffect(throne[3])
        if uid ~= 10008 then -- Bazir exits on both the first and repeat steps.
            return true
        end
    else
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have already absorbed some of " .. throne[2] .. "'s spirit.")
    end

    if not player:teleportTo(location(throne[5]), false, CONST_ME_NONE) then
        return false
    end
    if uid ~= 10008 then
        player:getPosition():sendMagicEffect(17)
    end
    return true
end

event:type("stepin")
for uid in pairs(thrones) do
    event:uid(uid)
end
for uid in pairs(gates) do
    event:uid(uid)
end
event:register()

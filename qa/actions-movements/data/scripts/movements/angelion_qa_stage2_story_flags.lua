-- QA-only native RevScript port for two map-bound story markers.
-- Derived from Giorox/AngelionOT-Repo (GPL v3); see repository attribution.
local function stepFlag(aid, cid, points, storage, text, onMatch)
    local evt = MoveEvent()
    assert(evt:type("stepin"))
    function evt.onStepIn(creature, item, position, fromPosition)
        local player = creature:getPlayer()
        if not player or not item or item:getActionId() ~= aid or item:getId() ~= cid then
            return true
        end
        local matches = false
        for _, p in ipairs(points) do
            if position.x == p[1] and position.y == p[2] and position.z == p[3] then
                matches = true
                break
            end
        end
        if not matches then
            return true
        end
        local previous = player:getStorageValue(storage)
        if previous == -1 then
            player:say(text, TALKTYPE_MONSTER_SAY)
            player:setStorageValue(storage, 1)
        end
        if onMatch then
            onMatch(player, previous)
        end
        return true
    end
    evt:aid(aid)
    assert(evt:register(), "Angelion stage: invalid AID " .. aid)
end

-- The donor's final hand-in expects faction stage 3, but its marker only
-- records legacy 10510. Reconcile the missing transition at that physical
-- marker, never on login or a generic storage read. Keep clearance/claim data.
local function completeYalaharArmy(player, previous)
    if previous ~= -1 and previous ~= 1 then
        return
    end
    local faction = player:getStorageValue(102500)
    if player:getStorageValue(102501) ~= faction or player:getStorageValue(58260) ~= 1 then
        return
    end
    local own, opposite, clearance
    if faction == 3 then
        own, opposite, clearance = 102503, 102502, 102505
    elseif faction == 4 then
        own, opposite, clearance = 102502, 102503, 102504
    else
        return
    end
    if player:getStorageValue(own) == 2 and player:getStorageValue(opposite) <= 0
        and player:getStorageValue(clearance) == 1 then
        player:setStorageValue(own, 3)
    end
end

-- azerusarmy.lua 878333be6e0243a01aa9fca9ef31fab87bb7c1b6b49a33ac756665756f68d7a5
stepFlag(58262, 7739, {{32780, 31161, 14}}, 10510, "It seems by defating Azerus you have stopped this army from entering your world! Better leave this gastly place forever.", completeYalaharArmy)
-- stair.lua 47e3b7f7c0d5a8043cd15caf631a61c0aed91bdbff3e7bbd975b4eede69758f0
stepFlag(62325, 353, {{33082, 31532, 7}, {33082, 31533, 7}}, 7343, "You have found the passage through the mountains and can report about your success.")

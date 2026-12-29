-- Original donor data/lib/000-constant.lua independent Lugri/Budrik families.
-- Their counters are accepted by their own NPCs at zero, and capped at the
-- exact dialogue thresholds. Active Grizzly task 27/28 owns the same legacy
-- journal key; preserve its established writer to avoid double counting.
local independent = {
    ['necromancer'] = {14003, 4000}, ['priestess'] = {14003, 4000},
    ['minotaur'] = {14004, 5000}, ['minotaur archer'] = {14004, 5000},
    ['minotaur guard'] = {14004, 5000}, ['minotaur mage'] = {14004, 5000},
}
local kills = CreatureEvent('AngelionHunt')
function kills.onKill(player, target)
    if not player:isPlayer() or not target:isMonster() or target:getMaster() then return true end
    local pirates = player:getStorageValue(14005)
    if pirates >= 0 and pirates < 3000 and Angelion18.tasks[25].monsters[target:getName():lower()] then
        player:setStorageValue(14005, pirates + 1)
    end
    local task = Angelion18.tasks[player:getStorageValue(64521)]
    local family = independent[target:getName():lower()]
    if family then
        local storage, limit = family[1], family[2]
        local grizzlyOwnsJournal = task and task.journal == storage and
            player:getStorageValue(task.started) == 1
        if not grizzlyOwnsJournal then
            local count = player:getStorageValue(storage)
            if count >= 0 and count < limit then
                player:setStorageValue(storage, count + 1)
            end
        end
    end
    if not task or player:getStorageValue(task.started) ~= 1 then return true end
    local key = task.monsters[target:getName():lower()]
    if not key then return true end
    local total = math.max(0, player:getStorageValue(task.total))
    if total >= task.limit then return true end
    local count = math.max(0, player:getStorageValue(key)) + 1
    player:setStorageValue(key, count)
    player:setStorageValue(task.total, total + 1)
    if task.journal then player:setStorageValue(task.journal, total + 1) end
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, count .. ' ' .. target:getName() ..
        ' defeated. Total [' .. (total+1) .. '/' .. task.limit .. '] ' .. task.name .. '.')
    return true
end
kills:register()
local login = CreatureEvent('AngelionHuntLogin')
function login.onLogin(player)
    player:registerEvent('AngelionHunt')
    return true
end
login:register()

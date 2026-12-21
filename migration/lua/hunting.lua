local kills = CreatureEvent('AngelionHunt')
function kills.onKill(player, target)
    if not player:isPlayer() or not target:isMonster() or target:getMaster() then return true end
    local pirates = player:getStorageValue(14005)
    if pirates >= 0 and pirates < 3000 and Angelion18.tasks[25].monsters[target:getName():lower()] then
        player:setStorageValue(14005, pirates + 1)
    end
    local task = Angelion18.tasks[player:getStorageValue(64521)]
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

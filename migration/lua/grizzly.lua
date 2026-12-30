local handler = NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(handler)
function onCreatureAppear(creature) handler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) handler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) handler:onCreatureSay(creature, kind, message) end
function onThink() handler:onThink() end

local function rank(player, points)
    local value = 0
    for _, limit in ipairs({5, 10, 20, 30, 50}) do
        if points >= limit then value = value + 1 end
    end
    player:setStorageValue(32150, points)
    player:setStorageValue(14501, points)
    player:setStorageValue(14502, value)
end

-- Match native descending stock coin denominations for these task rewards.
-- Each exact addition is inventory-only. A later denomination failure undoes
-- the earlier additions before any task storage, XP, rank, or permit changes.
local function giveTaskMoney(player, money)
    local coins = {{3043, 10000}, {3035, 100}, {3031, 1}}
    if money < 0 or money >= 1000000 or money % 1 ~= 0 then return false end
    local before, counts, total = {}, {}, 0
    for _, coin in ipairs(coins) do
        local id, worth = coin[1], coin[2]
        before[id] = player:getItemCount(id)
        local n = math.floor(money / worth)
        counts[id] = n
        total = total + n
        money = money % worth
    end
    -- Verified stock coins each weigh 10 hundredths of an ounce.
    if player:isPersistenceQuarantined() or player:getFreeCapacity() < total * 10 then
        return false
    end
    local function rollback()
        for _, coin in ipairs(coins) do
            local id = coin[1]
            local excess = player:getItemCount(id) - before[id]
            if excess > 0 then
                player:removeItem(id, excess)
            end
        end
        for _, coin in ipairs(coins) do
            local id = coin[1]
            if player:getItemCount(id) ~= before[id] then
                -- Stock money is fungible; fail closed if an exact count
                -- cannot be restored. Do not advance the task or allow retry.
                player:quarantinePersistence('grizzly-reward-rollback')
                return false
            end
        end
        return false
    end
    for _, coin in ipairs(coins) do
        local id, n = coin[1], counts[coin[1]]
        if n > 0 and (not player:addItemExact(id, n) or player:getItemCount(id) ~= before[id] + n) then
            -- The engine quarantines its own failed exact-add rollback.
            -- Do not proceed with further adds after such a failure.
            if player:isPersistenceQuarantined() then return false end
            return rollback()
        end
    end
    return true
end

local function talk(cid, _, message)
    if not handler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player then return false end
    local function say(text) handler:say(text, cid) end
    local index = math.max(1, player:getStorageValue(64521))
    local task = Angelion18.tasks[index]
    if not msgcontains(message, 'task') and not msgcontains(message, 'report') then return false end
    if not task then
        say('You have finished all my tasks.')
        return true
    end
    local count = math.max(0, player:getStorageValue(task.total))
    local active = player:getStorageValue(task.started) == 1
    local points = math.max(0, player:getStorageValue(32150))
    if msgcontains(message, 'task') then
        player:setStorageValue(64521, index)
        player:setStorageValue(14503, 1)
        rank(player, points)
        if not active then
            player:setStorageValue(task.started, 1)
            player:setStorageValue(task.total, count)
        end
        if task.journal then player:setStorageValue(task.journal, count) end
        say('Task ' .. index .. ': ' .. task.name .. ' [' .. count .. '/' .. task.limit .. '].')
    elseif not active then
        say('Ask me for a {task} first.')
    elseif count < task.limit then
        say(count .. '/' .. task.limit .. ' ' .. task.name .. ' defeated so far.')
    else
        if task.money and not giveTaskMoney(player, task.money) then
            say('Please make room for your reward.')
            return true
        end
        player:setStorageValue(task.started, 2)
        player:setStorageValue(64521, index + 1)
        if task.experience then player:addExperience(task.experience, true) end
        if task.points then rank(player, points + task.points) end
        if task.flag then player:setStorageValue(task.flag, 1) end
        if task.boss then player:setStorageValue(task.boss + 100, 1) end
        say('Task ' .. index .. ' completed! Good job.' ..
            (task.boss and ' You can now enter the boss room.' or ''))
    end
    return true
end
handler:setCallback(CALLBACK_MESSAGE_DEFAULT, talk)
handler:addModule(FocusModule:new())

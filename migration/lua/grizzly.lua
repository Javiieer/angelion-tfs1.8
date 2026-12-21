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
        if task.money and not player:addMoney(task.money) then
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

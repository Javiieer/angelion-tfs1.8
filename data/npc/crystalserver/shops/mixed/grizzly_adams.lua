local internalNpcName = "Grizzly Adams"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 144,
	lookHead = 116,
	lookBody = 78,
	lookLegs = 94,
	lookFeet = 78,
	lookAddons = 3,
}

npcConfig.flags = {
	floorchange = false,
}

npcConfig.shop = {
	-- HuntsMan rank
	-- Sell offers
	{ clientId = 10297, sell = 50, itemName = "antlers", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 9633, sell = 100, itemName = "bloody pincers", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10272, sell = 35, itemName = "crab pincers", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 9657, sell = 55, itemName = "cyclops toe", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12316, sell = 550, itemName = "cavebear skull", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 17818, sell = 150, itemName = "cheesy figurine", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11514, sell = 110, itemName = "colourful feather", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 7398, sell = 500, itemName = "cyclops trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10398, sell = 15000, itemName = "draken trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12309, sell = 800, itemName = "draptor scales", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 18994, sell = 115, itemName = "elven hoof", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 9648, sell = 30, itemName = "frosty ear of a troll", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12317, sell = 950, itemName = "giant crab pincer", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11539, sell = 20, itemName = "goblin ear", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12314, sell = 400, itemName = "hollow stampor hoof", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10282, sell = 600, itemName = "hydra head", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10455, sell = 80, itemName = "lancer beetle shell", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10419, sell = 8000, itemName = "lizard trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11489, sell = 280, itemName = "mantassin tail", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 17461, sell = 65, itemName = "marsh stalker beak", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 17462, sell = 50, itemName = "marsh stalker feather", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12315, sell = 250, itemName = "maxilla", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 7401, sell = 500, itemName = "minotaur trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 9662, sell = 420, itemName = "mutated bat ear", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12039, sell = 750, itemName = "panther head", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12040, sell = 300, itemName = "panther paw", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11491, sell = 500, itemName = "quara bone", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11491, sell = 350, itemName = "quara eye", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11490, sell = 410, itemName = "quara pincers", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 11487, sell = 140, itemName = "quara tentacle", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12172, sell = 50, itemName = "rabbit's foot", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 18993, sell = 70, itemName = "rorc feather", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10311, sell = 400, itemName = "sabretooth", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10456, sell = 20, itemName = "sandcrawler shell", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 9631, sell = 280, itemName = "scarab pincers", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12312, sell = 280, itemName = "stampor horn", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 12313, sell = 150, itemName = "stampor talons", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10454, sell = 60, itemName = "terramite legs", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10452, sell = 170, itemName = "terramite shell", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	{ clientId = 10273, sell = 95, itemName = "terrorbird beak", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 10 },
	-- Buy offers
	{ clientId = 5907, buy = 35000, itemName = "slingshot", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 20 },

	-- BigGameHunter rank
	{ clientId = 10244, sell = 6000, itemName = "bonebeast trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 40 },
	{ clientId = 7397, sell = 3000, itemName = "deer trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 40 },
	{ clientId = 7400, sell = 3000, itemName = "lion trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 40 },
	{ clientId = 7395, sell = 1000, itemName = "orc trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 40 },
	{ clientId = 7394, sell = 3000, itemName = "wolf trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 40 },

	-- TrophyHunter rank
	-- Sell offers
	{ clientId = 7396, sell = 20000, itemName = "behemoth trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 7393, sell = 40000, itemName = "demon trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 7399, sell = 10000, itemName = "dragon lord trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 10421, sell = 3000, itemName = "disgusting trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 22101, sell = 9000, itemName = "werebadger trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 22102, sell = 10000, itemName = "wereboar trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 22103, sell = 11000, itemName = "werebear trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 27706, sell = 9000, itemName = "werefox trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	{ clientId = 34219, sell = 12000, itemName = "werehyaena trophy", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
	-- Buy offers
	{ clientId = 9601, buy = 1000, itemName = "demon backpack", storageKey = Storage.Quest.U8_5.KillingInTheNameOf.Points, storageValue = 70 },
}
-- On buy npc shop message
npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
-- On sell npc shop message
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_INFO_DESCR, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end
-- On check npc shop message (look item)
npcType.onCheckItem = function(npc, player, clientId, subType) end

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

-- Restore Giorox's original sequential hunting tasks using the same keys as the
-- optional Angelion migration profile. The later Crystal task API is not present
-- in this engine; this NPC does not alter the original map or task reward values.
local tasks = dofile('data/lib/angelion_classic_tasks.lua')
local storage = Storage.Quest.U8_5.KillingInTheNameOf
local function member(player)
    return player:getStorageValue(storage.QuestLogEntry) == 0 or player:getStorageValue(14503) == 1
end
local function rank(points)
    local level = 0
    for _, limit in ipairs({5, 10, 20, 30, 50}) do
        if points >= limit then level = level + 1 end
    end
    return level
end
local names = {'Member', 'Huntsman', 'Ranger', 'Big Game Hunter', 'Trophy Hunter', 'Elite Hunter'}
local function syncPoints(player, points)
    player:setStorageValue(32150, points)
    player:setStorageValue(14501, points)
    player:setStorageValue(14502, rank(points))
    -- Keep separately-earned Crystal shop credit if it predates this adaptation.
    if player:getStorageValue(storage.Points) < points then player:setStorageValue(storage.Points, points) end
end
local function greetCallback(npc, creature)
    local player = Player(creature)
    if not player then return false end
    if member(player) then
        npcHandler:setMessage(MESSAGE_GREET, "Welcome to the Paw and Fur - Hunting Elite, |PLAYERNAME|. Ask for a {task}.")
    else
        npcHandler:setMessage(MESSAGE_GREET, "Hi there, do you want to {join} the Paw and Fur - Hunting Elite?")
    end
    return true
end
local function creatureSayCallback(npc, creature, kind, message)
    local player = Player(creature)
    if not player or not npcHandler:checkInteraction(npc, creature) then return false end
    local msg = message:lower():match('^%s*(.-)%s*$')
    local function say(text) npcHandler:say(text, npc, creature) end
    if msg == 'join' or (msg == 'yes' and not member(player)) then
        if member(player) then say('You are already a member.'); return true end
        player:setStorageValue(storage.QuestLogEntry, 0)
        if player:getStorageValue(storage.BossPoints) < 0 then player:setStorageValue(storage.BossPoints, 0) end
        player:setStorageValue(14503, 1)
        syncPoints(player, math.max(0, player:getStorageValue(32150)))
        say('Welcome to the Paw and Fur - Hunting Elite! Ask me for a {task}.')
        return true
    end
    if msg == 'task' or msg == 'tasks' or msg == 'report' or msg == 'reports' or msg == 'status' or msg == 'points' or msg == 'rank' or msg == 'promotion' or msg == 'promotions' then
        if not member(player) then say('Please {join} the Paw and Fur first.'); return true end
        local index = math.max(1, player:getStorageValue(64521))
        local task = tasks[index]
        local points = math.max(0, player:getStorageValue(32150))
        if msg == 'points' or msg == 'rank' or msg == 'promotion' or msg == 'promotions' then
            say('You have ' .. points .. ' Paw and Fur points. Your rank is ' .. names[rank(points)+1] .. '.')
            return true
        end
        if not task then say('You have finished all my tasks.'); return true end
        local started = player:getStorageValue(task.started)
        local count = math.max(0, player:getStorageValue(task.total))
        local function progress() say('Task ' .. index .. ': ' .. task.name .. ' [' .. count .. '/' .. task.limit .. '].') end
        if msg == 'task' or msg == 'tasks' then
            if started == 2 then say('This task has already been completed.'); return true end
            if started ~= 1 then
                player:setStorageValue(64521, index)
                player:setStorageValue(14503, 1)
                player:setStorageValue(task.started, 1)
                player:setStorageValue(task.total, count)
                if task.journal then player:setStorageValue(task.journal, count) end
                syncPoints(player, points)
            end
            progress()
        elseif started ~= 1 then
            say('Ask me for a {task} first.')
        elseif msg == 'status' or count < task.limit then
            progress()
        else
            if task.money and not player:addMoney(task.money) then say('Please make room for your reward.'); return true end
            player:setStorageValue(task.started, 2)
            player:setStorageValue(64521, index + 1)
            if task.experience then player:addExperience(task.experience, true) end
            if task.points then syncPoints(player, points + task.points) end
            if task.flag then player:setStorageValue(task.flag, 1) end
            if task.boss then player:setStorageValue(task.boss + 100, 1) end
            say('Task ' .. index .. ' completed! Good job.' .. (task.boss and ' You can now enter the boss room.' or ''))
        end
        return true
    end
    for _, named in ipairs(tasks) do
        if msg == named.name:lower() then
            if not member(player) then say('Please {join} the Paw and Fur first.'); return true end
            local current = tasks[math.max(1, player:getStorageValue(64521))]
            if current then say('Your current task is ' .. current.name .. '. Ask me for {task} or {status}.')
            else say('You have finished all my tasks.') end
            return true
        end
    end
    if msg == 'cancel' or msg == 'special' or msg == 'special task' or msg == 'boss' then
        say('Ask me about your current {task} or its {status}.')
        return true
    end
    return false
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

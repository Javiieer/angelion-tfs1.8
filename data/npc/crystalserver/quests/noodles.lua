local internalNpcName = "Noodles"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 32,
}

npcConfig.flags = {
	floorchange = false,
}

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Grrrrrrr." },
	{ text = "<wiggles>" },
	{ text = "<sniff>" },
	{ text = "Woof! Woof!" },
	{ text = "Wooof!" },
}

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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local mission = Storage.Quest.U7_24.ThePostmanMissions.Mission06
	local stage = player:getStorageValue(mission)
	local topic = npcHandler:getTopic(playerId)
	local msg = string.lower(message):match("^%s*(.-)%s*$")
	local question = msg:gsub("%?%s*$", "")
	local askLike = question == "like" or question == "do you like that" or question == "do you like it"
	local samples = { [1] = {3104, 7, "Woof!"}, [2] = {3105, 8, "Woof!"}, [3] = {3120, 9, "Meeep! Grrrrr! <spits>"} }
	npcHandler:setTopic(playerId, 0)
	if askLike then
		local sample = samples[topic]
		if sample and stage == sample[2] and player:getItemCount(sample[1]) > 0 then
			npcHandler:say(sample[3], npc, creature)
			player:setStorageValue(mission, stage + 1)
		end
	else
		local nextTopic = MsgContains(message, "banana skin") and 1 or MsgContains(message, "dirty fur") and 2 or MsgContains(message, "mouldy cheese") and 3
		local sample = nextTopic and samples[nextTopic]
		if sample and stage == sample[2] and player:getItemCount(sample[1]) > 0 then
			npcHandler:say("<sniff><sniff>", npc, creature)
			npcHandler:setTopic(playerId, nextTopic)
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "<sniff> Woof! <sniff>")
npcHandler:setMessage(MESSAGE_FAREWELL, "Woof! <wiggle>")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Woof! <wiggle>")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

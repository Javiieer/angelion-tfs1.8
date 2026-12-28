local internalNpcName = "Nurik"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 132,
	lookHead = 79,
	lookBody = 85,
	lookLegs = 86,
	lookFeet = 90,
	lookAddons = 2,
}

npcConfig.flags = {
	floorchange = false,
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

local function canTrade(player)
	local quest = Storage.Quest.U8_2.TheThievesGuildQuest
	return player:getStorageValue(quest.Questline) == 4 and player:getStorageValue(quest.Mission04) == 6 and player:getOutfit().lookType == 66
end

local function greetCallback(npc, creature)
	local player = Player(creature)
	local playerId = player:getId()

	if not canTrade(player) then
		npcHandler:say("Excuse me, but I'm waiting for someone important!", npc, creature)
		return false
	end

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local pending = npcHandler:getTopic(playerId)
	local confirmed = string.lower(message):match("^%s*yes%s*$") ~= nil
	if not canTrade(player) then
		npcHandler:setTopic(playerId, 0)
		return true
	end
	if pending and pending >= 1 and pending <= 4 and not confirmed then
		npcHandler:setTopic(playerId, 0)
	end
	if MsgContains(message, "dwarven bridge") then
		npcHandler:say("Wait a minute! Do I get that right? You're the owner of the dwarven bridge and you are willing to sell it to me??", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif confirmed then
		if npcHandler:getTopic(playerId) == 1 then
			npcHandler:say({
				"That's just incredible! I've dreamed about acquiring the dwarven bridge since I was a child! Now my dream will finally become true. ...",
				"And you are sure you want to sell it? I mean really, really sure?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("How splendid! Do you have the necessary documents with you?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif npcHandler:getTopic(playerId) == 3 then
			npcHandler:say("Oh my, oh my. I'm so excited! So let's seal this deal as fast as possible so I can visit my very own dwarven bridge. Are you ready for the transaction?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		elseif npcHandler:getTopic(playerId) == 4 then
			npcHandler:setTopic(playerId, 0)
			if player:getItemCount(7866) < 1 then
				return true
			end
			local painting = player:addItem(7871, 1, false)
			if not painting then
				npcHandler:say("You don't have enough room to carry the painting.", npc, creature)
				return true
			end
			if player:removeItem(7866, 1) then
				player:setStorageValue(Storage.Quest.U8_2.TheThievesGuildQuest.Mission04, 7)
				npcHandler:say({
					"Excellent! Here is the painting you requested. It's quite precious to my father, but imagine his joy when I tell him about my clever deal! ...",
					"Now leave me alone please. I have to prepare for my departure. Now my family will not call me a squandering fool anymore!",
				}, npc, creature)
			else
				painting:remove()
			end
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "It's .. It's YOU! At last!! So what's this special proposal you would like to make, my friend?")

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

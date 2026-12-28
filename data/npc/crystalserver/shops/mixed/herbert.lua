local internalNpcName = "Herbert"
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
	lookHead = 97,
	lookBody = 93,
	lookLegs = 36,
	lookFeet = 93,
	lookAddons = 0,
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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local quest = Storage.Quest.U8_2.TheThievesGuildQuest
	local active = player:getStorageValue(quest.Questline) == 6 and player:getStorageValue(quest.Mission06) == 1
	local pending = npcHandler:getTopic(playerId)
	local confirmed = string.lower(message):match("^%s*yes%s*$") ~= nil
	if pending and ((pending == 1 and not MsgContains(message, "gold")) or (pending == 2 and not confirmed)) then
		npcHandler:setTopic(playerId, 0)
	end
	if MsgContains(message, "letter") then
		if active and player:getItemCount(7940) == 0 then
			npcHandler:say("Well it's a simple letter from Venore for Chantalle. But I can't give it to you. The trust in a postman is of more value than {gold}, you know?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	elseif MsgContains(message, "gold") then
		if active and pending == 1 and player:getItemCount(7940) == 0 then
			npcHandler:say("Uh, about how much gold are we talking here? About 1000?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		end
	elseif confirmed and pending == 2 then
		npcHandler:setTopic(playerId, 0)
		if not active or player:getItemCount(7940) > 0 then return true end
		if player:getMoney() + player:getBankBalance() < 1000 then
			npcHandler:say("You don't have enough money.", npc, creature)
			return true
		end
		local letter = player:addItem(7940, 1, false)
		if not letter then
			npcHandler:say("You don't have enough room to carry the letter.", npc, creature)
			return true
		end
		if not player:removeMoneyBank(1000) then
			letter:remove()
			return true
		end
		npcHandler:say("Well, in that case you may deliver that letter to Chantalle. Here it is and now let me count my glittering gold.", npc, creature)
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "label", clientId = 3507, buy = 1 },
	{ itemName = "letter", clientId = 3505, buy = 8 },
	{ itemName = "parcel", clientId = 3503, buy = 15 },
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

npcType:register(npcConfig)

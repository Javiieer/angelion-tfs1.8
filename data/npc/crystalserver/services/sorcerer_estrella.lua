local internalNpcName = "Sorcerer Estrella"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 20000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 149,
	lookHead = 59,
	lookBody = 132,
	lookLegs = 94,
	lookFeet = 114,
	lookAddons = 3,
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

-- Classic Angelion Island of Destiny vocation choice. No starter gear.
local function canChoose(player)
    local island = Town("Island of Destiny")
    return island and player:getTown():getId() == island:getId()
        and player:getLevel() >= 8 and player:getVocation():getId() == 0
end

local function onTalk(npc, creature, type, message)
    local player = Player(creature)
    local id = player:getId()
    if not npcHandler:checkInteraction(npc, creature) then return false end
    local text = message:lower():match("^%s*(.-)%s*$")
    if not canChoose(player) then
        npcHandler:setTopic(id, 0)
        npcHandler:say("You must be an unvocated adventurer of the Island of Destiny, level 8 or higher.", npc, creature)
        return true
    end
    if text == "ok" or text == "vocation" or text == "sorcerer" then
        npcHandler:setTopic(id, 1)
        npcHandler:say("Do you want to become a sorcerer? This choice is final. {Yes} or {no}?", npc, creature)
    elseif text == "yes" and npcHandler:getTopic(id) == 1 then
        local vocation = Vocation(1)
        if vocation and player:setVocation(vocation) then
            npcHandler:setTopic(id, 0)
            npcHandler:say("Congratulations, you are now a sorcerer! Visit Captain Kurt when you are ready to depart.", npc, creature)
        end
    elseif text == "no" then
        npcHandler:setTopic(id, 0)
        npcHandler:say("Take your time.", npc, creature)
    end
    return true
end
npcHandler:setMessage(MESSAGE_GREET, "Hello |PLAYERNAME|. Are you interested in the sorcerer vocation? Say {ok}.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onTalk)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

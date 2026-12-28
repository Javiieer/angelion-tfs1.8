local internalNpcName = "The Oracle"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookTypeEx = 2031,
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

-- Angelion 8.60 donor progression: the Oracle sends rookies to the Island
-- of Destiny, where the four vocation masters handle the profession choice.
local function eligible(player)
    local rook = Town("Rookgaard")
    return rook and player:getTown():getId() == rook:getId()
        and player:getLevel() >= 8 and player:getLevel() <= 9
        and player:getVocation():getId() == 0
end

local function greetCallback(npc, creature)
    local player = Player(creature)
    if player:getLevel() < 8 then
        npcHandler:say("CHILD! COME BACK WHEN YOU HAVE GROWN UP!", npc, creature)
    elseif player:getLevel() > 9 then
        npcHandler:say("YOU CAN ONLY LEAVE WITH LEVEL 9 OR LOWER.", npc, creature)
    elseif not eligible(player) then
        npcHandler:say("YOU CANNOT LEAVE ROOKGAARD AGAIN!", npc, creature)
    else
        return true
    end
    return false
end

local function creatureSayCallback(npc, creature, type, message)
    local player = Player(creature)
    local id = player:getId()
    if not npcHandler:checkInteraction(npc, creature) then return false end
    if not eligible(player) then
        npcHandler:setTopic(id, 0)
        return false
    end
    local text = message:lower():match("^%s*(.-)%s*$")
    local topic = npcHandler:getTopic(id)
    if topic == 0 and text == "yes" then
        npcHandler:say("I WILL BRING YOU TO THE ISLAND OF DESTINY AND YOU WILL BE UNABLE TO RETURN HERE! ARE YOU SURE?", npc, creature)
        npcHandler:setTopic(id, 1)
    elseif topic == 1 and text == "yes" then
        local island = Town("Island of Destiny")
        local destination = island and island:getTemplePosition()
        local tile = destination and Tile(destination)
        if not tile or not tile:getGround() or tile:hasProperty(CONST_PROP_BLOCKSOLID) then
            npcHandler:say("THE PATH IS NOT READY. TRY AGAIN LATER.", npc, creature)
            return true
        end
        if not player:teleportTo(destination) then
            npcHandler:say("THE PATH IS BLOCKED. TRY AGAIN LATER.", npc, creature)
            return true
        end
        player:setTown(island)
        npcHandler:setTopic(id, 0)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Welcome to the Island of Destiny. Walk north to meet the four vocation masters.")
    elseif text == "no" then
        npcHandler:setTopic(id, 0)
        npcHandler:say("COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!", npc, creature)
    end
    return true
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setMessage(MESSAGE_GREET, "|PLAYERNAME|, ARE YOU PREPARED TO FACE YOUR DESTINY?")
npcHandler:setMessage(MESSAGE_FAREWELL, "COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

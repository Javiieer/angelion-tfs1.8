local internalNpcName = "Captain Kurt"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 140,
	lookHead = 60,
	lookBody = 24,
	lookLegs = 38,
	lookFeet = 0,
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

-- Classic first passage: one-way departure, actual city ship rather than
-- a temple. Positions are existing 8.60 travel anchors in this datapack.
local destinations = {
    ["thais"] = {"Thais", Position(32310, 32210, 6)},
    ["carlin"] = {"Carlin", Position(32387, 31820, 6)},
    ["venore"] = {"Venore", Position(32954, 32022, 6)},
    ["ab'dendriel"] = {"Ab'Dendriel", Position(32734, 31668, 6)},
    ["edron"] = {"Edron", Position(33175, 31764, 6), true},
    ["port hope"] = {"Port Hope", Position(32527, 32784, 6), true},
    ["liberty bay"] = {"Liberty Bay", Position(32285, 32892, 6), true},
    ["ankrahmun"] = {"Ankrahmun", Position(33092, 32883, 6), true},
    ["darashia"] = {"Darashia", Position(33289, 32481, 6), true},
}
local selected = {}
local function canSail(player)
    local island = Town("Island of Destiny")
    local vocation = player:getVocation():getId()
    return island and player:getTown():getId() == island:getId()
        and player:getLevel() >= 8 and vocation >= 1 and vocation <= 4
end
local function clear(npc, creature)
    selected[creature:getId()] = nil
end
local function onTalk(npc, creature, type, message)
    local player = Player(creature)
    local id = player:getId()
    if not npcHandler:checkInteraction(npc, creature) then return false end
    local text = message:lower():match("^%s*(.-)%s*$")
    if not canSail(player) then
        npcHandler:setTopic(id, 0)
        selected[id] = nil
        npcHandler:say("You must choose a vocation with one of our four masters before you can sail.", npc, creature)
        return true
    end
    if text == "passage" or text == "sail" or text == "yes" and npcHandler:getTopic(id) == 0 then
        selected[id] = nil
        npcHandler:setTopic(id, 1)
        npcHandler:say("Where do you want to live? {Thais}, {Carlin}, {Venore}, {Ab'Dendriel}" .. (player:isPremium() and ", {Edron}, {Port Hope}, {Liberty Bay}, {Ankrahmun} or {Darashia}?" or "?"), npc, creature)
    elseif npcHandler:getTopic(id) == 1 and destinations[text] then
        local destination = destinations[text]
        if destination[3] and not player:isPremium() then
            npcHandler:say("That city is only for premium travellers.", npc, creature)
            return true
        end
        selected[id] = destination
        npcHandler:setTopic(id, 2)
        npcHandler:say("Your new home will be " .. destination[1] .. ". Are you sure? {Yes} or {no}?", npc, creature)
    elseif text == "yes" and npcHandler:getTopic(id) == 2 then
        local choice = selected[id]
        if not choice or choice[3] and not player:isPremium() then return false end
        local town = Town(choice[1])
        local tile = Tile(choice[2])
        if not town or not tile or not tile:getGround() or tile:hasProperty(CONST_PROP_BLOCKSOLID) then
            npcHandler:say("The ship route is not ready; try again later.", npc, creature)
            return true
        end
        if not player:teleportTo(choice[2]) then
            npcHandler:say("The ship is blocked; try again later.", npc, creature)
            return true
        end
        player:setTown(town)
        selected[id] = nil
        npcHandler:setTopic(id, 0)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Welcome to " .. choice[1] .. "! Your new home has been set.")
    elseif text == "no" then
        npcHandler:setTopic(id, 1)
        selected[id] = nil
        npcHandler:say("Choose your home city when you are ready.", npc, creature)
    end
    return true
end
npcHandler:setMessage(MESSAGE_GREET, "Hello |PLAYERNAME|. Ask me for a {passage} to the mainland.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onTalk)
npcHandler:setCallback(CALLBACK_SET_INTERACTION, clear)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, clear)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)

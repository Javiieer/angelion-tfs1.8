local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local paradoxTopic = {}

function onCreatureAppear(cid)            npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid) paradoxTopic[cid] = nil; npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg)    npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                        npcHandler:onThink()    end


-- Storage IDs --

fmage        = 22114    
smage        = 22115
  
newaddon    = 'Ah, right! The Ferumbra\'s Hat! Here you go.'
noitems        = 'You do not have all the required items.'
noitems2    = 'You do not have all the required items or you do not have the outfit, which by the way, is a requirement for this addon.'
already        = 'It seems you already have this addon, don\'t you try to mock me son!'


local function grantMageHat(player, look)
    player:addOutfitAddon(look, 2)
    return player:hasOutfit(look, 2)
end
function MageSecond(cid, message, keywords, parameters, node)
    if not npcHandler:isFocused(cid) then return false end
    keywordHandler:reset(cid) -- consume the per-player keyword offer, once
    if message:lower():match("^%s*(.-)%s*$") ~= 'yes' then return true end
    local player = Player(cid)
    if not player or not player:isPlayer() then return true end
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.', cid)
        return true
    end
    local female = player:getSex() == 0
    local look = female and 138 or 130
    local mark = player:getStorageValue(smage)
    if player:hasOutfit(130, 2) or player:hasOutfit(138, 2) then
        npcHandler:say(already, cid)
        return true
    end
    if mark ~= -1 then
        -- Exact observed legacy bug: female paid once and got Summoner141/2.
        -- Restore the corresponding Mage bit on explicit request, no debit.
        -- Keep the mistakenly granted bit; an ambiguous mark is not proof.
        if mark == 1 and female and player:hasOutfit(141, 2) and player:canWearOutfit(look, 0) then
            if grantMageHat(player, look) then
                npcHandler:say('Ah, right! The mage hat! Here you go.', cid)
                player:getPosition():sendMagicEffect(13)
            end
        else
            npcHandler:say(already, cid)
        end
        return true
    end
    local hat = Angelion18.client(5903)
    if not player:canWearOutfit(look, 0) or player:getItemCount(hat) < 1 then
        npcHandler:say(noitems, cid)
        return true
    end
    local before = player:getItemCount(hat)
    if not player:removeItem(hat, 1) or player:getItemCount(hat) ~= before - 1 then
        local deficit = before - player:getItemCount(hat)
        assert(deficit >= 0, 'Zoltan: unexpected material gain')
        if deficit > 0 then assert(player:addItemExact(hat, deficit), 'Zoltan: material rollback failed') end
        assert(player:getItemCount(hat) == before, 'Zoltan: material count rollback failed')
        return true
    end
    if not grantMageHat(player, look) then
        assert(player:addItemExact(hat, 1), 'Zoltan: material rollback failed')
        assert(player:getItemCount(hat) == before, 'Zoltan: material count rollback failed')
        return true
    end
    player:setStorageValue(smage, 1)
    npcHandler:say('Ah, right! The mage hat! Here you go.', cid)
    player:getPosition():sendMagicEffect(13)
    return true
end
----------------------------------------Paradox-------------------------
function creatureSayCallback(cid, type, msg)
if (not npcHandler:isFocused(cid)) then
        return false
    end

		local queststate = getPlayerStorageValue(cid,6664)
		
		if msgcontains(msg, 'yenny the gentle') and queststate == 1 then
		npcHandler:say('Ah, Yenny the Gentle was one of the founders of the druid order called Crunors Caress, that has been originated in her hometown Carlin.', cid)
        paradoxTopic[cid] = 1
		elseif msgcontains(msg, 'crunors caress') and paradoxTopic[cid] == 1 and queststate == 1 then
			npcHandler:say('A quite undruidic order of druids they were, as far as we know. I have no more enlightening knowledge about them though.', cid)
				setPlayerStorageValue(cid,6665,1)
                paradoxTopic[cid] = 2
		elseif (msgcontains(msg, 'no') or msgcontains(msg, 'bye')) and (paradoxTopic[cid] or 0) >= 1 and (paradoxTopic[cid] or 0) <= 2 then
			npcHandler:say('Good Bye. |PLAYERNAME|!', cid)
			

			paradoxTopic[cid] = nil
		end
	-- Place all your code in here. Remember that hi, bye and all that stuff is already handled by the npcsystem, so you do not have to take care of that yourself.
	return true
end


node1 = keywordHandler:addKeyword({'mage hat'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'To get mage hat you need give me a ferumbras\' hat. Do you have them with you?'})
node1:addChildKeyword({'yes'}, MageSecond, {})
node1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'Alright then. Come back when you got all neccessary items.', reset = true})

node2 = keywordHandler:addKeyword({'addon'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'To get mage hat you need give me a ferumbras\' hat. Do you have them with you?'})
node2:addChildKeyword({'yes'}, MageSecond, {})
node2:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'Alright then. Come back when you got all neccessary items.', reset = true})




-- The native keyword matcher uses substring matching (e.g. "yes please").
-- Clear only the current addon's node on any non-exact reply, then allow the
-- original default Paradox callback/focus system to process that message.
local function guardMageConfirmation(cid, _, message)
    local node = keywordHandler:getLastNode(cid)
    if node ~= node1 and node ~= node2 then return true end
    if not npcHandler:isFocused(cid) then
        keywordHandler:reset(cid)
        return true
    end
    local answer = message:lower():match("^%s*(.-)%s*$")
    if answer ~= 'yes' and answer ~= 'no' then keywordHandler:reset(cid) end
    return true
end
npcHandler:setCallback(CALLBACK_CREATURE_SAY, guardMageConfirmation)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
local function resetParadoxTopic(cid)
    paradoxTopic[cid] = nil
    return true
end
npcHandler:setCallback(CALLBACK_GREET, resetParadoxTopic)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, resetParadoxTopic)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

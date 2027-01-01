local _ENV = Angelion18.environment()
-- Numeric IDs derived from the pinned Crystal compatibility namespace and confirmed in prior native R2 receipts.
local STAGE, LOG = 908774037, 1406724280
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

local storeTalkCid = {}
local function greetCallback(playerId)
	local player = Player(playerId)
	if not player then return false end
	storeTalkCid[playerId] = nil

	if player:getStorageValue(STAGE) < 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Oh, heaven must have sent you! Could you please help me with a {quest}?")
		storeTalkCid[playerId] = 0
	elseif player:getStorageValue(STAGE) == 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, darling... so about that firewood, could you please {help} me?")
		storeTalkCid[playerId] = 2
	elseif player:getStorageValue(STAGE) == 2 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, darling... so about the {dead trees}, let me explain that a little more, {yes}?")
		storeTalkCid[playerId] = 3
	elseif player:getStorageValue(STAGE) == 3 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, darling... so about the {branches}, let me explain that a little more, {yes}?")
		storeTalkCid[playerId] = 4
	elseif player:getStorageValue(STAGE) == 4 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, darling... so about the {pushing}, let me explain that a little more, {yes}?")
		storeTalkCid[playerId] = 5
	elseif player:getStorageValue(STAGE) == 5 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, darling... so about the {cart}, let me explain that a little more, {yes}?")
		storeTalkCid[playerId] = 6
	elseif player:getStorageValue(STAGE) == 6 then
		npcHandler:setMessage(MESSAGE_GREET, "Oh, sweetheart, is there a problem with the quest? Should I {explain} it again?")
		storeTalkCid[playerId] = 7
	elseif player:getStorageValue(STAGE) == 7 then
		npcHandler:setMessage(MESSAGE_GREET, "Right, thank you sweetheart! This will be enough to heat my oven. Oh, and you are probably waiting for your reward, {yes}?")
		storeTalkCid[playerId] = 8
	elseif player:getStorageValue(STAGE) == 8 then
		npcHandler:setMessage(MESSAGE_GREET, "Oh, welcome back, dear |PLAYERNAME|! Are you here for a little chat? Just use the highlighted {keywords} again to choose a {topic}.")
	else
		return false
	end
	return true
end

local function creatureSayCallback(playerId, type, message)
	local player = Player(playerId)

	if not player or not npcHandler:isFocused(playerId) then
		return false
	end

	local topic = storeTalkCid[playerId]
	local word = message:lower():match("^%s*(.-)%s*$")
	local stage = player:getStorageValue(STAGE)
	if not topic then return true end
	-- Do not trust stale focus after an external storage change.
	if (topic <= 1 and stage >= 1) or (topic >= 2 and stage ~= topic - 1) then
		return true
	end
	local accepted = {
		[0] = {quest = true, yes = true, ok = true},
		[1] = {quest = true, yes = true, ok = true},
		[2] = {help = true, yes = true, quest = true, ok = true, okay = true},
		[3] = {["dead trees"] = true, yes = true, quest = true, ok = true, okay = true},
		[4] = {branches = true, yes = true, quest = true, ok = true, alright = true},
		[5] = {pushing = true, yes = true, quest = true, ok = true, alright = true},
		[6] = {cart = true, yes = true, quest = true, ok = true, alright = true},
		[7] = {explain = true, yes = true, quest = true, ok = true},
		[8] = {yes = true},
	}
	if accepted[topic] and accepted[topic][word] then
		if storeTalkCid[playerId] == 0 then
			npcHandler:say("By the way, 'quest' is a keyword that many NPCs react to, especially those which have tasks for you. So darling, about that {quest}... are you listening?", playerId)
			storeTalkCid[playerId] = 1
		elseif storeTalkCid[playerId] == 1 then
			npcHandler:say("Thank you so much for your kindness. I'm an old woman and I desperately need firewood for my oven. Could you please help me?", playerId)
			player:setStorageValue(LOG, 1)
			player:setStorageValue(STAGE, 1)
			storeTalkCid[playerId] = 2
		elseif storeTalkCid[playerId] == 2 then
			npcHandler:say("You're such a treasure. In the forest south of here, there are {dead trees} without any leaves. The first thing you have to do is search for one, {okay}?", playerId)
			player:setStorageValue(LOG, 2)
			player:setStorageValue(STAGE, 2)
			storeTalkCid[playerId] = 3
		elseif storeTalkCid[playerId] == 3 then
			npcHandler:say("Splendid, once you've found one, 'Use' it to break a branch from it. Did you understand that so far?", playerId)
			player:setStorageValue(LOG, 3)
			player:setStorageValue(STAGE, 3)
			storeTalkCid[playerId] = 4
		elseif storeTalkCid[playerId] == 4 then
			npcHandler:say("Good... so after you broke a branch, please push it here and select 'use with'. That will turn your mouse cursor into crosshairs. Then left-click on my cart. {Alright}?", playerId)
			player:setStorageValue(LOG, 4)
			player:setStorageValue(STAGE, 4)
			storeTalkCid[playerId] = 5
		elseif storeTalkCid[playerId] == 5 then
			npcHandler:say("To push the branch, drag and drop it on the grass by holding the left mousebutton and moving the cursor to where you want to throw the branch. Just push it near my cart before you 'Use' it, {alright}?", playerId)
			player:setStorageValue(LOG, 5)
			player:setStorageValue(STAGE, 5)
			storeTalkCid[playerId] = 6
		elseif storeTalkCid[playerId] == 6 then
			npcHandler:say({
				"Thank you darling! My cart is right beside me. It's a little complicated: I need some firewood, but it's very difficult for my slightly advanced age. ...",
				"Please go into the the forest southeast of here. You will find fine old rotten brown trees. Please RIGHT-CLICK in the lower right corner of that tree and choose 'USE'. That way, a branch should appear on the map. ...",
				"Don't put it in your inventory like before, but instead DRAG it over the map by LEFT-CLICKING the loose branch, HOLDING the LEFT MOUSE BUTTON and moving it over the map. ...",
				"When you are close to my cart, USE the branch WITH the cart: RIGHT-CLICK the branch on the floor and select 'USE WITH', Then LEFT-CLICK on the cart. Don't worry, you will see what I mean on the way. Thanks and {bye} for now!",
			}, playerId)
			player:setStorageValue(LOG, 6)
			player:setStorageValue(STAGE, 6)
			Position(32064, 32273, 7):sendMagicEffect(CONST_ME_TUTORIALARROW)
			-- Releasing focus here cancels all queued private speech chunks in
			-- the 8.60 compatibility handler. Let the normal bye/walk-away
			-- close the conversation after the instructions have been heard.
			storeTalkCid[playerId] = 7
		elseif storeTalkCid[playerId] == 7 then
			npcHandler:say({
				"Well, you know that old women like me like to talk a lot. If you see three dots at the end of a sentence, I have still something to say and you should not interrupt, like now ...",
				"Patience is a virtue, young adventurer! So, the quest was to go into the forest south of here and to find a dead tree. Wait, let me continue! ...",
				"'Use' a tree to break a dry branch from it. Afterwards, drag and drop the branch back to my cart and select 'Use with', then left-click on my cart. Thanks again for offering your help!",
			}, playerId)
			storeTalkCid[playerId] = nil
		elseif storeTalkCid[playerId] == 8 then
			npcHandler:say("Oh, you deserve it. You really have earned some experience! Also, you may enter my little house now and take what's in that chest beside my bed. Good {bye} for now!", playerId)
			player:addExperience(50, true)
			Position(32058, 32266, 6):sendMagicEffect(CONST_ME_TUTORIALARROW)
			player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
			player:setStorageValue(LOG, 8)
			player:setStorageValue(STAGE, 8)
			storeTalkCid[playerId] = nil
		end
	elseif word == "no" then
		if storeTalkCid[playerId] == 7 then
			npcHandler:say("Well then, I hope you find nice and dry branches for me! Good {bye}!", playerId)
			storeTalkCid[playerId] = nil
		end
	end
	return true
end

local function reset(playerId)
    storeTalkCid[playerId] = nil
    return true
end
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye |PLAYERNAME|, may Uman bless you!.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye traveller, take care.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

local _ENV = Angelion18.environment()
-- Storage IDs derived from pinned Crystal namespace and native historical receipts.
local STAGE, LOG, TRADE = 819110686, 1350865139, 1483689099
local MEAT, HAM, GOLD = 3577, 3582, 3031
local storeTalkCid = {}
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end
function onPlayerCloseChannel(cid) npcHandler:onPlayerCloseChannel(cid) end
function onPlayerEndTrade(cid) npcHandler:onPlayerEndTrade(cid) end

local function greetCallback(playerId)
	local player = Player(playerId)
	if not player then return false end
	storeTalkCid[playerId] = nil

	if player:getStorageValue(STAGE) < 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Be greeted, |PLAYERNAME|! As a tailor and merchant I have to say - we need to do something about your {outfit}, shall we?")
		player:setStorageValue(STAGE, 1)
		player:setStorageValue(LOG, 1)
		storeTalkCid[playerId] = 1
	elseif player:getStorageValue(STAGE) == 1 then
		npcHandler:setMessage(MESSAGE_GREET, "Hey, I thought you were going to run away, but luckily you came back. I'll show you how to change your {outfit}, okay?")
		storeTalkCid[playerId] = 1
	elseif player:getStorageValue(STAGE) == 2 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back! You know, after providing my little outfit service, I like to ask a little favour of you. Can you {help} me?")
		storeTalkCid[playerId] = 2
	elseif player:getStorageValue(STAGE) == 3 then
		npcHandler:setMessage(MESSAGE_GREET, "Oh hey |PLAYERNAME|, you didn't answer my question yet - could you help me get some {food}? I'll even give you some gold for it.")
		storeTalkCid[playerId] = 3
	elseif player:getStorageValue(STAGE) == 4 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back |PLAYERNAME|, I hope you changed your mind and will bring me some {meat}? I'll even give you some gold for it.")
		storeTalkCid[playerId] = 4
	elseif player:getStorageValue(STAGE) == 5 then
		npcHandler:setMessage(MESSAGE_GREET, "Welcome back, |PLAYERNAME|! Did you have a successful hunt and carry a piece of {meat} or ham with you?")
		storeTalkCid[playerId] = 5
	elseif player:getStorageValue(STAGE) == 6 then
		if player:getItemCount(3577) > 0 or player:getItemCount(3582) > 0 then
			npcHandler:setMessage(MESSAGE_GREET, "Welcome back, |PLAYERNAME|! Do you still have that piece of meat or ham? If so, please ask me for a {trade} and I'll give you some gold for it.")
			storeTalkCid[playerId] = 6
		else
			npcHandler:setMessage(MESSAGE_GREET, "Welcome back, |PLAYERNAME|! Where did you put that delicious piece of food? Did you eat it yourself? Well, if you find another one, please come back.")
			storeTalkCid[playerId] = 6
		end
	elseif player:getStorageValue(STAGE) == 7 then
		npcHandler:setMessage(MESSAGE_GREET, "Hey there, |PLAYERNAME|! Now that you've traded with me, are you {ready} to cross the bridge to Rookgaard?")
		storeTalkCid[playerId] = 7
	elseif player:getStorageValue(STAGE) == 8 then
		npcHandler:setMessage(MESSAGE_GREET, "Hello again, |PLAYERNAME|! What are you still doing here? You should head over the bridge to Rookgaard village now!")
		storeTalkCid[playerId] = nil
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
	if not topic or player:getStorageValue(STAGE) ~= topic then return true end
	local accepted = {
		[1] = {outfit = true, yes = true, ok = true, okay = true},
		[2] = {help = true, yes = true, ok = true, okay = true},
		[3] = {food = true, yes = true, ok = true, okay = true},
		[4] = {meat = true, ham = true, yes = true, ok = true, okay = true},
		[5] = {meat = true, ham = true, yes = true, ok = true, okay = true},
		[7] = {ready = true, yes = true, ok = true, okay = true},
	}
	if accepted[topic] and accepted[topic][word] then
		if storeTalkCid[playerId] == 1 then
			npcHandler:say("Very well. Just choose an outfit and a colour combination that suits you. You can open this dialogue anytime by right-clicking on yourself and selecting 'Set Outfit'. Just try it and then talk to me again!", playerId)
			player:setStorageValue(STAGE, 2)
			player:setStorageValue(LOG, 2)
			-- Stage 2 means the original outfit window was offered, not that selection was verified.
			player:sendTutorial(12)
			player:sendOutfitWindow()
			storeTalkCid[playerId] = 2
		elseif storeTalkCid[playerId] == 2 then
			npcHandler:say("You see, I'm quite hungry from standing here all day. Could you get me some {food}?", playerId)
			player:setStorageValue(STAGE, 3)
			player:setStorageValue(LOG, 3)
			storeTalkCid[playerId] = 3
		elseif storeTalkCid[playerId] == 3 then
			npcHandler:say("Thank you! I would do it myself, but I don't have a weapon. Just kill a few rabbits or deer, loot food from them and bring me one piece of {meat} or ham, will you?", playerId)
			player:setStorageValue(STAGE, 4)
			player:setStorageValue(LOG, 4)
			storeTalkCid[playerId] = 4
		elseif storeTalkCid[playerId] == 4 then
			npcHandler:say("Splendid. I'll be awaiting your return eagerly. Don't forget that you can click on the 'Chase Opponent' button to run after those fast creatures. Good {bye} for now!", playerId)
			player:setStorageValue(STAGE, 5)
			player:setStorageValue(LOG, 5)
			storeTalkCid[playerId] = 5
		elseif storeTalkCid[playerId] == 5 then
			if player:getItemCount(3577) > 0 or player:getItemCount(3582) > 0 then
				npcHandler:say("What's that delicious smell? That must be a piece of meat! Please hurry, simply ask me for a {trade} and I'll give you two gold pieces for it!", playerId)
				player:setStorageValue(LOG, 6)
				player:setStorageValue(STAGE, 6)
				player:setStorageValue(TRADE, 1)
				storeTalkCid[playerId] = 6
			else
				npcHandler:say("Hmm. No, I don't think you have something with you that I'd like to eat. Please come back once you looted a piece of meat or a piece of ham from a rabbit or deer.", playerId)
			end
		elseif storeTalkCid[playerId] == 7 and player:getStorageValue(STAGE) == 7 then
			npcHandler:say({
				"Well, that's how trading with NPCs like me works. I think you are ready now to cross the bridge to Rookgaard, just follow the path to the northwest. Good luck, " .. player:getName() .. "! ...",
				"And by the way: if you thought all of this was boring and you'd rather skip the tutorial with your next character, just say 'skip tutorial' to Santiago. ...",
				"Then you'll miss out on those nice items and experience though. Hehehe! It's your choice. Well, take care for now!",
			}, playerId)
			player:setStorageValue(LOG, 7)
			player:setStorageValue(STAGE, 8)
			-- Do not release focus before all three queued instructions arrive.
			storeTalkCid[playerId] = nil
		end
	elseif topic == 6 and word == "ready" then
		npcHandler:say("Sell me a piece of meat or ham in the {trade} window first.", playerId)
	end
	return true
end

local function tradeEligible(cid)
    local player = Player(cid)
    return player and npcHandler:isFocused(cid) and npcHandler:isInRange(cid)
        and storeTalkCid[cid] == 6 and player:getStorageValue(STAGE) == 6
        and player:getStorageValue(TRADE) == 1
end

local shopModule = ShopModule:new()
npcHandler:addModule(shopModule)
-- nil names means no old speech-sale keyword; the genuine shop window is required.
shopModule:addSellableItem(nil, HAM, 2, "ham")
shopModule:addSellableItem(nil, MEAT, 2, "meat")

function shopModule:callbackOnSell(cid, itemid, subtype, amount, ignoreEquipped, inBackpacks)
    if not tradeEligible(cid) or (itemid ~= MEAT and itemid ~= HAM)
        or type(amount) ~= "number" or amount < 1 or amount > 10000 or amount % 1 ~= 0 then
        return false
    end
    local player = Player(cid)
    if player:getItemCount(itemid) < amount then
        player:sendCancelMessage("You do not have this object.")
        return false
    end
    -- Exact exchange API cannot filter equipment. Fail closed if the player
    -- requested exclusion and carries matching food in a direct equipment slot.
    if ignoreEquipped then
        for slot = 1, 10 do
            local item = player:getSlotItem(slot)
            if item and item:getId() == itemid then
                player:sendCancelMessage("Move the food to your backpack before selling it.")
                return false
            end
        end
    end
    -- Atomically remove actual carried food and pay exact carried-only gold.
    -- No fallback to ground, no dialogue-only reward, no second sale credit.
    if not player:exchangeItemsExact(itemid, amount, GOLD, amount * 2) then
        player:sendCancelMessage("Make room for the gold and try the trade again.")
        return false
    end
    player:setStorageValue(STAGE, 7)
    player:setStorageValue(TRADE, 0)
    storeTalkCid[cid] = 7
    player:sendTextMessage(MESSAGE_INFO_DESCR,
        string.format("Sold %ix %s for %i gold.", amount, itemid == MEAT and "meat" or "ham", amount * 2))
    self.npcHandler.talkStart[cid] = os.time()
    return true
end

local function reset(playerId)
    storeTalkCid[playerId] = nil
    return true
end
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_ONTRADEREQUEST, tradeEligible)
npcHandler:setMessage(MESSAGE_SENDTRADE, "Very nice! Food for me! Sell it to me, fast! Once you sold your food to me, just say {ready} to let me know you are done.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye |PLAYERNAME|!.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye traveller and enjoy your stay on Rookgaard.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink
_G.onPlayerCloseChannel = onPlayerCloseChannel
_G.onPlayerEndTrade = onPlayerEndTrade

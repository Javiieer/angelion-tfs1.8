local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

-- Guild start, missions 1-3, M4 assignment, and independent M6 report. Crystal-compatible numeric storages;
-- no dependency on Crystal's backend or dynamic Storage table.
local questline, mission01 = 1279985507, 1492493518
local mission02, mission03, mission04 = 1492493519, 1492493520, 1492493521
local mission06, fish = 1492493523, 7936
local mission07 = 1492493524
local invitation = 7933
local tusk, vase = 3044, 227
local pending = {}

local function clear(cid)
    pending[cid] = nil
    return true
end

local function deliver(player)
    local before = player:getItemCount(tusk)
    if before < 10 then return false end
    local function rollback()
        player:setStorageValue(questline, 1)
        player:setStorageValue(mission01, 1)
        local missing = before - player:getItemCount(tusk)
        if missing > 0 then player:addItemExact(tusk, missing) end
        assert(player:getStorageValue(questline) == 1 and player:getStorageValue(mission01) == 1
            and player:getItemCount(tusk) == before, "Dorian: exact rollback failed")
    end
    if not player:removeItem(tusk, 10) or player:getItemCount(tusk) ~= before - 10 then
        rollback()
        return false
    end
    player:setStorageValue(mission01, 2)
    if player:getStorageValue(mission01) ~= 2 then
        rollback()
        return false
    end
    player:setStorageValue(questline, 2)
    if player:getStorageValue(questline) ~= 2 then
        rollback()
        return false
    end
    return true
end

-- M2 uses a single ordinary quest vase, keyed to its acquired stage.
local function deliverVase(player)
    local before = player:getItemCount(vase)
    if before < 1 then return false end
    local function rollback()
        player:setStorageValue(questline, 2)
        player:setStorageValue(mission02, 2)
        local missing = before - player:getItemCount(vase)
        if missing > 0 then player:addItemExact(vase, missing) end
        assert(player:getStorageValue(questline) == 2 and player:getStorageValue(mission02) == 2
            and player:getItemCount(vase) == before, "Dorian M2: exact rollback failed")
    end
    -- Reserve state first so a failed stage write does not consume the vase.
    player:setStorageValue(mission02, 3)
    if player:getStorageValue(mission02) ~= 3 then rollback() return false end
    player:setStorageValue(questline, 3)
    if player:getStorageValue(questline) ~= 3 then rollback() return false end
    if not player:removeItem(vase, 1) or player:getItemCount(vase) ~= before - 1 then
        rollback()
        return false
    end
    return true
end

local function deliverInvitation(player)
    local before = player:getItemCount(invitation)
    if before < 1 then return false end
    local function rollback()
        player:setStorageValue(questline, 3)
        player:setStorageValue(mission03, 2)
        local missing = before - player:getItemCount(invitation)
        if missing > 0 then player:addItemExact(invitation, missing) end
        assert(player:getStorageValue(questline) == 3 and player:getStorageValue(mission03) == 2
            and player:getItemCount(invitation) == before, "Dorian M3: exact rollback failed")
    end
    -- Reserve state first so a failed stage write does not consume the invitation.
    player:setStorageValue(mission03, 3)
    if player:getStorageValue(mission03) ~= 3 then rollback() return false end
    player:setStorageValue(questline, 4)
    if player:getStorageValue(questline) ~= 4 then rollback() return false end
    if not player:removeItem(invitation, 1) or player:getItemCount(invitation) ~= before - 1 then
        rollback()
        return false
    end
    return true
end

-- The original goldfish report consumes one fish, then M6=4 and Q=7.
-- Reserve storage before removal; rollback inventory and state on failure.
local function deliverFish(player)
    if player:isPersistenceQuarantined() then return false end
    local before = player:getItemCount(fish)
    if before < 1 then return false end
    local function rollback()
        player:setStorageValue(questline, 6)
        player:setStorageValue(mission06, 3)
        local missing = before - player:getItemCount(fish)
        if missing > 0 then player:addItemExact(fish, missing) end
        if player:getStorageValue(questline) ~= 6 or player:getStorageValue(mission06) ~= 3
            or player:getItemCount(fish) ~= before then
            player:quarantinePersistence("thieves-m6-report-rollback")
        end
    end
    player:setStorageValue(mission06, 4)
    if player:getStorageValue(mission06) ~= 4 then rollback() return false end
    player:setStorageValue(questline, 7)
    if player:getStorageValue(questline) ~= 7 then rollback() return false end
    if not player:removeItem(fish, 1) or player:getItemCount(fish) ~= before - 1 then
        rollback()
        return false
    end
    return true
end

local function callback(cid, type, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then
        clear(cid)
        return false
    end
    local player = Player(cid)
    if not player then clear(cid) return false end
    local word = string.lower(msg):match("^%s*(.-)%s*$")
    local q, m1 = player:getStorageValue(questline), player:getStorageValue(mission01)
    local m2, m3 = player:getStorageValue(mission02), player:getStorageValue(mission03)
    local m4 = player:getStorageValue(mission04)
    local m6 = player:getStorageValue(mission06)
    local m7 = player:getStorageValue(mission07)
    local topic = pending[cid]
    clear(cid)
    if word == "join" or word == "thieves" then
        if q < 1 and m1 < 1 then
            npcHandler:say("Hm. Well, we could use some fresh blood. Ahum. Do you want to join the thieves guild, " .. player:getName() .. "?", cid)
            pending[cid] = {kind = 1, q = q, m1 = m1}
        end
    elseif word == "mission" then
        if q == 1 and m1 < 1 then
            player:setStorageValue(mission01, 1)
            if player:getStorageValue(mission01) == 1 then
                npcHandler:say({
                    "Your first job is quite easy. The Thaian officials are unwilling to share the wealth they've accumulated in their new town Port Hope. ...",
                    "They insist that most resources belong to the crown. This is quite sad, especially ivory is in high demand. Collect 10 elephant tusks and bring them to me.",
                }, cid)
            end
        elseif q == 1 and m1 == 1 then
            npcHandler:say("Have you finished your mission?", cid)
            pending[cid] = {kind = 2, q = q, m1 = m1}
        elseif q == 2 and m2 < 1 then
            player:setStorageValue(mission02, 1)
            if player:getStorageValue(mission02) == 1 then
                npcHandler:say({
                    "A client of our guild would like to get a certain vase. Unfortunately, it's not for sale. Well, by the original owner, that is. ...",
                    "We, on the other hand, would gladly sell him the vase. Therefore, it would come in handy if we get this vase in our hands. ...",
                    "Luckily, the walls of the owner's house are covered with vines, that will make a burglary quite easy. ...",
                    "You'll still need some lock picks to get the chest open in which the vase is stored. Must be your lucky day, as I'm selling lock picks for a fair price. ...",
                    "You might need some of them to get that chest open. The soon to be ex-owner of that vase is Sarina, the proprietor of Carlin's general store.",
                }, cid)
            end
        elseif q == 2 and m2 == 2 then
            npcHandler:say("Have you finished your mission?", cid)
            pending[cid] = {kind = 3, q = q, m1 = m1, m2 = m2}
        elseif q == 3 and m3 < 1 then
            player:setStorageValue(mission03, 1)
            if player:getStorageValue(mission03) == 1 then
                npcHandler:say({
                    "Our beloved king will hold a great festivity at the end of the month. Unfortunately he forgot to invite one of our guild's representatives. ...",
                    "Of course it would be rude to point out this mistake to the king. It will be your job to get us an invitation to the ball. ...",
                    "Moreover, It will be a great chance to check the castle for, well, opportunities. I'm sure you understand. However, it's up to that pest Oswald to give out invitations, so he's the man you're looking for.",
                }, cid)
            end
        elseif q == 3 and m3 == 2 then
            npcHandler:say("Have you finished your mission?", cid)
            pending[cid] = {kind = 4, q = q, m1 = m1, m2 = m2, m3 = m3}
        elseif q == 4 and m4 < 1 then
            player:setStorageValue(mission04, 1)
            if player:getStorageValue(mission04) == 1 then
                npcHandler:say({
                    "Your next mission is somewhat bigger and I'm sure much fun for you. Some new-rich merchant is being a bit more greedy than it's good for him. ...",
                    "The good thing is he's as stupid as greedy, so we have a little but cunning plan. We arranged the boring correspondence in advance, so you'll come in when the fun starts. ...",
                    "You'll disguise yourself as the dwarven ambassador and sell that fool the old dwarven bridge, south of Kazordoon. ...",
                    "Well, actually it is a bit more complicated than that. Firstly, you'll have to get forged documents. Ask around in the criminal camp to find a forger. ...",
                    "Secondly, you'll need a disguise. Percybald in Carlin is an eccentric actor that might help you with that. ...",
                    "As soon as you got both things, travel to Venore and find the merchant Nurik. Trade the false documents for the famous painting of Mina Losa and bring it to me.",
                }, cid)
            end
        elseif q == 6 and m6 == 3 then
            npcHandler:say("Have you finished your mission?", cid)
            pending[cid] = {kind = 5, q = q, m1 = m1, m6 = m6}
        elseif q == 7 and m7 < 1 and not player:isPersistenceQuarantined() then
            player:setStorageValue(mission07, 1)
            if player:getStorageValue(mission07) == 1 then
                npcHandler:say({
                    "We'd like to ease our lives somewhat. Therefore, we would appreciate the cooperation with one of the Venore city guards. ...",
                    "Find some dirt about one of them. It's unimportant what it is. As soon as we have a foothold, we'll convince him to cooperate. Bring me whatever you may find.",
                }, cid)
            end
        end
    elseif word == "lock pick" then
        npcHandler:say("Yes, I sell lock picks. Ask me for a trade.", cid)
    elseif word == "yes" and topic and topic.q == q and topic.m1 == m1 then
        if topic.kind == 1 and q < 1 and m1 < 1 then
            player:setStorageValue(questline, 1)
            if player:getStorageValue(questline) == 1 then
                npcHandler:say({
                    "Excellent. You'll learn this trade from scratch. Our operations cover many fields of work. Some aren't even illegal. ...",
                    "Well, as long as you don't get caught at least. Ask me for a mission whenever you're ready.",
                }, cid)
            end
        elseif topic.kind == 2 and q == 1 and m1 == 1 and deliver(player) then
            npcHandler:say("What a fine material. That will be worth a coin or two. So far, so good. Ask me for another mission if you're ready for it.", cid)
        elseif topic.kind == 3 and q == 2 and m2 == 2 and topic.m2 == m2 and deliverVase(player) then
            npcHandler:say("What an ugly vase. But who am I to question the taste of our customers? Anyway, I might have another mission in store for you.", cid)
        elseif topic.kind == 4 and q == 3 and m3 == 2 and topic.m2 == m2 and topic.m3 == m3 and deliverInvitation(player) then
            npcHandler:say({
                    "Ah, the key to untold riches. Don't worry, we'll make sure that no one will connect you to the disappearance of certain royal possessions. ...",
                    "You're too valuable to us. Speaking about your value, I might have some other mission for you.",
            }, cid)
        elseif topic.kind == 5 and q == 6 and m6 == 3 and topic.m6 == m6 and deliverFish(player) then
            npcHandler:say("This little goldfish will bring us a hefty ransom! Just ask me if you're ready for another mission.", cid)
        end
    end
    return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|! Why do you disturb me?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye, |PLAYERNAME|!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, callback)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)

-- Trade-window only like the Crystal shop. No speech-market alias that
-- could consume a quest confirmation. Intervening trade cancels pending.
npcHandler:setCallback(CALLBACK_CREATURE_SAY, function(cid, type, msg)
    if string.lower(msg):match("^%s*(.-)%s*$") ~= "yes" then clear(cid) end
    return true
end)
npcHandler:setCallback(CALLBACK_ONTRADEREQUEST, clear)
npcHandler:setCallback(CALLBACK_ONBUY, clear)
npcHandler:setCallback(CALLBACK_PLAYER_CLOSECHANNEL, clear)
local shop = ShopModule:new()
npcHandler:addModule(shop)
shop:addBuyableItem(nil, 7889, 50, 1, "lock pick")

npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

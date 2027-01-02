local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local talkState = {}
local storage = 72372
local ritualStorage = 17935
local DANCE_PROMPT, PRODUCTS_MENU, SACRIFICE_PROMPT = 3, 4, 5
local products = {Angelion18.client(11109), Angelion18.client(5876), Angelion18.client(5878)}
local crest = Angelion18.client(11111)
function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local function clear(cid)
    talkState[cid] = nil
    return true
end

-- Reserve one exact, non-stackable reward in inventory before consuming any
-- input. If space is tight, ask for room rather than dropping it on the map.
-- The input ledger restores exact stock stack counts on a failed native debit.
local function deliver(player)
    local before, beforeCrest = {}, player:getItemCount(crest)
    for _, id in ipairs(products) do
        before[id] = player:getItemCount(id)
        if before[id] < 5 then
            return false, "You don't have the neccessary items"
        end
    end
    local reward = Game.createItem(crest, 1)
    if not reward then return false, "You do not have enough room or capacity." end
    if player:addItemEx(reward, false) ~= RETURNVALUE_NOERROR then
        reward:remove()
        return false, "You do not have enough room or capacity."
    end
    local function rollback()
        local restored = reward:remove()
        for _, id in ipairs(products) do
            local missing = before[id] - player:getItemCount(id)
            if missing > 0 then player:addItemExact(id, missing) end
            restored = restored and player:getItemCount(id) == before[id]
        end
        assert(restored and player:getItemCount(crest) == beforeCrest, "Ulala: exact rollback failed")
    end
    if player:getItemCount(crest) ~= beforeCrest + 1 then
        rollback()
        return false, "You do not have enough room or capacity."
    end
    for _, id in ipairs(products) do
        if not player:removeItem(id, 5) or player:getItemCount(id) ~= before[id] - 5 then
            rollback()
            return false, "You don't have the neccessary items"
        end
    end
    -- Stage2 and XP belong only to a completed, inventory-only delivery.
    player:setStorageValue(storage, 2)
    if player:getStorageValue(storage) ~= 2 then
        rollback()
        return false, "Please try again."
    end
    if not player:addExperience(10000) then
        player:setStorageValue(storage, 1)
        rollback()
        return false, "Please try again."
    end
    return true
end

-- Legacy ritual sacrifice is independent of the standalone products quest.
-- No crest or XP here. Preflight all three exact counts and restore any
-- partial debit on failure; no other quest storage may change.
local function sacrifice(player)
    local before = {}
    for _, id in ipairs(products) do
        before[id] = player:getItemCount(id)
        if before[id] < 5 then return false end
    end
    local function rollback()
        local restored = true
        for _, id in ipairs(products) do
            local missing = before[id] - player:getItemCount(id)
            if missing > 0 then player:addItemExact(id, missing) end
            restored = restored and player:getItemCount(id) == before[id]
        end
        assert(restored and player:getStorageValue(ritualStorage) == 11, "Ulala ritual: exact rollback failed")
    end
    for _, id in ipairs(products) do
        if not player:removeItem(id, 5) or player:getItemCount(id) ~= before[id] - 5 then
            rollback()
            return false
        end
    end
    player:setStorageValue(ritualStorage, 12)
    if player:getStorageValue(ritualStorage) ~= 12 then
        rollback()
        return false
    end
    return true
end

local function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local stage = player:getStorageValue(storage)
    local word = msg:lower():match("^%s*(.-)%s*$")
    local ritual = player:getStorageValue(ritualStorage)
    local pending = talkState[cid]
    if ritual == 8 and word == "mission" and pending ~= PRODUCTS_MENU then
        clear(cid)
        if not npcHandler:isInRange(cid) then return false end
        npcHandler:say({
            "The great hunt! About to begin, but gods are not in favour of us yet. We need all help we get. We please Krunus with special nature dance. ...",
            "You seen Krunus altar south in camp, on mountain top? This is where dance is. If you do right steps Krunus will give you sign. If wrong, he not pleased. ...",
            "Do Krunus dance for us! Step and dance and turn around! You will know when you do good. Make {Krunus} happy and support our great hunt!",
        }, cid)
        talkState[cid] = DANCE_PROMPT
        return true
    elseif ritual == 8 and word == "krunus" then
        clear(cid)
        if pending == DANCE_PROMPT and npcHandler:isInRange(cid) then
            npcHandler:say("Krunus is God for plants and birth. He hidden in all that grows.", cid)
            player:setStorageValue(ritualStorage, 9)
        end
        return true
    elseif ritual >= 9 and ritual <= 16 and word == "mission" and pending ~= PRODUCTS_MENU then
        clear(cid)
        if not npcHandler:isInRange(cid) then return false end
        if ritual == 9 then
            npcHandler:say("Come back if you finished the dance.", cid)
        elseif ritual == 10 then
            npcHandler:say({
                "You born dancer! Krunus is pleased and support the great hunt. But he easy to please! Pandor much harder. We weak, so he sad about us. ...",
                "Maybe we can please with sacrifice of body parts of our enemies. But you need help us get it! We much too weak. ...",
                "If you bring us 5 teeth of green men, 5 skin of horned ones and 5 skin of snakemen that already be good. Please help tribe make Pandor happy!",
            }, cid)
            player:setStorageValue(ritualStorage, 11)
        elseif ritual == 11 then
            npcHandler:say("Please help tribe make Pandor happy! Did you bring us what I asked?", cid)
            talkState[cid] = SACRIFICE_PROMPT
        elseif ritual == 12 then
            npcHandler:say({
                "We need make sure Fasuon is on our side. There is laaaaaaaarge crystal on top of mountain. Don't know where come from, was there before us. Problem is - way is infested with creatures! ...",
                "Creatures from the other side of mountain. Bony! Scary! We too weak to go through there, can just run and hope to survive.. but you do better! ...",
                "Please find great crystal of Fasuon and pray there for his support!",
            }, cid)
            -- The legacy crystal consumes stage 14; stage 13 has no donor
            -- writer or documented semantics. Never synthesize that stage.
            player:setStorageValue(ritualStorage, 14)
        elseif ritual == 14 then
            npcHandler:say("Please find great crystal of Fasuon and pray there for his support!", cid)
        elseif ritual == 15 then
            npcHandler:say("You prayed to Fasuon! Me saw ray of lights on mountain top! Beautiful it was. Me thank you for your help. Great hunt almost can't go wrong now!", cid)
            player:setStorageValue(ritualStorage, 16)
        elseif ritual == 16 then
            npcHandler:say({
                "Uzroth very easy to anger. You been great help so far but me think that need to pray to Uzroth meself. Only me understand what he wants at time and he is veeeeeery moody. Cannot risk to make angry! ...",
                "So me will do when you gone. But me thank you very much. Go speak Lazaran and tell the gods are pleased now.",
            }, cid)
            player:setStorageValue(ritualStorage, 17)
        end
        return true
    elseif pending == SACRIFICE_PROMPT and word == "yes" then
        clear(cid)
        if ritual == 11 and npcHandler:isInRange(cid) then
            if sacrifice(player) then
                npcHandler:say("Me thank you! Me will bring sacrifice for Pandor. He surely be pleased with our work. Well your work, but me won't tell him. Teehee.", cid)
            else
                npcHandler:say("You do not have these things!", cid)
            end
        end
        return true
    elseif word == "quest" then
        clear(cid)
        npcHandler:say("I need to get my hands on some creature products, would you help?", cid)
        -- Preserve the independent products quest through its explicit
        -- quest -> mission vocabulary, at every ritual stage.
        if ritual >= 8 and ritual <= 16 then talkState[cid] = PRODUCTS_MENU end
    elseif word == "mission" then
        clear(cid)
        if stage == -1 then
            npcHandler:say({"Oh I am in need of {5 orc tooth}, {5 lizard leather} and {5 minotaur leather}, please bring me these products as fast as possible and Ill reward you somehow. ...", "Would you help me out, please?"}, cid)
            talkState[cid] = 1
        elseif stage == 1 then
            npcHandler:say("Bring me 5 orc tooth, 5 lizard leather and 5 minotaur leather. Say {products} when you are ready.", cid)
        elseif stage == 2 then
            npcHandler:say("Thank you, you have already brought me the products.", cid)
        end
    elseif word == "products" or word == "creature products" or word == "orc tooth" or word == "lizard leather" or word == "minotaur leather" then
        clear(cid)
        if stage == 1 then
            npcHandler:say("Have you brought all 5 orc tooth, 5 lizard leather and 5 minotaur leather?", cid)
            talkState[cid] = 2
        elseif stage == 2 then
            npcHandler:say("Thank you, you have already brought me the products.", cid)
        else
            npcHandler:say("Talk to me about your {mission} first.", cid)
        end
    elseif word == "yes" then
        local pending = talkState[cid]
        clear(cid)
        if pending == 1 and stage == -1 then
            player:setStorageValue(storage, 1)
            npcHandler:say("Thank you, please hurry up and get me them!", cid)
        elseif pending == 2 and stage == 1 then
            local ok, message = deliver(player)
            if ok then
                npcHandler:say("Thank you for bringing me the products, here take this crest to show that you have proven yourself a worthy dryad.)", cid)
            else
                npcHandler:say(message, cid)
            end
        end
    elseif word == "no" then
        clear(cid)
        npcHandler:say("Then not.", cid)
    else
        clear(cid)
        -- Unrelated conversation is never an implicitly confirmed delivery.
    end
    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

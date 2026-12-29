local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local pending = {}
local offers = @OFFERS@
local aliases = {}
local PRICE = 10000
local coins = {{Angelion18.client(2160),10000},{Angelion18.client(2152),100},{Angelion18.client(2148),1}}
for _, offer in ipairs(offers) do
    for _, word in ipairs(offer.words) do aliases[word] = offer end
    for _, row in ipairs(offer.materials) do
        row[1] = Angelion18.client(row[1])
    end
end
local function reset(cid) pending[cid] = nil; return true end
function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
local function refund(player, materials, before)
    for i = #materials, 1, -1 do
        local id = materials[i][1]
        local deficit = before[id] - player:getItemCount(id)
        assert(deficit >= 0, 'Jester addon: unexpected material gain')
        if deficit > 0 then assert(player:addItemExact(id, deficit), 'Jester addon: rollback failed') end
        assert(player:getItemCount(id) == before[id], 'Jester addon: rollback count failed')
    end
end
local function grant(player, cid, offer)
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.', cid)
        return
    end
    local look = player:getSex() == 1 and offer.male or offer.female
    -- Independent native bit and persisted receipt. Never charge again for
    -- a historically granted addon even if the old material was incorrect.
    if player:getStorageValue(offer.key) ~= -1 or player:hasOutfit(offer.male, offer.bit) or player:hasOutfit(offer.female, offer.bit) then
        npcHandler:say("It seems you already have this addon, don't you try to mock me son!", cid)
        return
    end
    -- Native stock base is locked/from=quest. Do not let an addon unlock
    -- it implicitly. No base acquisition route is fabricated here.
    if not player:hasOutfit(look, 0) or not player:canWearOutfit(look, 0) then
        npcHandler:say('You do not have the outfit, which by the way, is a requirement for this addon.', cid)
        return
    end
    -- Preflight every material and the exact carried price before removing
    -- anything. PRICE is divisible by both larger denominations, so
    -- largest-first always finds exact stock coins if carried value suffices.
    local before, debits = {}, {}
    for _, row in ipairs(offer.materials) do
        local id, amount = row[1], row[2]
        before[id] = player:getItemCount(id)
        if before[id] < amount then
            npcHandler:say('You do not have all the required items.', cid)
            return
        end
        debits[#debits+1] = {id, amount}
    end
    local left = PRICE
    for _, row in ipairs(coins) do
        local id, worth = row[1], row[2]
        before[id] = player:getItemCount(id)
        local amount = math.min(before[id], math.floor(left / worth))
        left = left - amount * worth
        debits[#debits+1] = {id, amount}
    end
    if left ~= 0 then npcHandler:say('You do not have all the required items.', cid); return end
    -- One journal for all required items and carried coins, no change
    -- creation or floor fallback. Restore exact counts on any failed debit.
    for _, row in ipairs(debits) do
        local id, amount = row[1], row[2]
        if amount > 0 and (not player:removeItem(id, amount) or player:getItemCount(id) ~= before[id] - amount) then
            refund(player, debits, before)
            return
        end
    end
    player:addOutfitAddon(look, offer.bit)
    if not player:hasOutfit(look, offer.bit) then refund(player, debits, before); return end
    player:setStorageValue(offer.key, 1)
    npcHandler:say(offer.success, cid)
    player:getPosition():sendMagicEffect(13)
end
local function normalized(message) return message:lower():match("^%s*(.-)%s*$") end
local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    local offer = pending[cid]
    if not offer then return true end
    pending[cid] = nil
    local answer = normalized(message)
    if answer == 'yes' or answer == 'no' then
        local player = Player(cid)
        if not player or not player:isPlayer() then return false end
        if answer == 'yes' then grant(player, cid, offer)
        else npcHandler:say('Alright then. Come back when you got all neccessary items.', cid) end
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    return true
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    -- Exact source addon keywords; every unrelated shop phrase stays native.
    local offer = aliases[normalized(message)]
    if not offer then return false end
    keywordHandler:reset(cid)
    pending[cid] = offer
    npcHandler:say(offer.prompt, cid)
    return true
end
npcHandler:setCallback(CALLBACK_GREET, reset)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onMessage)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

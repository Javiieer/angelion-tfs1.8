local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local pending = {}
local offers = {{
    key=22042,male=144,female=148,bit=2,words={'addon','fur'},
    materials={{5937,1},{5906,100},{5942,1},{5940,1}},
    prompt='To get druid bear fur you need give me Griffinclaw flower sample, 100 demon dusts, a blessed wooden stake and Ceirons wolf tooth chain. Do you have them with you?',
    furPrompt='To get druid wolf fur you need give me Griffinclaw flower sample, 100 demon dusts, a blessed wooden stake and Ceirons wolf tooth chain. Do you have them with you?',
    success='Ah, right! The druid bear fur or druid wolf fur! Here you go.'
}}
local aliases = {}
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
        assert(deficit >= 0, 'Druid fur addon: unexpected material gain')
        if deficit > 0 then assert(player:addItemExact(id, deficit), 'Druid fur addon: rollback failed') end
        assert(player:getItemCount(id) == before[id], 'Druid fur addon: rollback count failed')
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
    if not player:canWearOutfit(look, 0) then return end
    local before = {}
    for _, row in ipairs(offer.materials) do
        local id, amount = row[1], row[2]
        before[id] = player:getItemCount(id)
        if before[id] < amount then
            npcHandler:say('You do not have all the required items.', cid)
            return
        end
    end
    for _, row in ipairs(offer.materials) do
        local id, amount = row[1], row[2]
        if not player:removeItem(id, amount) or player:getItemCount(id) ~= before[id] - amount then
            refund(player, offer.materials, before)
            return
        end
    end
    player:addOutfitAddon(look, offer.bit)
    if not player:hasOutfit(look, offer.bit) then refund(player, offer.materials, before); return end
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
    -- Original donor keywords addon/fur. Tom/Ustan's first addon key is
    -- independent and neither modified nor required here.
    local offer = aliases[normalized(message)]
    if not offer then return false end
    keywordHandler:reset(cid)
    pending[cid] = offer
    npcHandler:say(normalized(message)=='fur' and offer.furPrompt or offer.prompt, cid)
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

local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local pending = {}
local offers = {
    {key=22003, maleBit=1, femaleBit=2, words={'hooded cloak','addon','winged tiara'},
     materials={{5947,1},{5876,100},{5948,100},{5891,5},{5887,1},{5888,1},{5889,1}},
     prompt='To get hooded cloak you need give me an engraved crossbow, 100 lizard leathers, 100 red dragon leather, 5 enchanted chicken wings, royal steel, hell steel and draconian steel. Do you have them with you?',
     femalePrompt='To get winged tiara you need give me an engraved crossbow, 100 lizard leathers, 100 red dragon leather, 5 enchanted chicken wings, royal steel, hell steel and draconian steel. Do you have them with you?',
     success='Ah, right! The hooded cloak or winged tiara! Here you go.'},
    {key=22004, maleBit=2, femaleBit=1, words={'second','second addon','addon gloves'},
     materials={{5875,1}},
     prompt='To get sniper gloves you need give me a pair of sniper gloves. Do you have them with you?',
     success='Ah, right! The sniper gloves! Here you go.'}
}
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
        assert(deficit >= 0, 'Hunter addon: unexpected material gain')
        if deficit > 0 then assert(player:addItemExact(id, deficit), 'Hunter addon: rollback failed') end
        assert(player:getItemCount(id) == before[id], 'Hunter addon: rollback count failed')
    end
end
local function grant(player, cid, offer)
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.', cid)
        return
    end
    local male = player:getSex() == 1
    local look = male and 129 or 137
    local bit = male and offer.maleBit or offer.femaleBit
    -- Independent native bit and persisted receipt. Never charge again for
    -- a historically granted addon even if the old material was incorrect.
    if player:getStorageValue(offer.key) ~= -1 or player:hasOutfit(129, offer.maleBit) or player:hasOutfit(137, offer.femaleBit) then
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
    player:addOutfitAddon(look, bit)
    if not player:hasOutfit(look, bit) then refund(player, offer.materials, before); return end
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
    -- The ordinary exact 'sniper gloves' keyword belongs to the donor XML
    -- sale for 2000 gold. Keep 'second' as the donor's working addon alias
    -- and explicit 'second addon'/'addon gloves' without stealing that sale.
    local offer = aliases[normalized(message)]
    if not offer then return false end
    keywordHandler:reset(cid)
    pending[cid] = offer
    local word = normalized(message)
    npcHandler:say(offer.femalePrompt and (word == 'addon' or word == 'winged tiara') and offer.femalePrompt or offer.prompt, cid)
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

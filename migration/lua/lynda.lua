local _ENV = Angelion18.environment()
local npcHandler = NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npcHandler)
local pending = {}
local claimed = 22663 -- exact donor Mage receipt; never write Summoner's 22011
local legacy = {{2181,1},{2182,1},{2183,1},{2185,1},{2186,1},{2187,1},{2188,1},{2189,1},{2190,1},{2191,1},{5904,10},{2193,20},{5809,1}}
local materials = {}
for i, row in ipairs(legacy) do materials[i] = {Angelion18.client(row[1]), row[2]} end
local requirements = 'wand of vortex,wand of dragonbreath,wand of decay,wand of cosmic energy, wand of inferno, snakebite rod, moonlight rod, necrotic rod, terra rod, hailstorm rod, 10 magic sulphurs, 20 ankhs and a soul stone. Do you have it with you?'
local function reset(cid) pending[cid] = nil; return true end
function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
local function grant(player, look)
    player:addOutfitAddon(look, 1)
    return player:hasOutfit(look, 1)
end
-- Native removeItemOfType preflights each type; the Lua NPC callback is
-- synchronous. Snapshot all counts and compensate any exact deficit, including
-- a partially failing type, via inventory-only addItemExact (no floor fallback).
-- This restores stock item quantities, not arbitrary custom item attributes.
local function refund(player, before)
    for i = #materials, 1, -1 do
        local id = materials[i][1]
        local delta = before[id] - player:getItemCount(id)
        assert(delta >= 0, 'Lynda: unexpected material gain')
        if delta > 0 then
            assert(player:addItemExact(id, delta), 'Lynda: material rollback failed')
        end
        assert(player:getItemCount(id) == before[id], 'Lynda: material count rollback failed')
    end
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local answer = message:lower():match("^%s*(.-)%s*$")
    if msgcontains(message, 'summoner wand') then
        -- The original yes handler is undefined. Do not fabricate progression.
        pending[cid] = nil
        npcHandler:say('I cannot grant the summoner wand.', cid)
        return true
    end
    if msgcontains(message, 'mage wand') or msgcontains(message, 'addon') then
        pending[cid] = true
        npcHandler:say('To get mage wand you need give me ' .. requirements, cid)
        return true
    end
    if not pending[cid] then return false end
    pending[cid] = nil
    if answer == 'no' then
        npcHandler:say('Alright then. Come back when you got all neccessary items.', cid)
        return true
    end
    if answer ~= 'yes' then return true end
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.', cid)
        return true
    end
    local female = player:getSex() == 0
    local look = female and 138 or 130
    local mark = player:getStorageValue(claimed)
    if player:hasOutfit(130, 1) or player:hasOutfit(138, 1) then
        npcHandler:say("It seems you already have this addon, don't you try to mock me son!", cid)
        return true
    end
    -- Exact observed historical defect: female donor granted Summoner 141
    -- and wrote Mage receipt 22663=1. Repair on confirmed request, no debit;
    -- preserve her existing Summoner bit. Ambiguous legacy marks are denied.
    if mark ~= -1 then
        if mark == 1 and female and player:hasOutfit(141, 1) and player:canWearOutfit(look, 0) then
            if grant(player, look) then
                npcHandler:say('Ah, right! You want a wand! Here you go.', cid)
                player:getPosition():sendMagicEffect(13)
            end
        else
            npcHandler:say("It seems you already have this addon, don't you try to mock me son!", cid)
        end
        return true
    end
    local before = {}
    if not player:canWearOutfit(look, 0) then
        npcHandler:say('You do not have the outfit.', cid)
        return true
    end
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        before[id] = player:getItemCount(id)
        if before[id] < amount then
            npcHandler:say('You do not have all the required items.', cid)
            return true
        end
    end
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        if not player:removeItem(id, amount) or player:getItemCount(id) ~= before[id] - amount then
            refund(player, before)
            npcHandler:say('You do not have all the required items.', cid)
            return true
        end
    end
    if not grant(player, look) then
        refund(player, before)
        npcHandler:say('The addon could not be granted. Your items were returned.', cid)
        return true
    end
    player:setStorageValue(claimed, 1)
    npcHandler:say('Ah, right! You want a wand! Here you go.', cid)
    player:getPosition():sendMagicEffect(13)
    return true
end
npcHandler:setCallback(CALLBACK_GREET, reset)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onMessage)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

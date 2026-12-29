local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local pending = {}
local bit, claimed = @BIT@, @KEY@ -- separate canonical donor receipts
local legacy = @MATERIALS@
local materials = {}
for i, row in ipairs(legacy) do materials[i] = {Angelion18.client(row[1]), row[2]} end
local function reset(cid) pending[cid] = nil; return true end
function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
local function refund(player, before)
    for i = #materials, 1, -1 do
        local id = materials[i][1]
        local deficit = before[id] - player:getItemCount(id)
        assert(deficit >= 0, 'Oriental addon: unexpected material gain')
        if deficit > 0 then
            assert(player:addItemExact(id, deficit), 'Oriental addon: material rollback failed')
        end
        assert(player:getItemCount(id) == before[id], 'Oriental addon: material count rollback failed')
    end
end
local function grant(player, cid)
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.', cid)
        return
    end
    local look = player:getSex() == 1 and 146 or 150
    -- The second donor's undefined key could leave a paid native addon bit
    -- without a receipt. Never charge again, do not invent a legacy receipt.
    if player:getStorageValue(claimed) ~= -1 or player:hasOutfit(146, bit) or player:hasOutfit(150, bit) then
        npcHandler:say("It seems you already have this addon, don't you try to mock me son!", cid)
        return
    end
    if not player:canWearOutfit(look, 0) then return end
    local before = {}
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        before[id] = player:getItemCount(id)
        if before[id] < amount then
            npcHandler:say('You do not have all the required items.', cid)
            return
        end
    end
    -- Native per-type removal is synchronous; compensate any exact deficit
    -- through inventory-only API, including a partially failed type.
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        if not player:removeItem(id, amount) or player:getItemCount(id) ~= before[id] - amount then
            refund(player, before)
            return
        end
    end
    player:addOutfitAddon(look, bit)
    if not player:hasOutfit(look, bit) then refund(player, before); return end
    player:setStorageValue(claimed, 1)
    npcHandler:say('@SUCCESS@', cid)
    player:getPosition():sendMagicEffect(13)
end
-- Cancel a pending addon before normal native shop/keyword handling, except
-- exact yes/no from that same focused in-range actor. No stale trade replies.
local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    if not pending[cid] then return true end
    pending[cid] = nil
    local answer = message:lower():match("^%s*(.-)%s*$")
    if answer == 'yes' or answer == 'no' then
        local player = Player(cid)
        if not player or not player:isPlayer() then return false end
        if answer == 'yes' then grant(player, cid)
        else npcHandler:say('Alright then. Come back when you got all neccessary items.', cid) end
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    return true
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    if msgcontains(message, '@KEYWORD@') or msgcontains(message, 'addon') then
        keywordHandler:reset(cid) -- actor's prior native shop keyword only
        pending[cid] = true
        npcHandler:say(msgcontains(message, '@KEYWORD@') and '@PROMPT1@' or '@PROMPT2@', cid)
        return true
    end
    return false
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

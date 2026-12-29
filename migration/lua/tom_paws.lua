local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local pending = {}
local status = 12004 -- donor Druid paws receipt; 12005 is unused
local materials = {{Angelion18.client(5896),50},{Angelion18.client(5897),50}}
local function reset(cid) pending[cid] = nil; return true end
function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
local function normalized(message) return message:lower():match("^%s*(.-)%s*$") end
local function owned(player)
    return player:getStorageValue(status) > 0 or player:hasOutfit(144, 1) or player:hasOutfit(148, 1)
end
local function refund(player, before)
    for i = #materials, 1, -1 do
        local id = materials[i][1]
        local deficit = before[id] - player:getItemCount(id)
        assert(deficit >= 0, 'Tom paws: unexpected material gain')
        if deficit > 0 then assert(player:addItemExact(id, deficit), 'Tom paws: material rollback failed') end
        assert(player:getItemCount(id) == before[id], 'Tom paws: material count rollback failed')
    end
end
local function grant(player, cid)
    if owned(player) then return end
    local look = player:getSex() == 1 and 144 or 148
    -- Donor does not require premium to earn the bit. The stock Druid base
    -- is unlocked; native canWear separately enforces premium for wearing it.
    if not player:hasOutfit(look, 0) then return end
    local before = {}
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        before[id] = player:getItemCount(id)
        if before[id] < amount then return end
    end
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        if not player:removeItem(id, amount) or player:getItemCount(id) ~= before[id] - amount then
            refund(player, before)
            return
        end
    end
    player:addOutfitAddon(look, 1)
    if not player:hasOutfit(look, 1) then refund(player, before); return end
    player:setStorageValue(status, 3)
    npcHandler:say('Excellent! Like promised, here are your bear paws.', cid)
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
end
-- Native NPC handler dispatches shop keywords before default callback, and
-- its literal "bear paw" sell keyword also matches "bear paws". Intercept
-- only exact quest plural after the player's explicit addon request, and
-- exact confirmation while that player has a pending quest. Every other
-- message returns to normal shop/focus processing (including singular sales).
local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    local player = Player(cid)
    if not player or not player:isPlayer() then return true end
    local answer = normalized(message)
    local topic = pending[cid]
    if topic == 1 and answer == 'bear paws' and not owned(player) then
        keywordHandler:reset(cid) -- only this actor's old shop keyword node
        pending[cid] = 3
        npcHandler:say('Have you brought 50 bear paws and 50 wolf paws?', cid)
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    if topic then
        pending[cid] = nil
        if topic == 3 and (answer == 'yes' or answer == 'no') then
            if answer == 'yes' then grant(player, cid) end
            npcHandler.talkStart[cid] = os.time()
            return false
        end
    end
    return true
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    if msgcontains(message, 'addon') then
        pending[cid] = nil
        keywordHandler:reset(cid)
        if owned(player) then
            npcHandler:say('You already have this addon.', cid)
        else
            pending[cid] = 1
            npcHandler:say('Would you like to wear bear paws like I do? No problem, just bring me 50 bear paws and 50 wolf paws and I\'ll fit them on.', cid)
        end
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

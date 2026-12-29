local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local questKey = 64113
local banana, shield = Angelion18.client(2676), Angelion18.client(2526)
local pending = {}

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

local function reset(cid) pending[cid] = nil; return true end
local function normalized(message) return message:lower():match("^%s*(.-)%s*$") end
local function confirm(player, cid)
    if player:getStorageValue(questKey) ~= -1 then
        npcHandler:say("You already gave me a banana.", cid)
        return
    end
    if player:getItemCount(banana) < 1 then
        npcHandler:say("You don't have a banana with you.", cid)
        return
    end
    -- Inventory-only native exchange: no quest receipt or floor fallback
    -- before the complete transaction succeeds. Retains original item IDs.
    if not player:exchangeItemsExact(banana, 1, shield, 1) then
        npcHandler:say("Make room for your shield first.", cid)
        return
    end
    player:setStorageValue(questKey, 1)
    npcHandler:say("A banana! Great. Here, take this shield, I don't need it anyway.", cid)
end
local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    if not pending[cid] then return true end
    pending[cid] = nil
    local answer = normalized(message)
    if answer == 'yes' or answer == 'no' then
        local player = Player(cid)
        if not player or not player:isPlayer() then return false end
        if answer == 'yes' then confirm(player, cid)
        else npcHandler:say("Alright then.", cid) end
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    -- Clear stale quest consent and return unrelated native shop messages.
    return true
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local word = normalized(message)
    if msgcontains(message, 'banana') then
        if player:getStorageValue(questKey) ~= -1 then
            npcHandler:say("You already gave me a banana.", cid)
        else
            keywordHandler:reset(cid)
            pending[cid] = true
            npcHandler:say("Have you found a banana for me?", cid)
        end
        return true
    elseif word == 'yes' and player:getStorageValue(questKey) ~= -1 then
        npcHandler:say("You already gave me a banana.", cid)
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

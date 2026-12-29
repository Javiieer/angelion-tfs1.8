local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local pan, potion = Angelion18.client(2563), Angelion18.client(8704)
local pending = {}

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

local function clear(cid) pending[cid] = nil; return true end
local function exchange(player, cid)
    if player:getItemCount(pan) < 1 then
        npcHandler:say("$&*@!", cid)
    elseif not player:exchangeItemsExact(pan, 1, potion, 1) then
        npcHandler:say("Make room for the potion first. Keep your pan for now.", cid)
    else
        npcHandler:say("A pan! At last! Take this in case you eat something my cousin has cooked.", cid)
    end
end

local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then
        pending[cid] = nil; return true
    end
    if not pending[cid] then return true end
    pending[cid] = nil
    local player = Player(cid)
    if not player or not player:isPlayer() then return true end
    local text = message:lower():match('^%s*(.-)%s*$')
    if text == 'yes' then
        exchange(player, cid)
    elseif text == 'no' then
        npcHandler:say("$&*@!", cid)
    else
        -- Preserve ordinary XML lore and food commerce; stale barter topic is cleared.
        return true
    end
    npcHandler.talkStart[cid] = os.time()
    return false
end

local function creatureSayCallback(cid, _, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    if msgcontains(msg, 'pan') then
        pending[cid] = true
        keywordHandler:reset(cid)
        npcHandler:say("Have you found a pan for me?", cid)
    else
        npcHandler:say("$&*@!", cid)
    end
    return true
end

npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

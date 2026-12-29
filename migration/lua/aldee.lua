local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local axe, pick = Angelion18.client(2559), Angelion18.client(2553)
local pending = {}

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

local function clear(cid) pending[cid] = nil; return true end
local function exchange(player, cid)
    if player:getItemCount(axe) < 1 then
        npcHandler:say("Come back when you have a small axe and want to trade.", cid)
    elseif not player:exchangeItemsExact(axe, 1, pick, 1) then
        npcHandler:say("Make room for your pickaxe first.", cid)
    else
        npcHandler:say("Splendid! Here take your pickaxe.", cid)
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
        npcHandler:say("Come back when you have a small axe and want to trade.", cid)
    else
        -- Ordinary XML shop and other dialogue still dispatch normally.
        return true
    end
    npcHandler.talkStart[cid] = os.time()
    return false
end

local function creatureSayCallback(cid, _, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    if msgcontains(msg, 'pick') then
        pending[cid] = true
        keywordHandler:reset(cid)
        npcHandler:say("Picks are hard to come by. I trade them only for high quality small axes. Do you want to trade?", cid)
    else
        npcHandler:say("Come back when you have a small axe and want to trade.", cid)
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

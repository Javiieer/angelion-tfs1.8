local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local crystal = Angelion18.client(2177)
local active, inactive = Angelion18.client(2205), Angelion18.client(2168)
local pending = {}

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|.")

local function reset(cid) pending[cid] = nil; return true end
local function totalRings(player)
    return player:getItemCount(active) + player:getItemCount(inactive)
end
local function exchange(player, cid)
    local before = player:getItemCount(crystal)
    if before < 1 then npcHandler:say('You do not have the item I need!', cid); return end
    -- Native free capacity clips overweight and exactly full to zero.
    -- Original inventory must be restorable before removing the crystal.
    if player:getFreeCapacity() <= 0 then
        local weight = 0
        for slot = 1, 10 do
            local item = player:getSlotItem(slot)
            if item then weight = weight + item:getWeight() end
        end
        if weight > player:getCapacity() then
            npcHandler:say('Make room for your life ring first.', cid); return
        end
    end
    local rings = totalRings(player)
    local function rollbackCrystal()
        local missing = before - player:getItemCount(crystal)
        assert(missing >= 0 and missing <= 1, 'Chester: unexpected crystal count')
        if missing > 0 then assert(player:addItemExact(crystal, missing), 'Chester: crystal restoration failed') end
        assert(player:getItemCount(crystal) == before, 'Chester: crystal restoration count failed')
    end
    if not player:removeItem(crystal, 1) or player:getItemCount(crystal) ~= before - 1 then
        rollbackCrystal()
        npcHandler:say('You do not have the item I need!', cid); return
    end
    -- CreateItem normalizes active magic rings to their inactive form; the
    -- native equip event converts it back when placed in the ring slot.
    -- Exact single-ID batch addition cannot journal that transformation.
    -- One native inventory-only add, with exact combined ownership delta.
    local reward = player:addItem(active, 1, false)
    local received = totalRings(player) - rings
    if received == 0 then
        rollbackCrystal()
        npcHandler:say('Make room for your life ring first.', cid); return
    end
    assert(reward and reward:isItem() and (reward:getId() == active or reward:getId() == inactive)
        and received == 1 and player:getItemCount(crystal) == before - 1,
        'Chester: unexpected exchange count')
    npcHandler:say('Here you go.', cid)
end

local function requestTrade(cid)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    pending[cid] = true
    keywordHandler:reset(cid)
    npcHandler:say('Do u want to trade your life crystal for a life ring?', cid)
    return true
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
        npcHandler:say('Ok then.', cid)
    else
        return true
    end
    npcHandler.talkStart[cid] = os.time()
    return false
end
keywordHandler:addKeyword({'life crystal'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "You really got one? I need them to stay alive. If you want to trade one for a life ring say trade."})
keywordHandler:addKeyword({'trade'}, requestTrade, {npcHandler = npcHandler, onlyFocus = true})
npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_GREET, reset)
npcHandler:setCallback(CALLBACK_FAREWELL, reset)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

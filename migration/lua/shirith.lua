local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local gold, platinum, crystal = Angelion18.client(2148), Angelion18.client(2152), Angelion18.client(2160)
local keyId, keyAid, price = Angelion18.client(2088), 3033, 50
local coins = {gold, platinum, crystal}
local pending = {}

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

local function reset(cid) pending[cid] = nil; return true end
local function purchase(player, cid)
    local before = {}
    for _, id in ipairs(coins) do before[id] = player:getItemCount(id) end
    local money = before[gold] + 100 * before[platinum] + 10000 * before[crystal]
    if money < price then npcHandler:say('You do not have enough gold.', cid); return end
    -- At zero free capacity distinguish true exact-full from already overweight.
    -- The original carried denominations must be restorable before any debit.
    if player:getFreeCapacity() <= 0 then
        local weight = 0
        for slot = 1, 10 do
            local item = player:getSlotItem(slot)
            if item then weight = weight + item:getWeight() end
        end
        if weight > player:getCapacity() then
            npcHandler:say('Make room for your key and any change first.', cid); return
        end
    end
    local beforeKeys = player:getItemCount(keyId)
    local key = Game.createItem(keyId, 1)
    if not key then return end
    if not key:setActionId(keyAid) or key:getActionId() ~= keyAid then return end
    local take, change = {}, {}
    -- Preserve original 50 gp carried price and normal denomination change,
    -- but make change in inventory only, never native addMoney floor fallback.
    take[gold] = math.min(price, before[gold])
    take[platinum], take[crystal] = 0, 0
    local left = price - take[gold]
    local changeValue = 0
    if left > 0 then
        if before[platinum] > 0 then
            take[platinum], changeValue = 1, 100 - left
        else
            take[crystal], changeValue = 1, 10000 - left
        end
    end
    change[platinum], change[gold], change[crystal] = math.floor(changeValue / 100), changeValue % 100, 0
    local function rollback()
        -- Only the synchronous purchase deltas, never an existing key.
        -- Remove newly issued change before restoring the original payment.
        for _, id in ipairs(coins) do
            local excess = player:getItemCount(id) - before[id]
            if excess > 0 then assert(player:removeItem(id, excess), 'Shirith: change rollback failed') end
        end
        for _, id in ipairs(coins) do
            local missing = before[id] - player:getItemCount(id)
            if missing > 0 then assert(player:addItemExact(id, missing), 'Shirith: payment rollback failed') end
            assert(player:getItemCount(id) == before[id], 'Shirith: currency rollback count failed')
        end
        assert(player:getItemCount(keyId) == beforeKeys, 'Shirith: unexpected key count after rollback')
    end
    local function abort()
        -- VirtualCylinder rejects remove(); an unattached Game.createItem is
        -- reclaimed by ScriptEnvironment::resetEnv. Remove only this exact
        -- newly attached object if native ownership actually increased.
        if player:getItemCount(keyId) > beforeKeys then
            assert(key:remove(), 'Shirith: cleanup of purchased key failed')
        end
        rollback()
        npcHandler:say('Make room for your key and any change first.', cid)
    end
    for _, id in ipairs(coins) do
        if take[id] > 0 and (not player:removeItem(id, take[id]) or player:getItemCount(id) ~= before[id] - take[id]) then
            abort(); return
        end
    end
    for _, id in ipairs(coins) do
        if change[id] > 0 and not player:addItemExact(id, change[id]) then abort(); return end
        if player:getItemCount(id) ~= before[id] - take[id] + change[id] then abort(); return end
    end
    if player:addItemEx(key, false) ~= RETURNVALUE_NOERROR then abort(); return end
    if key:getActionId() ~= keyAid or player:getItemCount(keyId) ~= beforeKeys + 1 then abort(); return end
    npcHandler:say('Here it is.', cid)
end

local function requestKey(cid)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    pending[cid] = true
    keywordHandler:reset(cid)
    npcHandler:say('I would sell you a key for 50 gold, ok?', cid)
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
        purchase(player, cid)
    elseif text == 'no' then
        npcHandler:say('Ok, then not.', cid)
    else
        return true
    end
    npcHandler.talkStart[cid] = os.time()
    return false
end

keywordHandler:addKeyword({'key'}, requestKey, {npcHandler = npcHandler, onlyFocus = true})
npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_GREET, reset)
npcHandler:setCallback(CALLBACK_FAREWELL, reset)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

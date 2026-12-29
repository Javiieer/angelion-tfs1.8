local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local questKey = 98238
local lance, steel, knife = Angelion18.client(2425), Angelion18.client(5889), Angelion18.client(5908)
local pending = {}
function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end
local function reset(cid) pending[cid] = nil; return true end
local function normalized(message) return message:lower():match("^%s*(.-)%s*$") end

local function trade(player, cid)
    if player:getStorageValue(questKey) ~= 1 then return end
    local beforeLance, beforeSteel, beforeKnife = player:getItemCount(lance), player:getItemCount(steel), player:getItemCount(knife)
    if beforeLance < 1 or beforeSteel < 1 then
        npcHandler:say("You don't have the neccesary items.", cid)
        return
    end
    -- Free capacity is clamped to zero for both exactly-full and overweight
    -- inventory. Only proceed in the zero case when native slot weights
    -- prove the actor's current carried weight equals positive capacity;
    -- compensation must fit the original inventory. Stock containers'
    -- getWeight includes contents; do not assume unsupported weight discounts.
    if player:getFreeCapacity() <= 0 then
        local carried = 0
        for slot = 1, 10 do
            local item = player:getSlotItem(slot)
            if item then carried = carried + item:getWeight() end
        end
        if player:getCapacity() <= 0 or carried ~= player:getCapacity() then
            npcHandler:say('Make room for your obsidian knife first.', cid)
            return
        end
    end
    local function restoreSteel()
        local missing = beforeSteel - player:getItemCount(steel)
        assert(missing >= 0, 'Uzgod: unexpected steel gain')
        if missing > 0 then assert(player:addItemExact(steel, missing), 'Uzgod: steel rollback failed') end
        assert(player:getItemCount(steel) == beforeSteel, 'Uzgod: steel rollback count mismatch')
    end
    -- Check both inputs before any debit. Remove the ordinary stackable
    -- material first; let the native inventory-only exact exchange preserve
    -- the lance itself on failure (including its item attributes).
    if not player:removeItem(steel, 1) or player:getItemCount(steel) ~= beforeSteel - 1 then
        restoreSteel()
        return
    end
    if not player:exchangeItemsExact(lance, 1, knife, 1) then
        restoreSteel()
        assert(player:getItemCount(lance) == beforeLance and player:getItemCount(knife) == beforeKnife,
            'Uzgod: native exchange rollback count mismatch')
        npcHandler:say('Make room for your obsidian knife first.', cid)
        return
    end
    assert(player:getItemCount(lance) == beforeLance - 1 and player:getItemCount(steel) == beforeSteel - 1 and
        player:getItemCount(knife) == beforeKnife + 1, 'Uzgod: native exchange count mismatch')
    player:setStorageValue(questKey, 2)
    npcHandler:say('Here you have it.', cid)
end
local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    if not pending[cid] then return true end
    pending[cid] = nil
    local answer = normalized(message)
    if answer == 'yes' or answer == 'no' then
        local player = Player(cid)
        if not player or not player:isPlayer() then return false end
        if answer == 'yes' then trade(player, cid)
        else npcHandler:say('Then not.', cid) end
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    return true
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    -- Preserve both original request phrases and their two-step dialogue.
    if not (msgcontains(message, 'piece of draconian steel') or msgcontains(message, 'obsidian knife')) then return false end
    local stage = player:getStorageValue(questKey)
    if stage < 1 then
        npcHandler:say('You bringing me draconian steel and obsidian lance in exchange for obsidian knife?', cid)
        player:setStorageValue(questKey, 1)
    elseif stage == 1 then
        keywordHandler:reset(cid)
        pending[cid] = true
        npcHandler:say('Did you bring me the draconian steel and obsidian lance in exchange for obsidian knife?', cid)
    elseif stage == 2 then
        npcHandler:say('Sorry no more trade with you.', cid)
    end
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

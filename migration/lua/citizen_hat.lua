local _ENV = Angelion18.environment()
local npcHandler = NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npcHandler)
local pending = {}
local status = 12002 -- shared donor journal; 12003 never written
local materials = {{Angelion18.client(5890),100},{Angelion18.client(5902),50},{Angelion18.client(2480),1}}
local function reset(cid) pending[cid] = nil; return true end
function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
local function refund(player, before)
    for i = #materials, 1, -1 do
        local id = materials[i][1]
        local deficit = before[id] - player:getItemCount(id)
        assert(deficit >= 0, 'Citizen hat: unexpected material gain')
        if deficit > 0 then
            assert(player:addItemExact(id, deficit), 'Citizen hat: material rollback failed')
        end
        assert(player:getItemCount(id) == before[id], 'Citizen hat: material count rollback failed')
    end
end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local answer = message:lower():match("^%s*(.-)%s*$")
    local stage = player:getStorageValue(status)
    local owned = player:hasOutfit(128, 2) or player:hasOutfit(136, 2)
    if msgcontains(message, 'addon') or msgcontains(message, 'hat') then
        pending[cid] = nil
        if owned or stage == 3 then
            npcHandler:say('You already have this addon.', cid)
        elseif msgcontains(message, 'addon') and stage <= 0 then
            pending[cid] = 1
            npcHandler:say('@OPENING@', cid)
        elseif msgcontains(message, 'hat') and stage == 1 then
            pending[cid] = 3
            npcHandler:say('Oh, you\'re back already? Did you bring a legion helmet, 100 chicken feathers and 50 honeycombs?', cid)
        else
            return false
        end
        return true
    end
    local topic = pending[cid]
    if not topic then return false end
    pending[cid] = nil -- stale answers cannot accept or debit, even across focus
    if answer ~= 'yes' then return answer == 'no' end
    if owned or stage == 3 then return true end
    if topic == 1 and stage <= 0 then
        player:setStorageValue(status, 1)
        npcHandler:say('Okay, here we go, listen closely! I need a few things... a basic hat of course, maybe a legion helmet would do. Then about 100 chicken feathers... and 50 honeycombs as glue. That\'s it, come back to me once you gathered it!', cid)
        return true
    end
    if topic ~= 3 or stage ~= 1 then return true end
    -- Citizen is a free stock base outfit; the donor has no premium gate.
    local look = player:getSex() == 1 and 128 or 136
    if not player:canWearOutfit(look, 0) then return true end
    local before = {}
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        before[id] = player:getItemCount(id)
        if before[id] < amount then return true end
    end
    -- Native removeItemOfType checks each type synchronously. Restore exact
    -- stock quantities via inventory only if a failure or wrong delta occurs.
    for _, row in ipairs(materials) do
        local id, amount = row[1], row[2]
        if not player:removeItem(id, amount) or player:getItemCount(id) ~= before[id] - amount then
            refund(player, before)
            return true
        end
    end
    player:addOutfitAddon(look, 2)
    if not player:hasOutfit(look, 2) then
        refund(player, before)
        return true
    end
    player:setStorageValue(status, 3)
    npcHandler:say('Great job! That must have taken a lot of work. Okay, you put it like this... then glue like this... here!', cid)
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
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

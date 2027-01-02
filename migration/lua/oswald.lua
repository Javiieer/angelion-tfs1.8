local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

-- Invitation only. Numeric keys exactly match Crystal's historic hash.
local questline, mission03, invitationId = 1279985507, 1492493520, 7933
local PRICE = 1000
-- Exact current items.xml currency worth: four denominations. Ledger avoids
-- engine removeMoney change-to-ground path, uses verified inventory-only addItemExact.
local coins = {{3031,1},{3035,100},{3043,10000},{32724,1000000}}
local pending = {}
local function clear(cid) pending[cid] = nil return true end
local function pay(player)
    if player:isPersistenceQuarantined() then return false end
    local before, debit, change = {}, {}, {}
    local total = 0
    local bank = player:getBankBalance()
    for _,row in ipairs(coins) do
        local id,worth = row[1],row[2]
        before[id] = player:getItemCount(id)
        total = total + before[id]*worth
    end
    if total ~= player:getMoney() then return false end
    local cash = math.min(total, PRICE)
    local bankDebit = PRICE - cash
    if bank < bankDebit then return false,"You don't have enough money." end
    -- Ascending denominations, cash-first; overpay at most one larger coin.
    local left = cash
    for _,row in ipairs(coins) do
        local id,worth = row[1],row[2]
        local take = left > 0 and math.min(before[id], (left+worth-1)//worth) or 0
        debit[id] = take
        left = left-take*worth
    end
    if left>0 then return false end
    local refund = -left
    for i=#coins,1,-1 do
        local id,worth=coins[i][1],coins[i][2]
        change[id]=refund//worth
        refund=refund%worth
    end
    if refund~=0 then return false end

    local invitationBefore = player:getItemCount(invitationId)
    local invitation=player:addItem(invitationId,1,false)
    if not invitation then return false,"You don't have enough room to carry the invitation." end
    local function quarantine()
        if not player:isPersistenceQuarantined() then player:quarantinePersistence("oswald-invitation-rollback") end
        return false
    end
    local function rollback()
        -- If exact engine add quarantined an indeterminate rollback, don't mutate again.
        if player:isPersistenceQuarantined() then return false end
        if not invitation:remove() or player:getItemCount(invitationId)~=invitationBefore then return quarantine() end
        player:setStorageValue(mission03,1)
        player:setBankBalance(bank)
        if player:getStorageValue(mission03)~=1 or player:getBankBalance()~=bank then return quarantine() end
        for _,row in ipairs(coins) do
            local id=row[1]
            local excess=player:getItemCount(id)-before[id]
            if excess>0 and (not player:removeItem(id,excess) or player:getItemCount(id)~=before[id]) then return quarantine() end
        end
        for i=#coins,1,-1 do
            local id=coins[i][1]
            local deficit=before[id]-player:getItemCount(id)
            if deficit>0 and (not player:addItemExact(id,deficit) or player:getItemCount(id)~=before[id]) then return quarantine() end
        end
        if player:getMoney()~=total then return quarantine() end
        return false
    end
    if player:getItemCount(invitationId)~=invitationBefore+1 then return rollback() end
    for _,row in ipairs(coins) do
        local id=row[1]
        if debit[id]>0 and (not player:removeItem(id,debit[id]) or player:getItemCount(id)~=before[id]-debit[id]) then return rollback() end
    end
    for i=#coins,1,-1 do
        local id=coins[i][1]
        if change[id]>0 and (not player:addItemExact(id,change[id]) or player:getItemCount(id)~=before[id]-debit[id]+change[id]) then
            rollback()
            return false,"You don't have enough room to carry the invitation and change."
        end
    end
    if player:getMoney()~=total-cash then return rollback() end
    if bankDebit>0 then
        player:setBankBalance(bank-bankDebit)
        if player:getBankBalance()~=bank-bankDebit then return rollback() end
    end
    player:setStorageValue(mission03,2)
    if player:getStorageValue(mission03)~=2 then return rollback() end
    return true
end
local function talk(cid,type,msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then clear(cid) return false end
    local player=Player(cid)
    if not player then clear(cid) return false end
    local word=string.lower(msg):match("^%s*(.-)%s*$")
    local topic=pending[cid]
    clear(cid)
    if player:getStorageValue(questline)~=3 or player:getStorageValue(mission03)~=1 then return true end
    if word=="invitation" then
        npcHandler:say("What? So why in the world should I give you an invitation? It's not as if you were someone important, are you?",cid)
        pending[cid]=1
    elseif word=="gold" and topic==1 then
        npcHandler:say("Not that I am bribeable but I doubt that you own 1000 gold pieces. Or do you?",cid)
        pending[cid]=2
    elseif word=="yes" and (topic==1 or topic==2) then
        npcHandler:say("Well, rich and generous people are always welcome in the palace.If you donate 1000 gold to a fund I oversee, I'll give you an invitation, ok?",cid)
        pending[cid]=3
    elseif word=="yes" and topic==3 then
        local ok,message=pay(player)
        if ok then npcHandler:say("Excellent! Here is your invitation!",cid)
        elseif message then npcHandler:say(message,cid) end
    end
    return true
end
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT,talk)
npcHandler:setCallback(CALLBACK_GREET,clear)
npcHandler:setCallback(CALLBACK_FAREWELL,clear)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR,clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS,clear)
npcHandler:setCallback(CALLBACK_PLAYER_CLOSECHANNEL,clear)

npcHandler:addModule(FocusModule:new())
function onPlayerCloseChannel(creature) npcHandler:onPlayerCloseChannel(creature) end
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink
_G.onPlayerCloseChannel = onPlayerCloseChannel

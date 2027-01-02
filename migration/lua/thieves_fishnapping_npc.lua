-- Standalone XML NPC body for Herbert, Carina and Chantalle, one scope per NPC.
-- Source: data/npc/crystalserver/shops/mixed/{herbert,carina,chantalle}.lua.
local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
function onPlayerCloseChannel(creature) npcHandler:onPlayerCloseChannel(creature) end

local questline, mission = 1279985507, 1492493523
local letter, necklace, key = 7940, 7939, 7934
local pending = {}
local function clear(cid)
    pending[cid] = nil
    return true
end
local function quarantine(p)
    if not p:isPersistenceQuarantined() then p:quarantinePersistence("thieves-m6-rollback") end
    return false
end

-- As in Oswald, pay with carried currency first. Make change only in inventory.
-- Delivery or exchange is the last operation. The exact engine API restores
-- the original letter (including attributes) on a failed exchange.
local coins = {{3031,1},{3035,100},{3043,10000},{32724,1000000}}
local function purchase(p, price, reward, needsLetter)
    local before, debit, change = {}, {}, {}
    local bank, total = p:getBankBalance(), 0
    for _,row in ipairs(coins) do
        local id, worth = row[1], row[2]
        before[id] = p:getItemCount(id)
        total = total + before[id] * worth
    end
    if total ~= p:getMoney() then return false end
    local cash = math.min(total, price)
    local bankDebit = price - cash
    if bank < bankDebit then return false, "You don't have enough money." end
    local left = cash
    for _,row in ipairs(coins) do
        local id, worth = row[1], row[2]
        debit[id] = left > 0 and math.min(before[id], (left + worth - 1) // worth) or 0
        left = left - debit[id] * worth
    end
    if left > 0 then return false end
    local refund = -left
    for i = #coins, 1, -1 do
        local id, worth = coins[i][1], coins[i][2]
        change[id], refund = refund // worth, refund % worth
    end
    if refund ~= 0 then return false end
    local function rollback()
        if p:isPersistenceQuarantined() then return false end
        if p:getBankBalance() ~= bank then p:setBankBalance(bank) end
        if p:getBankBalance() ~= bank then return quarantine(p) end
        for _,row in ipairs(coins) do
            local id = row[1]
            local extra = p:getItemCount(id) - before[id]
            if extra > 0 and (not p:removeItem(id, extra) or p:getItemCount(id) ~= before[id]) then
                return quarantine(p)
            end
        end
        for i = #coins, 1, -1 do
            local id = coins[i][1]
            local missing = before[id] - p:getItemCount(id)
            if missing > 0 and (not p:addItemExact(id, missing) or p:getItemCount(id) ~= before[id]) then
                return quarantine(p)
            end
        end
        if p:getMoney() ~= total then return quarantine(p) end
        return false, "The trade failed. Make sure you have room for the item and change."
    end
    for _,row in ipairs(coins) do
        local id = row[1]
        if debit[id] > 0 and (not p:removeItem(id, debit[id]) or p:getItemCount(id) ~= before[id] - debit[id]) then
            return rollback()
        end
    end
    for i = #coins, 1, -1 do
        local id = coins[i][1]
        if change[id] > 0 and (not p:addItemExact(id, change[id]) or p:getItemCount(id) ~= before[id] - debit[id] + change[id]) then
            return rollback()
        end
    end
    if p:getMoney() ~= total - cash then return rollback() end
    if bankDebit > 0 then
        p:setBankBalance(bank - bankDebit)
        if p:getBankBalance() ~= bank - bankDebit then return rollback() end
    end
    if needsLetter then
        if not p:exchangeItemsExact(letter, 1, reward, 1) then return rollback() end
    elseif not p:addItemExact(reward, 1) then
        return rollback()
    end
    return true
end

local function issueKey(p)
    -- Only the documented necklace route. No inference from a hat or sex.
    if p:getItemCount(necklace) < 1 then return false end
    local existing = p:getItemCount(key) > 0
    if not existing and not p:exchangeItemsExact(necklace, 1, key, 1) then return false end
    p:setStorageValue(mission, 2)
    if p:getStorageValue(mission) == 2 then return true end
    if not existing and not p:isPersistenceQuarantined() and not p:exchangeItemsExact(key, 1, necklace, 1) then
        return quarantine(p)
    end
    return false
end

-- Herbert's XML shop also sells an ordinary "letter". Route only the exact
-- quest words ahead of the shop. Explicit "buy letter" still reaches the shop.
local function predispatch(cid, _, message)
    local topic = pending[cid]
    clear(cid)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    local p, npc = Player(cid), Npc()
    if not p or not npc then return true end
    local role = npc:getName()
    local word = message:lower():match("^%s*(.-)%s*$")
    local active = p:getStorageValue(questline) == 6 and p:getStorageValue(mission) == 1
    local function answer(text, nextTopic)
        -- ShopModule also registers a root "yes". Resetting the keyword
        -- node alone leaves a previous quote live for this player and NPC.
        if shop_npcuid[cid] == getNpcCid() then shop_npcuid[cid] = 0 end
        keywordHandler:reset(cid)
        pending[cid] = nextTopic
        npcHandler.talkStart[cid] = os.time()
        if text then npcHandler:say(text, cid) end
        return false
    end
    if not active or p:isPersistenceQuarantined() then
        if topic and word == "yes" then return answer() end
        return true
    end
    if role == "Herbert" then
        if word == "letter" then
            -- A repeated quest conversation must not confirm an ordinary letter.
            if p:getItemCount(letter) > 0 then return answer() end
            return answer("Well it's a simple letter from Venore for Chantalle. But I can't give it to you. The trust in a postman is of more value than {gold}, you know?", "gold")
        elseif topic == "gold" and word == "gold" and p:getItemCount(letter) == 0 then
            return answer("Uh, about how much gold are we talking here? About 1000?", "letter")
        elseif topic == "letter" and word == "yes" then
            if p:getItemCount(letter) > 0 then return answer() end
            local ok, reason = purchase(p, 1000, letter, false)
            if not ok then return answer(reason) end
            return answer("Well, in that case you may deliver that letter to Chantalle. Here it is and now let me count my glittering gold.")
        end
    elseif role == "Carina" then
        if word == "precious necklace" and p:getItemCount(letter) > 0 and p:getItemCount(necklace) == 0 then
            return answer("Oh, so you want to buy that rare and precious necklace for 5000 gold?", "necklace")
        elseif topic == "necklace" and word == "yes" then
            if p:getItemCount(letter) < 1 or p:getItemCount(necklace) > 0 then return answer() end
            local ok, reason = purchase(p, 5000, necklace, true)
            if not ok then return answer(reason) end
            return answer("Here it is. A friend of mine will be quite sad about that sale but business is business.")
        end
    elseif role == "Chantalle" and word == "key" then
        if p:getItemCount(necklace) < 1 then
            return answer("Are you insane?! I'd never misuse the trust placed upon me and hand you Master Loveless' key! I'm not as bribeable as Herbert.")
        end
        if not issueKey(p) then return answer("I couldn't give you the key.") end
        return answer("Oh what a beautiful piece of jewellery! How did you know how much I wanted that? However, you know what I want and I know you want the key to the living room. There's our deal.")
    end
    return true
end

npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
npcHandler:setCallback(CALLBACK_PLAYER_CLOSECHANNEL, clear)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink
_G.onPlayerCloseChannel = onPlayerCloseChannel

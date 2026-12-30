local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end




-- Keep the classic carried-coin sale and its original keyword tree. Plan
-- the same ascending stack-worth deductions as Game::removeMoney, without
-- its floor fallback for change or the purchased key.
local gold, platinum, crystal = Angelion18.client(2148), Angelion18.client(2152), Angelion18.client(2160)
local keyId, keyAid, price = Angelion18.client(2089), 3012, 5000
local coins, worth = {gold, platinum, crystal}, {[gold]=1, [platinum]=100, [crystal]=10000}
local function paymentPlan(player, before)
    local stacks, containers = {}, {}
    local observed = {[gold]=0, [platinum]=0, [crystal]=0}
    local function visit(item)
        if not item then return end
        if item:isContainer() then
            containers[#containers+1] = item
        else
            local id = item:getId()
            if worth[id] then
                local n = item:getCount()
                observed[id] = observed[id] + n
                stacks[#stacks+1] = {id=id, count=n, value=n*worth[id], order=#stacks+1}
            end
        end
    end
    for slot=1,10 do visit(player:getSlotItem(slot)) end
    local i=1
    while i<=#containers do
        local c=containers[i];i=i+1
        for j=0,c:getSize()-1 do visit(c:getItem(j)) end
    end
    for _,id in ipairs(coins) do if observed[id]~=before[id] then return nil end end
    table.sort(stacks,function(a,b)
        if a.value==b.value then return a.order<b.order end
        return a.value<b.value
    end)
    local take, change = {[gold]=0,[platinum]=0,[crystal]=0}, {[gold]=0,[platinum]=0,[crystal]=0}
    local left = price
    for _,stack in ipairs(stacks) do
        local n=math.min(stack.count, math.ceil(left/worth[stack.id]))
        take[stack.id]=take[stack.id]+n
        left=left-n*worth[stack.id]
        if left<=0 then break end
    end
    if left>0 then return nil end
    local changeValue=-left
    change[platinum],change[gold]=math.floor(changeValue/100),changeValue%100
    return take,change
end
function key(cid, message, keywords, parameters, node)
    if not npcHandler:isFocused(cid) then return false end
    local player=Player(cid)
    if not player or not player:isPlayer() then return false end
    local before={}
    for _,id in ipairs(coins) do before[id]=player:getItemCount(id) end
    local money=before[gold]+100*before[platinum]+10000*before[crystal]
    if money<price then
        npcHandler:say('Come back when you have enough money.',cid)
        return
    end
    local function deny()
        npcHandler:say('Make room for your key and any change first.',cid)
    end
    -- Counts are restorable only for an ordinary non-overweight inventory.
    local free=player:getFreeCapacity()
    if free<=0 then
        local weight=0
        for slot=1,10 do local item=player:getSlotItem(slot);if item then weight=weight+item:getWeight() end end
        if weight>player:getCapacity() then deny();return end
    end
    local take,change=paymentPlan(player,before)
    if not take then deny();return end
    -- Exact verified stock coin weights 10 each and copper key weight 100.
    -- Deny known overweight delivery before any payment; native add also
    -- enforces inventory capacity and slots for the remaining cases.
    local paidCount,changeCount=0,0
    for _,id in ipairs(coins) do paidCount=paidCount+take[id];changeCount=changeCount+change[id] end
    if free+10*paidCount<100+10*changeCount then deny();return end
    local beforeKeys=player:getItemCount(keyId)
    local reward=Game.createItem(keyId,1)
    if not reward or not reward:setActionId(keyAid) or reward:getActionId()~=keyAid then return end
    local function rollback()
        -- Stock ordinary currency is fungible. Restore exact per-denomination
        -- counts, not stack placement; never discard an existing tagged key.
        for _,id in ipairs(coins) do
            local excess=player:getItemCount(id)-before[id]
            if excess>0 then assert(player:removeItem(id,excess),'Elathriel: change rollback failed') end
        end
        for _,id in ipairs(coins) do
            local missing=before[id]-player:getItemCount(id)
            if missing>0 then assert(player:addItemExact(id,missing),'Elathriel: payment rollback failed') end
            assert(player:getItemCount(id)==before[id],'Elathriel: currency rollback count failed')
        end
        assert(player:getItemCount(keyId)==beforeKeys,'Elathriel: unexpected key count after rollback')
    end
    local function abort()
        -- VirtualCylinder owns unattached Game.createItem until resetEnv.
        if player:getItemCount(keyId)>beforeKeys then
            assert(reward:remove(),'Elathriel: exact purchased key rollback failed')
        end
        rollback()
        deny()
    end
    for _,id in ipairs(coins) do
        if take[id]>0 and (not player:removeItem(id,take[id]) or player:getItemCount(id)~=before[id]-take[id]) then abort();return end
    end
    for _,id in ipairs(coins) do
        if change[id]>0 and not player:addItemExact(id,change[id]) then abort();return end
        if player:getItemCount(id)~=before[id]-take[id]+change[id] then abort();return end
    end
    if player:addItemEx(reward,false)~=RETURNVALUE_NOERROR then abort();return end
    if reward:getActionId()~=keyAid or player:getItemCount(keyId)~=beforeKeys+1 then abort();return end
    npcHandler:say('Here it is.',cid)
    -- Deliberately keep donor callback nil-return behavior and repeatable sale.
end

node1 = keywordHandler:addKeyword({'key'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'If you are that curious, do you want to buy a key for 5000 gold? Don\'t blame me if you get sucked in.'})
node1:addChildKeyword({'yes'}, key, {})
node1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'Believe me, it\'s better for you that way.', reset = true})

npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

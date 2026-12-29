local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)            npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)        npcHandler:onCreatureDisappear(cid)            end
function onCreatureSay(cid, type, msg)    npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                        npcHandler:onThink()    end


-- Storage IDs --

fnobleman    = 22009  
snobleman    = 22010 

newaddon    = 'Ah, right! The nobleman addon! Here you go.'
noitems        = 'You do not have all the required items.'
noitems2    = 'You do not have all the required items or you do not have the outfit, which by the way, is a requirement for this addon.'
already        = 'It seems you already have this addon, don\'t you try to mock me son!'

-- NOBLEMAN START --
local pendingMoney = {}
local PRICE = 150000
local coins = {{Angelion18.client(2160),10000},{Angelion18.client(2152),100},{Angelion18.client(2148),1}}
local moneyOffers = {
    coat={key=fnobleman,bit=1,prompt='To get nobleman coat you need give me 150,000 gold pieces. Do you have it with you?'},
    dress={key=fnobleman,bit=1,prompt='To get nobleman dress you need give me 150,000 gold pieces. Do you have it with you?'},
    hat={key=snobleman,bit=2,prompt='To get nobleman hat you need give me 150,000 gold pieces. Do you have it with you?'}
}
local moneyAliases = {
    coat=moneyOffers.coat, ['nobleman coat']=moneyOffers.coat,
    addon=moneyOffers.dress, ['nobleman dress']=moneyOffers.dress,
    hat=moneyOffers.hat, second=moneyOffers.hat, ['nobleman hat']=moneyOffers.hat, ['second addon']=moneyOffers.hat
}
local function normalizeMoney(message) return message:lower():match("^%s*(.-)%s*$") end
local function resetMoney(cid) pendingMoney[cid]=nil;return true end
local function refundCoins(player,before)
    for i=#coins,1,-1 do
        local id=coins[i][1]
        local deficit=before[id]-player:getItemCount(id)
        assert(deficit>=0,'Irmana: unexpected currency gain')
        if deficit>0 then assert(player:addItemExact(id,deficit),'Irmana: coin rollback failed') end
        assert(player:getItemCount(id)==before[id],'Irmana: coin rollback count failed')
    end
end
local function grantMoneyAddon(player,cid,offer)
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.',cid)
        return
    end
    local look=player:getSex()==1 and 132 or 140
    if player:getStorageValue(offer.key)~=-1 or player:hasOutfit(132,offer.bit) or player:hasOutfit(140,offer.bit) then
        npcHandler:say(already,cid)
        return
    end
    if not player:canWearOutfit(look,0) then return end
    -- Same exact carried price/denominations as donor. 150000 is divisible
    -- by 10000 and 100, so a largest-denomination-first exact debit exists
    -- whenever these carried coins total at least PRICE. Avoid the native
    -- removeMoney change path (which can place change on the ground).
    local before,take={},{}
    local left=PRICE
    for _,row in ipairs(coins) do
        local id,worth=row[1],row[2]
        before[id]=player:getItemCount(id)
        take[id]=math.min(before[id],math.floor(left/worth))
        left=left-take[id]*worth
    end
    if left~=0 then npcHandler:say(noitems,cid);return end
    for _,row in ipairs(coins) do
        local id=row[1]
        if take[id]>0 and (not player:removeItem(id,take[id]) or player:getItemCount(id)~=before[id]-take[id]) then
            refundCoins(player,before)
            return
        end
    end
    player:addOutfitAddon(look,offer.bit)
    if not player:hasOutfit(look,offer.bit) then refundCoins(player,before);return end
    player:setStorageValue(offer.key,1)
    npcHandler:say(newaddon,cid)
    player:getPosition():sendMagicEffect(13)
end
-- Exact source cloth exchanges. Their literal "mystic turban"/"green tunic"
-- messages were intercepted by pre-existing generic shop keyword "i".
-- Intercept only these exact source terms; leave every other shop term alone.
local clothOffers={
    ['red robe']={id=Angelion18.client(2655),count=1,reward=Angelion18.client(5911),
        prompt='Have you found a {Red Robe} for me?',
        success='A {Red Robe}! Great. Here, take this red piece of cloth, I don\'t need it anyway.'},
    ['mystic turban']={id=Angelion18.client(2663),count=1,reward=Angelion18.client(5912),
        prompt='Have you found a {Mystic Turban} for me?',
        success='A {Mystic Turban}! Great. Here, take this blue piece of cloth, I don\'t need it anyway.'},
    ['green tunic']={id=Angelion18.client(2652),count=150,reward=Angelion18.client(5910),
        prompt='Have you found {150 Green Tunic} for me?',
        success='A 150 {Green Tunic}! Great. Here, take this green piece of cloth, I don\'t need it anyway.'}
}
local function exchangeCloth(player,cid,offer)
    if player:getItemCount(offer.id)<offer.count then
        npcHandler:say('Are you trying to mess with me?!',cid)
        return
    end
    -- Native exchange is inventory-only, atomic with exact rollback; no
    -- outfit/premium gate or one-time receipt on these repeatable exchanges.
    if player:exchangeItemsExact(offer.id,offer.count,offer.reward,1) then
        npcHandler:say(offer.success,cid)
    end
end
local function predispatchMoney(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return true end
    local answer=normalizeMoney(message)
    local offer=pendingMoney[cid]
    pendingMoney[cid]=nil
    if offer and (answer=='yes' or answer=='no') then
        local player=Player(cid)
        if player and player:isPlayer() then
            if answer=='yes' then
                if offer.reward then exchangeCloth(player,cid,offer) else grantMoneyAddon(player,cid,offer) end
            else npcHandler:say('Alright then. Come back when you got all neccessary items.',cid) end
        end
        npcHandler.talkStart[cid]=os.time()
        return false
    end
    -- Exactly one of the source-supported cloth request phrases, not a
    -- generic substring. Prior native shop node is cleared only for this actor.
    local cloth=clothOffers[answer]
    if cloth then
        keywordHandler:reset(cid)
        pendingMoney[cid]=cloth
        npcHandler:say(cloth.prompt,cid)
        npcHandler.talkStart[cid]=os.time()
        return false
    end
    return true
end
local function moneyMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local offer=moneyAliases[normalizeMoney(message)]
    if not offer then return false end
    keywordHandler:reset(cid)
    pendingMoney[cid]=offer
    npcHandler:say(offer.prompt,cid)
    return true
end
-- NOBLEMAN END --

npcHandler:setCallback(CALLBACK_GREET, resetMoney)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, resetMoney)
npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatchMoney)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, moneyMessage)
npcHandler:addModule(FocusModule:new())

_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

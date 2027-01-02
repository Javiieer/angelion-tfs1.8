-- Lua 5.5 from repo root. Actual quest action, keyword matcher and message
-- dispatcher, with stand-ins for inventory, network, NPC shop data and map.
local Q,M,L,N,K,F=1279985507,1492493523,7940,7939,7934,7936
local worth={[3031]=1,[3035]=100,[3043]=10000,[32724]=1000000}
local actors,ids,positions={},{},{}
function Position(x,y,z) return {x=x,y=y,z=z} end
local function at(t) return table.concat({t.x,t.y,t.z},",") end
function Action()
    local o={}
    function o:id(id) self.k=id end
    function o:position(pos) self.k=at(pos) end
    function o:register()
        local target=type(self.k)=="number" and ids or positions
        assert(not target[self.k])
        target[self.k]=self.onUse
        return true
    end
    return o
end
dofile("data/scripts/actions/quests/angelion_thieves_fishnapping.lua")
local enter=assert(ids[K],"M6 key missing in TFS")
local bowl=assert(positions["32359,32791,6"])
local exit=assert(positions["32359,32787,6"])
local function object(id,pos,aid,owner)
    return {getId=function() return id end,getPosition=function() return pos end,
        isItem=function() return true end,getActionId=function()return aid or 0 end,
        getTopParent=function()return owner end,
        remove=function(_,n) return owner:removeItem(id,n or 1) end}
end
local function nop() end
local function init(id,inv,bank)
    local p={id=id or 1,i=inv or {},bank=bank or 0,s={[Q]=6,[M]=1},pos=Position(32359,32786,6),
        focus=true,range=true,say=nop,sendCancelMessage=nop}
    actors[p.id]=p
    function p:getName() return 'QA' end
    function p:getTotalMoney() return self.bank+self:getMoney() end
    -- Ordinary shop is only probed for dispatch, not actual settlement.
    function p:removeTotalMoney(price) assert(price==8) return true end
    function p:getId() return self.id end
    function p:getPosition() return self.pos end
    function p:getItemCount(n) return self.i[n] or 0 end
    function p:getStorageValue(k) return self.s[k] or -1 end
    function p:setStorageValue(k,v) assert(k==M) if not self.failStage then self.s[k]=v end end
    function p:isPersistenceQuarantined() return self.frozen end
    function p:quarantinePersistence() self.frozen=true end
    function p:getBankBalance() return self.bank end
    function p:setBankBalance(v) if not self.failBank then self.bank=v end end
    function p:getMoney()
        local sum=0
        for n,v in pairs(worth) do sum=sum+v*self:getItemCount(n) end
        return sum
    end
    function p:removeItem(n,c)
        if self.failRemove==n or self:getItemCount(n)<c then return false end
        self.i[n]=self.i[n]-c
        return true
    end
    function p:addItemExact(n,c)
        if self.full==n or self.failAdd==n then return false end
        self.i[n]=self:getItemCount(n)+c
        return true
    end
    function p:exchangeItemsExact(n,c,out,qty)
        assert(c==1 and qty==1)
        if self.full==out or self.failAdd==out or not self:removeItem(n,c) then return false end
        return self:addItemExact(out,qty)
    end
    function p:addItem(id,c,drop)
        assert(drop==false and id==F and c==1)
        if self:addItemExact(id,c) then return object(id,nil,0,self) end
    end
    function p:teleportTo(dst)
        if self.blockMove or dst.y==self.blockY then return false end
        self.pos=dst
        return true
    end
    return p
end
function Player(cid) return actors[cid] end
local role,handlers,profiles,shop=nil,{},{},{calls=0,confirmed=0}
local H,C,T="Herbert","Carina","Chantalle"
local uids={[H]=101,[C]=102,[T]=103}
local params=xmlParams or {
    Herbert={module_shop="1",shop_buyable="label,3507,1;parcel,140,15;letter,3505,8"},
    Carina={module_shop="1",shop_buyable="ruby necklace,3016,3560"},
    Chantalle={module_shop="1",shop_sellable="white pearl,3026,160"}
}
TALKTYPE_SAY=1
openShopWindow=nop
function getNpcCid() return uids[role] end
function Npc() return {getName=function()return role end,getId=getNpcCid} end
function getNpcParameter(k) return params[role][k] end
function checkNpcShopBuyExhaust() return true end
function registerItemShopPrice() end
function ItemType(id)
    return {getId=function()return id end,getName=function()return tostring(id) end,
        isFluidContainer=function()return false end,getCharges=function()return 0 end}
end
function doNpcSellItem(cid,id,count)
    assert(id==3505 and count==1)
    shop.confirmed=shop.confirmed+1
    return 1,0
end
dofile("data/npc/lib/npcsystem/npcsystem.lua")
local create=NpcHandler.new
function NpcHandler:new(keywords)
    local h=create(self,keywords)
    handlers[role]=h
    h.say=nop
    function h:isFocused(cid) return actors[cid].focus end
    function h:isInRange(cid) return actors[cid].range end
    function h:onTradeRequest(cid) shop.calls=shop.calls+1 return true end
    return h
end
Angelion18={environment=function()return setmetatable({}, {__index=_G})end}
for _,name in ipairs({H,C,T}) do
    role=name
    dofile("migration/lua/thieves_fishnapping_npc.lua")
    profiles[name]=onCreatureSay
    local offers={}
    for _,row in ipairs(handlers[name].shopItems) do offers[row.id]=row end
    for _,direction in ipairs({"buy","sell"}) do
        for id,price in (params[name]["shop_"..direction.."able"] or ""):gmatch(",(%d+),(%d+)") do
            assert(offers[tonumber(id)][direction]==tonumber(price))
        end
    end
end
local function say(p,name,...)
    role=name
    for _,word in ipairs({...}) do profiles[name](p,1,word) end
end
local function order(p) say(p,H,"letter","gold","yes") end
local function buy(p) say(p,C,"precious necklace","yes") end
local function state(p,cash,bank,l,n,k,m)
    assert(p:getMoney()==cash and p.bank==bank and not p.frozen)
    assert(p:getItemCount(L)==l and p:getItemCount(N)==n and p:getItemCount(K)==k and p.s[M]==m)
end
local p=init(1,{[3043]=1},0)
say(p,H,"buy letter","yes")
assert(shop.calls==1 and shop.confirmed==1)
say(p,H,"buy letter","letter","gold","Yes")
assert(shop.calls==2 and shop.confirmed==1)
state(p,9000,0,1,0,0,1)
assert(p.i[3035]==90)
order(p)
assert(shop.calls==2 and shop.confirmed==1,"quest replay reached ordinary letter shop")
say(p,H,"yes")
say(p,H,"buy letter","yes")
assert(shop.calls==3 and shop.confirmed==2)
say(p,C,"precious necklace","no","yes")
state(p,9000,0,1,0,0,1)
buy(p) buy(p)
state(p,4000,0,0,1,0,1)
say(p,T,"key","key")
state(p,4000,0,0,0,1,2)
local door=object(7941,Position(32359,32787,6),1001)
local glass=object(7938,Position(32359,32791,6))
local own=object(K,nil,0,p)
assert(not enter(p,object(K,nil,0,{}),nil,door))
assert(not enter(p,own,nil,object(7941,door:getPosition(),41714)))
assert(not enter(p,own,nil,object(7941,Position(32360,32787,6),1001)))
p.pos=Position(32359,32785,6)
assert(enter(p,own,nil,door) and p.i[K]==1)
p.pos=Position(32359,32786,6)
p.blockMove=true
assert(enter(p,own,nil,door) and p.i[K]==1)
p.blockMove=nil
p.failRemove=K
assert(enter(p,own,nil,door) and p.pos.y==32786 and p.i[K]==1)
p.failRemove=nil
assert(enter(p,own,nil,door) and p.pos.y==32788 and p.i[K]==0)
assert(exit(p,door) and p.pos.y==32788)
p.pos=Position(32358,32791,6)
assert(not bowl(p,object(7938,Position(32359,32792,6))))
p.full=F
assert(bowl(p,glass) and p.s[M]==2 and p:getItemCount(F)==0)
p.full=nil
p.failStage=true
assert(bowl(p,glass) and p.s[M]==2 and p.i[F]==0)
p.failStage=nil
assert(bowl(p,glass) and bowl(p,glass) and p.s[M]==3 and p.i[F]==1)
p.s[M]=2
assert(bowl(p,glass) and p.s[M]==3 and p.i[F]==1)
p.pos=Position(32359,32788,6)
p.i[F]=0
assert(exit(p,door) and p.pos.y==32788)
p.i[F]=1
assert(exit(p,door) and p.pos.y==32786)
print("M6 route OK: shop isolation, inventory, key, bowl, return, no duplicates")

p=init(1,{},6000)
local second=init(2,{},6000)
say(p,H,"letter","gold")
say(second,H,"yes")
state(second,0,6000,0,0,0,1)
say(p,H,"not yes","yes","letter","yes","gold","yes")
state(p,0,6000,0,0,0,1)
for _,event in ipairs({CALLBACK_GREET,CALLBACK_FAREWELL,CALLBACK_ONRELEASEFOCUS,
                       CALLBACK_PLAYER_CLOSECHANNEL,CALLBACK_CREATURE_DISAPPEAR}) do
    say(p,H,"letter","gold")
    assert(handlers[H]:getCallback(event)(p.id))
    say(p,H,"yes")
    state(p,0,6000,0,0,0,1)
end
say(p,H,"letter","gold","trade","yes")
say(p,H,"letter","gold") p.focus=false say(p,H,"yes") p.focus=true say(p,H,"yes")
say(p,H,"letter","gold") p.range=false say(p,H,"yes") p.range=true say(p,H,"yes")
say(p,H,"letter","gold") p.s[Q]=5 say(p,H,"yes") p.s[Q]=6 say(p,H,"yes")
state(p,0,6000,0,0,0,1)
order(p)
say(p,C,"precious necklace") p.s[M]=2 say(p,C,"yes") p.s[M]=1 say(p,C,"yes")
state(p,0,5000,1,0,0,1)
buy(p)
state(p,0,0,0,1,0,1)
p.failStage=true
say(p,T,"key")
state(p,0,0,0,1,0,1)
p.failStage=nil
p.full=K
say(p,T,"key")
state(p,0,0,0,1,0,1)
p.full=nil
say(p,T,"key")
state(p,0,0,0,0,1,2)
p=init(1,{[N]=1,[K]=1})
say(p,T,"key","key")
state(p,0,0,0,1,1,2)
local officer=init(1,{[3576]=1})
officer.s[513991412]=5
say(officer,T,"key")
state(officer,0,0,0,0,0,1)
print("M6 consent OK: two players, transitions, interruptions, reserved rank path")

p=init(1,{[3031]=50,[3035]=3},5650)
order(p) state(p,0,5000,1,0,0,1)
p.full=N
buy(p) state(p,0,5000,1,0,0,1)
p.full=nil
p.failRemove=L
buy(p) state(p,0,5000,1,0,0,1)
p.failRemove=nil
p.failBank=true
buy(p) state(p,0,5000,1,0,0,1)
p=init(1,{[3043]=1,[L]=1})
p.full=N
buy(p) state(p,10000,0,1,0,0,1)
assert(p.i[3043]==1 and p:getItemCount(3035)==0)
p=init(1,{[3043]=1})
p.failAdd=3035
order(p) state(p,10000,0,0,0,0,1)
p=init(1,{[3031]=50,[3035]=10})
p.failRemove=3035
order(p) state(p,1050,0,0,0,0,1)
p=init(1,{},999)
order(p) state(p,0,999,0,0,0,1)
p=init(1,{[32724]=1})
p.full=L
order(p) state(p,1000000,0,0,0,0,1)
p.full=nil
order(p) state(p,999000,0,1,0,0,1)
p=init(1,{[3043]=1})
p.full=L p.failAdd=3043
order(p) assert(p.frozen and not p.i[L])
order(p) assert(not p.i[L])
print("M6 settlement OK: mixed cash/bank, exact change, failure compensation, quarantine")

p=init(1,{[K]=1})
own=object(K,nil,0,p)
assert(enter(p,own,nil,door) and p.pos.y==32786 and p.i[K]==1)
assert(bowl(p,glass) and p:getItemCount(F)==0 and p.s[M]==1)
p.s[M]=2
p.pos=Position(32359,32788,6)
assert(enter(p,own,nil,door) and p.pos.y==32788 and p.i[K]==1)
p.pos=Position(32359,32786,6)
p.blockY=32786 p.failRemove=K
assert(enter(p,own,nil,door) and p.frozen and p.i[K]==1)
p=init(1)
p.s[M]=2 p.failStage=true p.failRemove=F
assert(bowl(p,glass) and p.frozen and p.s[M]==2 and p.i[F]==1)
assert(bowl(p,glass) and p.i[F]==1)
p=init(1,{[N]=1})
p.failStage=true p.failAdd=N
say(p,T,"key")
assert(p.frozen and p.s[M]==1)
print("M6 rollback OK: stage, wrong side, failed return, failed fish and key reversal")

p=init(1,{},1000)
second=init(2,{},1000)
p.s[Q]=5
say(p,H,"buy letter","yes")
assert(shop.confirmed==3)
say(second,H,"buy letter")
p.s[Q]=6
say(p,H,"letter","gold","no")
assert(shop_npcuid[second.id]==uids[H])
say(second,H,"yes")
assert(shop.confirmed==4)
say(p,H,"buy letter")
say(p,T,"key")
assert(shop_npcuid[p.id]==uids[H])
say(p,H,"yes")
assert(shop.confirmed==5)
state(p,0,1000,0,0,0,1)
print("M6 shop OK: ordinary letter outside quest, quote isolation by player and NPC")

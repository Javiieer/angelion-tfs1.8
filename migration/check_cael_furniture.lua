local baseline, candidate, contains, sources, compatDispatch, params = ...
-- Use the stock NPC classes, keyword processing, focus modules, XML parameter
-- parsing and actual compatibility dispatch. Only the engine-facing player,
-- scheduler, NPC and inventory surfaces are mocks.
assert(load(contains))()
local actors,messages,events,serial,activeHandler,currentScript
local realDofile = dofile
dofile = function(path)
    assert(sources[path], 'unexpected native source request '..path)
    return assert(load(sources[path], '@'..path))()
end
function getNpcParameter(key) return params[key] end
TALKTYPE_SAY=1; TALKTYPE_WHISPER=2; TALKTYPE_YELL=3; TALKTYPE_PRIVATE_PN=4; TALKTYPE_PRIVATE_NP=5
Game={getFormattedWorldTime=function()return '12:00'end}
local npc={}
function npc:getId()return 9000 end
function npc:getPosition()return {}end
function npc:setFocus(_)end
function npc:say(msg,_,_,player,_) messages[player.id][#messages[player.id]+1]=msg end
function getNpcCid()return 9000 end
function Npc(id)assert(id==nil or id==9000);return npc end
function doNpcSetCreatureFocus(_)end
function closeShopWindow(_)end
AstraHelper={sendNpcConversationEnd=function()end}
function getDistanceTo(cid)return actors[cid] and actors[cid].distance or -1 end
function getPlayerId(obj) return type(obj)=='table' and obj.id or obj end
function Player(cid) return actors[type(cid)=='table' and cid.id or cid] end
function selfSay(msg,cid)messages[cid][#messages[cid]+1]=msg end
function addEvent(fn,delay,...)
    assert(type(fn)=='function' and delay>=0)
    serial=serial+1;events[serial]={fn=fn,args=table.pack(...)}
    return serial
end
function stopEvent(id)if id then events[id]=nil end end
local function flush()
    for i=1,serial do
        local e=events[i]
        if e then events[i]=nil;e.fn(table.unpack(e.args,1,e.args.n)) end
    end
end
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,
 client=function(i)return assert(({[11200]=10289,[11127]=10216,[5911]=5911,[11199]=10288,[11128]=10217})[i])end}
TRUE=true
local nativeIds={[11200]=10289,[11127]=10216,[5911]=5911,[11199]=10288,[11128]=10217}
local weights={[10289]=300,[10216]=6500,[5911]=500,[10288]=7500,[10217]=100}
local proto={}
function proto:getId()return self.id end
function proto:getName()return 'Scout'..self.id end
function proto:getSex()return 1 end
function proto:isPlayer()return self.valid end
function proto:getStorageValue(k)return self.storage[k] or -1 end
function proto:setStorageValue(k,v)self.storage[k]=v end
function proto:getItemCount(id)return self.items[id] or 0 end
function proto:exchangeItemsExact(a,n,b,m)
    assert((a==10289 and b==10216 or a==5911 and b==10288) and n==1 and m==1 and self:getItemCount(a)>=1)
    self.calls=self.calls+1
    local delta=weights[b]-weights[a]
    if self.free<delta or self.fail then return false,12 end
    self.items[a]=self.items[a]-1;self.items[b]=(self.items[b] or 0)+1
    self.free=self.free-delta;return true,0
end
function getPlayerStorageValue(id,k)return actors[id]:getStorageValue(k)end
function setPlayerStorageValue(id,k,v)actors[id]:setStorageValue(k,v)end
function doPlayerRemoveItem(cid,id,count)
    local p=actors[cid];local n=assert(nativeIds[id])
    if p:getItemCount(n)<count then return false end
    p.items[n]=p.items[n]-count;p.free=p.free+weights[n]*count;return true
end
function doPlayerAddItem(cid,id,count)
    local p=actors[cid];local n=assert(nativeIds[id])
    if p.free<weights[n]*count then p.ground[n]=(p.ground[n] or 0)+count;return 100 end
    p.items[n]=(p.items[n] or 0)+count;p.free=p.free-weights[n]*count;return 100
end
function doPlayerAddExp(cid,n)actors[cid].xp=actors[cid].xp+n end
function openAngelionShop(_,cid,items)actors[cid].shop=items end
dofile('data/npc/lib/npcsystem/npcsystem.lua')
dofile=realDofile
assert(type(NpcSystem.parseParameters)=='function' and type(FocusModule.init)=='function')
local compat={originalNpcHandlerOnCreatureSay=NpcHandler.onCreatureSay}
assert(load(compatDispatch,'compat dispatch','t',setmetatable({compat=compat},{__index=_G})))()
local nativeNew=NpcHandler.new
function NpcHandler:new(keywordHandler)
    activeHandler=nativeNew(self,keywordHandler)
    return activeHandler
end
local function reset(source)
    actors={};messages={};events={};serial=0;activeHandler=nil;currentScript=source
    assert(load(source))()
end
local function text(id,msg,kind)
    local ok,err=pcall(onCreatureSay,actors[id],kind or TALKTYPE_PRIVATE_PN,msg)
    flush()
    return ok,err
end
local function say(id,msg,kind)
    local ok,err=text(id,msg,kind);assert(ok,err)
end
local function last(id)return messages[id][#messages[id]]end

local function fixture(id,material,n,tomes,when,free)
    local p=setmetatable({id=id,items={[10289]=0,[10216]=0,[5911]=0,[10288]=0,[10217]=0},storage={[85300]=tomes,[85301]=when},free=free or 99999,valid=true,calls=0,ground={},distance=1,xp=0},{__index=proto})
    p.items[material]=n;actors[id]=p;messages[id]={};say(id,'hi',TALKTYPE_SAY)
    assert(activeHandler:isFocused(id))
    return p
end
local function last(id)return messages[id][#messages[id]]end
local function assertHello(id)assert(last(id)==params.message_greet:gsub('|PLAYERNAME|',actors[id]:getName()))end
local function check(p,material,reward,inCount,outCount,callCount,clock)
    assert(p:getItemCount(material)==inCount and p:getItemCount(reward)==outCount and p.calls==callCount)
    if clock then assert(p:getStorageValue(85301)==clock)end
end
local function noGround(p)assert(next(p.ground)==nil)end
local function offer(id,word)
    say(id,word)
    assert(last(id):find('Have you brought me',1,true))
end
local baselineFaults,passes=0,0
for _,spec in ipairs({{'lantern',10289,10216,11,6200},{'cloth',5911,10288,12,7000}})do
    local word,mat,reward,gate,delta=table.unpack(spec)
    reset(baseline);local p=fixture(1,mat,1,gate,-1,delta-10);assertHello(1)
    offer(1,word);say(1,'yes');assert(p:getItemCount(mat)==0 and p:getItemCount(reward)==0 and p.ground[reward]==1)
    if word=='cloth' then assert(p:getStorageValue(85301)>0)end
    baselineFaults=baselineFaults+1
    reset(baseline);p=fixture(1,mat,1,gate,-1)
    offer(1,word);say(1,'no');say(1,'yes')
    assert(p:getItemCount(mat)==0 and p:getItemCount(reward)==1)
    baselineFaults=baselineFaults+1
    reset(candidate);p=fixture(1,mat,1,gate,-1,delta);assertHello(1)
    offer(1,word);say(1,'yes');check(p,mat,reward,0,1,1,word=='lantern' and -1 or nil)
    assert(p.free==0);noGround(p)
    if word=='cloth' then assert(math.abs(p:getStorageValue(85301)-os.time())<=1)end
    passes=passes+1
    reset(candidate);p=fixture(1,mat,1,gate,-1,delta-10)
    offer(1,word);say(1,'yes');check(p,mat,reward,1,0,1,-1);noGround(p)
    assert(last(1):find('Make room',1,true))
    say(1,'yes');check(p,mat,reward,1,0,1,-1);passes=passes+1
    reset(candidate);p=fixture(1,mat,0,gate,-1)
    offer(1,word);say(1,'yes');check(p,mat,reward,0,0,0,-1);assert(last(1):find('Bring me',1,true));passes=passes+1
    reset(candidate);p=fixture(1,mat,1,gate-1,-1)
    local n=#messages[1];say(1,word);assert(#messages[1]==n);say(1,'yes');check(p,mat,reward,1,0,0,-1);passes=passes+1
    for _,reply in ipairs({'no','yes please','weather','zao'})do
        reset(candidate);p=fixture(1,mat,1,gate,-1)
        offer(1,word);say(1,reply);say(1,'yes');check(p,mat,reward,1,0,0,-1);passes=passes+1
    end
    reset(candidate);p=fixture(1,mat,1,gate,-1)
    offer(1,word);say(1,'bye');assert(not activeHandler:isFocused(1))
    say(1,'hi',TALKTYPE_SAY);assertHello(1);say(1,'yes');check(p,mat,reward,1,0,0,-1);passes=passes+1
    reset(candidate);p=fixture(1,mat,1,gate,-1);local q=fixture(2,mat,1,gate,-1)
    offer(1,word);say(2,'yes');check(q,mat,reward,1,0,0,-1);say(1,'yes');check(p,mat,reward,0,1,1);passes=passes+1
    reset(candidate);p=fixture(1,mat,1,gate,-1)
    offer(1,word);p.storage[85300]=gate-1;say(1,'yes');check(p,mat,reward,1,0,0,-1);passes=passes+1
    reset(candidate);p=fixture(1,mat,2,gate,-1)
    offer(1,word);say(1,'yes');check(p,mat,reward,1,1,1)
    local n=#messages[1];say(1,word)
    if word=='lantern' then assert(#messages[1]==n+1);say(1,'yes');check(p,mat,reward,0,2,2,-1)
    else assert(#messages[1]==n);local clock=p:getStorageValue(85301);say(1,'yes');check(p,mat,reward,1,1,1,clock)end
    passes=passes+1
end
-- Exact donor cooldown threshold and confirm-time recheck on separately
-- seeded historical timestamps; no real clock adjustment.
reset(candidate)
local now=os.time();local p=fixture(1,5911,1,12,now-604700);local n=#messages[1];say(1,'cloth');assert(#messages[1]==n)
say(1,'yes');check(p,5911,10288,1,0,0,now-604700);passes=passes+1
reset(candidate);p=fixture(1,5911,1,12,os.time()-604800);offer(1,'cloth');say(1,'yes');check(p,5911,10288,0,1,1);assert(math.abs(p:getStorageValue(85301)-os.time())<=1);passes=passes+1
reset(candidate);p=fixture(1,5911,1,12,-1);offer(1,'cloth');local recent=os.time();p.storage[85301]=recent
say(1,'yes');check(p,5911,10288,1,0,0,recent);passes=passes+1
return baselineFaults,passes

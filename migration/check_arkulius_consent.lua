local baseline, candidate, contains, sources, compatDispatch, params, delayed = ...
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
function Creature(id)if id==9000 then return npc end end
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
assert(load(delayed))()
local function flush()
    for i=1,serial do
        local e=events[i]
        if e then events[i]=nil;e.fn(table.unpack(e.args,1,e.args.n)) end
    end
end
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,
 client=function(i)return i end}
TRUE,FALSE=true,false
local proto={}
function proto:getId()return self.id end
function proto:getName()return 'Scout'..self.id end
function proto:getSex()return 1 end
function proto:isPlayer()return true end
function proto:getLevel()return self.level end
function proto:isSorcerer()return self.voc==1 or self.voc==5 end
function proto:isDruid()return self.voc==2 or self.voc==6 end
function proto:isPaladin()return self.voc==3 or self.voc==7 end
function proto:isKnight()return self.voc==4 or self.voc==8 end
function proto:getStorageValue(k)return self.storage[k] or -1 end
function proto:setStorageValue(k,v)self.storage[k]=v end
function proto:getItemCount(id)return self.items[id] or 0 end
function proto:exchangeItemsExact(a,n,b,m)
    self.calls=self.calls+1
    if self.fail or self:getItemCount(a)<n then return false end
    self.items[a]=self.items[a]-n;self.items[b]=(self.items[b] or 0)+m
    return true
end
function getPlayerStorageValue(id,k)return actors[id]:getStorageValue(k)end
function setPlayerStorageValue(id,k,v)actors[id]:setStorageValue(k,v)end
function getPlayerLevel(id)return actors[id]:getLevel()end
function getPlayerItemCount(id,k)return actors[id]:getItemCount(k)end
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



local function fixture(id,voc,level,stage)
    local p=setmetatable({id=id,level=level,voc=voc,storage={[65100]=stage or -1,[65101]=-1},items={},calls=0,distance=1},{__index=proto})
    actors[id]=p;messages[id]={};say(id,'hi',TALKTYPE_SAY)
    assert(activeHandler:isFocused(id));assert(last(id):lower():find('what do you want',1,true))
    return p
end
local function check(p,stage)assert(p:getStorageValue(65100)==stage and p:getStorageValue(65101)==-1 and p.calls==0)end
local function offer(id,gem)
    local n=#messages[id];say(id,'mission')
    local said=table.concat(messages[id],' ',n+1)
    assert(said:find('20 enchanted '..gem,1,true) and said:find('Are you in on it?',1,true),said)
end
local faults,passes=0,0
for _,mode in ipairs({'decline','malformed','unrelated','novoc'})do
    reset(baseline);local p=fixture(1,mode=='novoc' and 0 or 4,80)
    if mode=='novoc' then say(1,'mission');say(1,'yes')
    else offer(1,'amethysts')
        if mode=='decline' then say(1,'no');say(1,'yes')
        elseif mode=='malformed' then say(1,'yes please')
        else say(1,'weather');say(1,'yes')end
    end
    check(p,1);faults=faults+1
end
for _,mode in ipairs({'decline','malformed','unrelated','stale','walk','driftlevel','driftvoc','driftstage'})do
    reset(candidate);local p=fixture(1,4,80);offer(1,'amethysts')
    if mode=='decline' then say(1,'no')
    elseif mode=='malformed' then say(1,'yes please')
    elseif mode=='unrelated' then say(1,'weather')
    elseif mode=='stale' then say(1,'bye');assert(not activeHandler:isFocused(1));say(1,'hi',TALKTYPE_SAY)
    elseif mode=='walk' then activeHandler:onWalkAway(1);flush();say(1,'hi',TALKTYPE_SAY)
    elseif mode=='driftlevel' then p.level=79
    elseif mode=='driftvoc' then p.voc=0
    elseif mode=='driftstage' then p.storage[65100]=2 end
    say(1,'yes');check(p,mode=='driftstage' and 2 or -1);passes=passes+1
end
for voc=1,8 do
    reset(candidate);local p=fixture(1,voc,80)
    local gems={'rubies','emeralds','sapphires','amethysts'}
    offer(1,gems[(voc-1)%4+1]);say(1,'yes');check(p,1);passes=passes+1
end
for _,spec in ipairs({{0,80},{1,79},{4,79}})do
    reset(candidate);local p=fixture(1,spec[1],spec[2]);say(1,'mission')
    assert(last(1):find('experienced people',1,true));say(1,'yes');check(p,-1);passes=passes+1
end
reset(candidate);local p=fixture(1,4,80);local q=fixture(2,2,80);offer(1,'amethysts');say(2,'yes');check(q,-1);say(1,'yes');check(p,1);passes=passes+1
-- Existing native exact stage2 reward implementation unchanged.
reset(candidate);p=fixture(1,4,80,2);p.items[8310]=1;p.fail=true;say(1,'mission');assert(p.storage[65100]==2 and p.items[8310]==1 and p.calls==1)
p.fail=false;say(1,'mission');assert(p.storage[65100]==3 and p.items[8310]==0 and p.items[8883]==1 and p.calls==2);passes=passes+1
return faults,passes

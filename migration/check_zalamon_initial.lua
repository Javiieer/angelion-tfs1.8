local baseline, candidate, contains, sources, compatDispatch, params, delayed, class, classId = ...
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
Angelion18={environment=function()return setmetatable({}, {__index=_G})end}
TRUE,FALSE=true,false
local proto={}
function proto:getId()return self.id end
function proto:getName()return 'Scout'..self.id end
function proto:getSex()return 1 end
function proto:isPlayer()return true end
function proto:getLevel()return self.level end
function proto:getTown()return {getId=function()return self.town end}end
function proto:getVocation()return {getId=function()return self.voc end}end
function proto:getStorageValue(k)return self.storage[k] or -1 end
function proto:setStorageValue(k,v)self.storage[k]=v end
function proto:setVocation(v)
    self.calls=self.calls+1
    if self.fail then return false end
    self.voc=v:getId();return true
end
function Town(name)assert(name=='Island of Destiny');return {getId=function()return 20 end}end
function Vocation(id)return {getId=function()return id end}end
function getCreatureStorage(id,k)return actors[id]:getStorageValue(k)end
function getPlayerStorageValue(id,k)return actors[id]:getStorageValue(k)end
function setPlayerStorageValue(id,k,v)actors[id]:setStorageValue(k,v)end
function getPlayerLevel(id)return actors[id]:getLevel()end
function doPlayerSetVocation(id,v)return actors[id]:setVocation(Vocation(v))end
function getCreaturePosition(id)return {}end
function doSendMagicEffect(_,id)assert(id==14);effects=(effects or 0)+1 end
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





local function fixture(id,child,wrath)
    local p=setmetatable({id=id,storage={[8823]=child or 2,[42324]=wrath or 0},calls=0,distance=1},{__index=proto})
    actors[id]=p;messages[id]={};say(id,'hi',TALKTYPE_SAY);assert(activeHandler:isFocused(id));return p
end
local function check(p,v)assert(p:getStorageValue(42324)==v and p:getStorageValue(8823)==2)end
local function offer(id)say(id,'mission');assert(last(id):find('willing to continue zze fight',1,true))end
local function first(id)say(id,'yes');assert(last(id):find('ready to conquer zze norzz',1,true))end
local faults,passes=0,0
for _,mode in ipairs({'decline','malformed'})do
 reset(baseline);local p=fixture(1);offer(1)
 if mode=='decline' then first(1);say(1,'no') else say(1,'yes please') end
 say(1,'yes');check(p,1);faults=faults+1
end
for _,mode in ipairs({'decline','malformed','stale','unrelated','drift'})do
 reset(candidate);local p=fixture(1);offer(1)
 if mode=='decline' then first(1);say(1,'no')
 elseif mode=='malformed' then say(1,'yes please')
 elseif mode=='stale' then say(1,'bye');say(1,'hi',TALKTYPE_SAY)
 elseif mode=='unrelated' then first(1);say(1,'weather')
 elseif mode=='drift' then p.storage[42324]=1;say(1,'yes');p.storage[42324]=0 end
 say(1,'yes');check(p,0);offer(1);first(1);say(1,'yes');check(p,1);passes=passes+1
end
reset(candidate);local p=fixture(1);local q=fixture(2);offer(1);say(2,'yes');check(q,0);first(1);say(1,'yes');check(p,1);passes=passes+1
return faults,passes

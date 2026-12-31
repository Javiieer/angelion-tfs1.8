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
function proto:setStorageValue(k,v)assert(k==43211 and self.voc==classId);self.storage[k]=v end
function proto:setVocation(v)
    self.calls=self.calls+1
    if self.fail then return false end
    self.voc=v:getId();return true
end
function Town(name)assert(name=='Island of Destiny');return {getId=function()return 20 end}end
function Vocation(id)return {getId=function()return id end}end
function getCreatureStorage(id,k)return actors[id]:getStorageValue(k)end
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




local function fixture(id,voc,level,town,storage)
    local p=setmetatable({id=id,level=level or 8,voc=voc or 0,town=town or 20,storage={[43211]=storage or -1},calls=0,distance=1},{__index=proto})
    actors[id]=p;messages[id]={};say(id,'hi',TALKTYPE_SAY);assert(activeHandler:isFocused(id));assert(last(id):find('interested in '..class..' vocation',1,true))
    return p
end
local function check(p,voc,storage,calls)assert(p.voc==voc and p:getStorageValue(43211)==storage and p.calls==calls)end
local vow='Yes, I Want to Become a '..class..'!'
local function offer(id)say(id,'ok');assert(last(id):find('Do you Want to become a {'..class..'}',1,true));say(id,'yes');assert(last(id):find('Say it Proudly',1,true))end
local faults,passes=0,0
local wrong=classId==4 and 3 or 4
for _,voc in ipairs({0,wrong})do
 reset(baseline);local p=fixture(1,voc);offer(1);say(1,vow);check(p,voc,-1,0);assert(last(1):find('Say it Proudly',1,true));say(1,class);check(p,classId,1,1);faults=faults+1
end
reset(candidate);local p=fixture(1,0);offer(1);say(1,vow);check(p,classId,1,1);assert(last(1):find('Congratulations now you are',1,true));say(1,'ok');say(1,'yes');say(1,vow);check(p,classId,1,1);passes=passes+1
for _,spec in ipairs({{wrong,8,20,-1},{0,7,20,-1},{0,8,2,-1},{0,8,20,1}})do
 reset(candidate);p=fixture(1,table.unpack(spec));say(1,'ok');say(1,'yes');say(1,vow);assert(last(1):find('Already have a Vocation',1,true));check(p,spec[1],spec[4],0);passes=passes+1
end
for _,mode in ipairs({'decline','stale','malformed','bare','unrelated','drift','failed','walk'})do
 reset(candidate);p=fixture(1,0);offer(1)
 if mode=='decline' then say(1,'no')
 elseif mode=='stale' then say(1,'bye');say(1,'hi',TALKTYPE_SAY)
 elseif mode=='malformed' then say(1,'yes please')
 elseif mode=='bare' then say(1,class)
 elseif mode=='unrelated' then say(1,'weather')
 elseif mode=='drift' then p.town=2
 elseif mode=='failed' then p.fail=true
 elseif mode=='walk' then activeHandler:onWalkAway(1);flush();say(1,'hi',TALKTYPE_SAY) end
 say(1,vow);check(p,0,-1,mode=='failed' and 1 or 0)
 p.fail=false;p.town=20;offer(1);say(1,vow);check(p,classId,1,mode=='failed' and 2 or 1);passes=passes+1
end
reset(candidate);p=fixture(1,0);local q=fixture(2,0);offer(1);say(2,vow);check(q,0,-1,0);say(1,vow);check(p,classId,1,1);passes=passes+1
reset(candidate);p=fixture(1,0);say(1,'yes');say(1,vow);check(p,0,-1,0);passes=passes+1
return faults,passes

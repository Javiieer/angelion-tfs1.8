local baseline, previous, candidate, contains, sources, compatDispatch, params = ...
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
 client=function(i)return assert(({[2325]=3212,[2406]=3294})[i])end}
local proto={}
function proto:getId()return self.id end
function proto:getName()return 'Scout'..self.id end
function proto:getSex()return 1 end
function proto:isPlayer()return self.valid end
function proto:getItemCount(i)return self.items[i] or 0 end
function proto:exchangeItemsExact(a,n,b,m)
    assert(a==3212 and n==1 and b==3294 and m==1 and self:getItemCount(a)>=1)
    self.calls=self.calls+1
    -- Native exact carried transaction contract mocked, not engine validation.
    if self.free<2200 or self.fail then return false,12 end
    self.items[a]=self.items[a]-1;self.items[b]=(self.items[b] or 0)+1
    self.free=self.free-2200;return true,0
end
function getPlayerItemCount(cid,id)return actors[cid]:getItemCount(Angelion18.client(id))end
function doPlayerRemoveItem(cid,id,count)
    local p=actors[cid];local n=Angelion18.client(id)
    if p:getItemCount(n)<count then return false end
    p.items[n]=p.items[n]-count;p.free=p.free+1300*count;return true
end
function doPlayerAddItem(cid,id,count)
    local p=actors[cid];local n=Angelion18.client(id)
    if p.free<3500*count then p.ground=p.ground+count;return 100 end
    p.items[n]=(p.items[n] or 0)+count;p.free=p.free-3500*count;return 100
end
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
local function fixture(id,n,s,free,greet)
    local p=setmetatable({id=id,items={[3212]=n,[3294]=s,[11450]=1},free=free or 9999,valid=true,calls=0,ground=0,distance=1},{__index=proto})
    actors[id]=p;messages[id]={}
    if greet~=false then
        local ok,err=text(id,'hi',TALKTYPE_SAY)
        -- Donor's nil fallback occurs after FocusModule added focus and
        -- queued the correct greeting; dispatch failure does not void event.
        if currentScript==baseline then assert(not ok and err:find('pcHandler',1,true),err)else assert(ok,err)end
        assert(activeHandler:isFocused(id))
    end
    return p
end
local function state(p,n,s,c,g)
    assert(p:getItemCount(3212)==n and p:getItemCount(3294)==s and p.calls==c and p.ground==(g or 0) and p:getItemCount(11450)==1)
end
local function greetMessage(id)
    return params.message_greet:gsub('|PLAYERNAME|',actors[id]:getName())
end
local function farewellMessage(id)
    return params.message_farewell:gsub('|PLAYERNAME|',actors[id]:getName())
end
local bad=0
reset(baseline);local p=fixture(1,1,0);assert(last(1)==greetMessage(1))
say(1,'yes');state(p,0,1,0);bad=bad+1
reset(baseline);p=fixture(1,1,0,2199);say(1,'book');say(1,'yes');state(p,0,0,0,1);bad=bad+1
reset(baseline);p=fixture(1,0,0);local ok,err=text(1,'weather')
assert(not ok and err:find('pcHandler',1,true));bad=bad+1
-- V780 specifically demonstrated native FocusModule's nil return falls
-- through, cancelling the pending XML greeting via NpcHandler:say.
reset(previous);p=fixture(1,1,0)
assert(last(1)=='Come back when you have my notebook.' and #messages[1]==1);bad=bad+1

local good=0
reset(candidate);p=fixture(1,2,0)
assert(last(1)==greetMessage(1) and #messages[1]==1)
say(1,'book');assert(last(1)=='Do you bring me my notebook?')
say(1,'yes');state(p,1,1,1);assert(last(1)=='Excellent. Here, take this short sword as a reward.')
say(1,'yes');state(p,1,1,1)
say(1,'notebook');say(1,' YES ');state(p,0,2,2);good=good+1
reset(candidate);p=fixture(1,0,0);say(1,'book');say(1,'yes')
state(p,0,0,0);assert(last(1)=='Come back when you have my notebook.');good=good+1
reset(candidate);p=fixture(1,1,0,2199);say(1,'book');say(1,'yes')
state(p,1,0,1);assert(last(1):find('Make room',1,true));good=good+1
reset(candidate);p=fixture(1,1,0,2200);say(1,'book');say(1,'yes');state(p,0,1,1);good=good+1
reset(candidate);p=fixture(1,1,1);p.fail=true;say(1,'book');say(1,'yes');state(p,1,1,1)
p.fail=false;say(1,'book');say(1,'yes');state(p,0,2,2);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'yes');state(p,1,0,0)
assert(last(1)=='Come back when you have my notebook.');good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');say(1,'yes please');say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');say(1,'no');say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');say(1,'bye')
assert(last(1)==farewellMessage(1) and not activeHandler:isFocused(1))
say(1,'hi',TALKTYPE_SAY);assert(last(1)==greetMessage(1));say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');activeHandler:getCallback(CALLBACK_GREET)(1)
say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');activeHandler:releaseFocus(1)
say(1,'yes');say(1,'hi',TALKTYPE_SAY);say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');p.distance=4;say(1,'yes');p.distance=1;say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');p.valid=false;say(1,'yes');p.valid=true;say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);local q=fixture(2,1,0);say(1,'book');say(2,'yes');state(q,1,0,0);say(1,'yes');state(p,0,1,1);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');say(1,'adventures')
assert(last(1)==params.keyword_reply1);say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');say(1,'raft')
assert(last(1)==params.keyword_reply2);say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'weather')
assert(last(1)=='Come back when you have my notebook.');state(p,1,0,0);good=good+1
-- Additional exact lifecycle cases: original hello/farewell aliases, greet
-- fallthrough with mixed keyword, repeated greeting clears pending offer.
reset(candidate);p=fixture(1,1,0,nil,false);say(1,'hello',TALKTYPE_SAY)
assert(#messages[1]==1 and last(1)==greetMessage(1));say(1,'book');say(1,'farewell')
assert(last(1)==farewellMessage(1) and not activeHandler:isFocused(1));good=good+1
reset(candidate);p=fixture(1,1,0,nil,false);say(1,'hi book',TALKTYPE_SAY)
assert(#messages[1]==1 and last(1)==greetMessage(1));say(1,'yes');state(p,1,0,0);good=good+1
reset(candidate);p=fixture(1,1,0);say(1,'book');local count=#messages[1]
say(1,'hi',TALKTYPE_SAY);assert(#messages[1]==count);say(1,'yes');state(p,1,0,0);good=good+1
return bad,good

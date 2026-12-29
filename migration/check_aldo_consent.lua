local script=...
CALLBACK_ONRELEASEFOCUS=1;CALLBACK_MESSAGE_DEFAULT=2;CALLBACK_CREATURE_SAY=3;CALLBACK_GREET=4;CALLBACK_FAREWELL=5
ITEM_ATTRIBUTE_DURATION=16
local cb,actors,focus,range,messages,shops
KeywordHandler={new=function()return {reset=function()end}end}
NpcSystem={parseParameters=function()end};FocusModule={new=function()end}
NpcHandler={new=function()
 local h={talkStart={}}
 function h:isFocused(id)return focus[id] end
 function h:isInRange(id)return range[id] end
 function h:setCallback(k,f)cb[k]=f end
 function h:say(msg,id)messages[id][#messages[id]+1]=msg end
 function h:addModule()end
 function h:onCreatureAppear()end;function h:onCreatureDisappear()end;function h:onCreatureSay()end;function h:onThink()end
 return h
end}
function Player(id)return actors[id] end
function msgcontains(s,t)return s:lower():find(t,1,true)~=nil end
local proto={}
function proto:isPlayer()return self.valid end
function proto:getItemById(id,deep)assert(deep);return self.boot.id==id and self.boot or nil end
function proto:removeMoney(v)assert(v==10000);if self.cash<v then return false end self.cash=self.cash-v;return true end
function proto:addMoney(v)assert(v==10000);self.cash=self.cash+v;return true end
local boot={}
function boot:getId()return self.id end
function boot:transform(id)if self.transformFail then return false end self.id=id;return true end
function boot:hasAttribute(key)assert(key==16);return self.duration~=nil end
function boot:getAttribute(key)assert(key==16);return self.duration end
function boot:setAttribute(k,v)assert(k==16 and v==14400000);if self.fail then return false end self.duration=v;return true end
local function reset()cb,actors,focus,range,messages,shops={},{},{},{},{},{};assert(load(script))()end
local function fixture(id,cash,item,duration)
 local b=setmetatable({id=item,duration=duration},{__index=boot})
 local p=setmetatable({cash=cash,boot=b,valid=true,sandals=0},{__index=proto})
 actors[id]=p;focus[id]=true;range[id]=true;messages[id]={};cb[CALLBACK_GREET](id);return p
end
local function text(id,msg)
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 if focus[id] and range[id] then
  if msg=='sandals' then shops[id]=true;return end
  if msg=='yes' and shops[id] then shops[id]=nil;actors[id].cash=actors[id].cash-2;actors[id].sandals=actors[id].sandals+1;return end
 end
 return cb[CALLBACK_MESSAGE_DEFAULT](id,4,msg)
end
local function repair(id)text(id,'soft boots');text(id,'yes')end
local function state(p,cash,id,duration)assert(p.cash==cash and p.boot.id==id and p.boot.duration==duration)end
local n=0
reset();local p=fixture(1,10000,6530);repair(1);state(p,0,6529,14400000);n=n+1
reset();p=fixture(1,20000,6530);repair(1);text(1,'yes');repair(1);state(p,10000,6529,14400000);n=n+1
reset();p=fixture(1,10000,6529,60000);repair(1);state(p,0,6529,14400000);n=n+1
reset();p=fixture(1,10000,6529,14400000);repair(1);state(p,10000,6529,14400000);n=n+1
reset();p=fixture(1,10000,6529);repair(1);state(p,10000,6529,nil);n=n+1
reset();p=fixture(1,10000,3123);repair(1);state(p,10000,3123,nil);n=n+1
reset();p=fixture(1,9999,6530);repair(1);state(p,9999,6530,nil);n=n+1
reset();p=fixture(1,10000,0);repair(1);state(p,10000,0,nil);n=n+1
reset();p=fixture(1,10000,6530);p.boot.transformFail=true;repair(1);state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);p.boot.fail=true;repair(1);state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6529,60000);p.boot.fail=true;repair(1);state(p,10000,6529,60000);n=n+1
reset();p=fixture(1,10000,6530);text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');text(1,'yes please');text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');text(1,'weather');text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');text(1,'no');text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');cb[CALLBACK_FAREWELL](1);cb[CALLBACK_ONRELEASEFOCUS](1);cb[CALLBACK_GREET](1);text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');focus[1]=false;text(1,'yes');focus[1]=true;text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);text(1,'soft boots');p.valid=false;text(1,'yes');p.valid=true;text(1,'yes');state(p,10000,6530,nil);n=n+1
reset();p=fixture(1,10000,6530);local q=fixture(2,10000,6530);text(1,'soft boots');text(2,'yes');state(q,10000,6530,nil);text(1,' YES ');state(p,0,6529,14400000);n=n+1
reset();p=fixture(1,10002,6530);text(1,'soft boots');text(1,'sandals');text(1,'yes');text(1,'yes');state(p,10000,6530,nil);assert(p.sandals==1);n=n+1
reset();p=fixture(1,2,0);text(1,'sandals');text(1,'yes');state(p,0,0,nil);assert(p.sandals==1);n=n+1
return n

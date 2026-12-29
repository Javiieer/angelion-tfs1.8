local script=...
if arg and arg[1] then local f=assert(io.open(arg[1], "r"));script=f:read("*a");f:close() end
local cb,actors,focus,range,messages,shop
CALLBACK_CREATURE_SAY=2;CALLBACK_GREET=3;CALLBACK_FAREWELL=4;CALLBACK_ONRELEASEFOCUS=5;CALLBACK_MESSAGE_DEFAULT=6
Angelion18={client=function(i)return ({[1990]=2856,[2480]=3374})[i] end}
KeywordHandler={new=function()return {reset=function()end} end}
NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local h={talkStart={}}
 function h:isFocused(id)return focus[id] end
 function h:isInRange(id)return range[id] end
 function h:setCallback(k,f)cb[k]=f end
 function h:say(msg,id)assert(id and focus[id]);messages[id][#messages[id]+1]=msg end
 function h:addModule()end
 function h:onCreatureAppear()end;function h:onCreatureDisappear()end;function h:onCreatureSay()end;function h:onThink()end
 return h
end}
function Player(id)return actors[id] end
function msgcontains(s,t)return s:lower():find(t,1,true)~=nil end
local proto={}
function proto:isPlayer()return self.valid end
function proto:getItemCount(i)assert(i==2856);return self.box end
function proto:exchangeItemsExact(a,n,b,m)
 assert(a==2856 and n==1 and b==3374 and m==1 and self.box>=1)
 self.calls=self.calls+1
 if self.free<2500 or self.fail then return false,12 end
 self.box=self.box-1;self.helmet=self.helmet+1;self.free=self.free-2500;return true,0
end
local function reset()cb,actors,focus,range,messages,shop={},{},{},{},{},{};assert(load(script))()end
local function fixture(id,a,p,free)
 local o=setmetatable({box=a,helmet=p,free=free or 9999,valid=true,calls=0,rat=1,cash=0}, {__index=proto})
 actors[id]=o;focus[id]=true;range[id]=true;messages[id]={};cb[CALLBACK_GREET](id);return o
end
local function text(id,msg)
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 -- Native XML shop keywords dispatch before default callback.
 if focus[id] and range[id] then
  if msg=='job' then messages[id][#messages[id]+1]='I am the master of this fine {academy}';return end
  if msg=='dead rat' then shop[id]=true;return end
  if shop[id] and msg=='yes' then shop[id]=nil;actors[id].cash=actors[id].cash+2;actors[id].rat=actors[id].rat-1;return end
 end
 return cb[CALLBACK_MESSAGE_DEFAULT](id,4,msg)
end
local function state(p,a,b,c)assert(p.box==a and p.helmet==b and p.calls==c)end
local n=0
reset();local p=fixture(1,2,0);text(1,'present box');text(1,'yes');state(p,1,1,1);text(1,'present box');text(1,'yes');state(p,0,2,2);text(1,'yes');state(p,0,2,2);n=n+1
reset();p=fixture(1,0,0);text(1,'present box');text(1,'yes');state(p,0,0,0);n=n+1
reset();p=fixture(1,1,0,2499);text(1,'present box');text(1,'yes');state(p,1,0,1);assert(messages[1][2]:find('Make room',1,true));p.free=2500;text(1,'yes');state(p,1,0,1);text(1,'present box');text(1,'yes');state(p,0,1,2);n=n+1
reset();p=fixture(1,1,0,2500);text(1,'present box');text(1,'yes');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,1,5000);p.fail=true;text(1,'present box');text(1,'yes');state(p,1,1,1);p.fail=false;text(1,'present box');text(1,'yes');state(p,0,2,2);n=n+1
reset();p=fixture(1,1,0);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');text(1,'yes please');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');text(1,'no');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');cb[CALLBACK_FAREWELL](1);cb[CALLBACK_ONRELEASEFOCUS](1);cb[CALLBACK_GREET](1);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');cb[CALLBACK_GREET](1);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');focus[1]=false;text(1,'yes');focus[1]=true;text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');p.valid=false;text(1,'yes');p.valid=true;text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);local q=fixture(2,1,0);text(1,'present box');text(2,'yes');state(q,1,0,0);text(1,'yes');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,0);text(1,' Present Box ');text(1,' YES ');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,0);text(1,'dead rat');text(1,'yes');state(p,1,0,0);assert(p.cash==2 and p.rat==0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');text(1,'dead rat');text(1,'yes');text(1,'yes');state(p,1,0,0);assert(p.cash==2 and p.rat==0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');text(1,'weather');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');text(1,'job');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,98);text(1,'present box');text(1,'yes');state(p,0,99,1);n=n+1
reset();p=fixture(1,1,0);text(1,'present box');onCreatureDisappear({getId=function()return 1 end});text(1,'yes');state(p,1,0,0);n=n+1
assert(n==21)
print('PASS Seymour',n,'consent, focus, inventory, capacity, lore and rat sale')
return n

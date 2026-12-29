local script=...
local cb,actors,focus,range,messages,shop
CALLBACK_CREATURE_SAY=2;CALLBACK_GREET=3;CALLBACK_FAREWELL=4;CALLBACK_ONRELEASEFOCUS=5;CALLBACK_MESSAGE_DEFAULT=6
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2563]=3466,[8704]=7876})[i] end}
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
function proto:getItemCount(i)assert(i==3466);return self.pan end
function proto:exchangeItemsExact(a,n,b,m)
 assert(a==3466 and n==1 and b==7876 and m==1 and self.pan>=1)
 self.calls=self.calls+1
 if self.free< -1535 or self.fail then return false,12 end
 self.pan=self.pan-1;self.potion=self.potion+1;self.free=self.free+1535;return true,0
end
local function reset()cb,actors,focus,range,messages,shop={},{},{},{},{},{};assert(load(script))()end
local function fixture(id,a,p,free)
 local o=setmetatable({pan=a,potion=p,free=free or 9999,valid=true,calls=0,bread=0,cash=3}, {__index=proto})
 actors[id]=o;focus[id]=true;range[id]=true;messages[id]={};cb[CALLBACK_GREET](id);return o
end
local function text(id,msg)
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 -- Native XML shop keywords dispatch before default callback.
 if focus[id] and range[id] then
  if msg=='job' then messages[id][#messages[id]+1]='I am lacking a good pan.';return end
  if msg=='bread' then shop[id]=true;return end
  if shop[id] and msg=='yes' then shop[id]=nil;actors[id].cash=actors[id].cash-3;actors[id].bread=actors[id].bread+1;return end
 end
 return cb[CALLBACK_MESSAGE_DEFAULT](id,4,msg)
end
local function state(p,a,b,c)assert(p.pan==a and p.potion==b and p.calls==c)end
local n=0
reset();local p=fixture(1,2,0);text(1,'pan');text(1,'yes');state(p,1,1,1);text(1,'pan');text(1,'yes');state(p,0,2,2);text(1,'yes');state(p,0,2,2);n=n+1
reset();p=fixture(1,0,0);text(1,'pan');text(1,'yes');state(p,0,0,0);n=n+1
reset();p=fixture(1,1,0,-1536);text(1,'pan');text(1,'yes');state(p,1,0,1);assert(messages[1][2]:find('Make room',1,true));n=n+1
reset();p=fixture(1,1,0,-1535);text(1,'pan');text(1,'yes');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,1,5000);p.fail=true;text(1,'pan');text(1,'yes');state(p,1,1,1);p.fail=false;text(1,'pan');text(1,'yes');state(p,0,2,2);n=n+1
reset();p=fixture(1,1,0);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');text(1,'yes please');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');text(1,'no');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');cb[CALLBACK_FAREWELL](1);cb[CALLBACK_ONRELEASEFOCUS](1);cb[CALLBACK_GREET](1);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');cb[CALLBACK_GREET](1);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');focus[1]=false;text(1,'yes');focus[1]=true;text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');p.valid=false;text(1,'yes');p.valid=true;text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);local q=fixture(2,1,0);text(1,'pan');text(2,'yes');state(q,1,0,0);text(1,'yes');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,0);text(1,'I found a pan');text(1,' YES ');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,0);text(1,'bread');text(1,'yes');state(p,1,0,0);assert(p.cash==0 and p.bread==1);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');text(1,'bread');text(1,'yes');text(1,'yes');state(p,1,0,0);assert(p.cash==0 and p.bread==1);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');text(1,'weather');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0);text(1,'pan');text(1,'job');text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,98);text(1,'pan');text(1,'yes');state(p,0,99,1);n=n+1
return n

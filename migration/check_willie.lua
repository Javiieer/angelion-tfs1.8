local script=...
local callback,greet,release,pre,actors,focus,messages,inrange,shop
CALLBACK_CREATURE_SAY=4; CALLBACK_MESSAGE_DEFAULT=1; CALLBACK_GREET=2; CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2676]=3587,[2526]=3426})[i] end}
KeywordHandler={new=function()return{reset=function(_,id)shop[id]=nil end}end}
NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local h={talkStart={}}
 function h:isInRange(id)return inrange[id] end
 function h:isFocused(id)return focus[id] end
 function h:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then callback=f elseif k==CALLBACK_CREATURE_SAY then pre=f elseif k==CALLBACK_GREET then greet=f elseif k==CALLBACK_ONRELEASEFOCUS then release=f end end
 function h:say(msg,id)assert(type(msg)=='string' and focus[id]);messages[id][#messages[id]+1]=msg end
 function h:addModule()end
 function h:onCreatureAppear()end;function h:onCreatureDisappear()end;function h:onCreatureSay()end;function h:onThink()end
 return h
end}
function Player(id)return actors[id] end
function msgcontains(s,t)return s:lower():find(t:lower(),1,true)~=nil end
local proto={}
function proto:isPlayer()return self.valid end
function proto:getStorageValue(key)assert(key==64113);return self.mark end
function proto:setStorageValue(key,value)assert(key==64113 and value==1 and self.exchanged);self.mark=value end
function proto:getItemCount(i) assert(i==3587);return self.banana end
function proto:exchangeItemsExact(i,n,j,c)
 assert(i==3587 and n==1 and j==3426 and c==1 and self.banana>=1)
 self.calls=self.calls+1
 if not self.canExchange then return false,12 end
 self.banana=self.banana-1;self.shield=self.shield+1;self.exchanged=true;return true,0
end
local function reset()actors,focus,messages,inrange,shop={},{},{},{},{};assert(load(script))()end
local function fixture(id,banana,shield,mark,canExchange)
 local p=setmetatable({banana=banana,shield=shield,mark=mark,canExchange=canExchange~=false,valid=true,calls=0,buys=0},{__index=proto})
 actors[id]=p;focus[id]=true;inrange[id]=true;messages[id]={};assert(greet(id));return p
end
local function text(id,msg)
 if not pre(id,4,msg) then return end
 if not focus[id] or not inrange[id] then return end
 if shop[id] and (msg=='yes' or msg=='no') then
  shop[id]=nil;if msg=='yes' then actors[id].buys=actors[id].buys+1 end;return
 end
 if msg=='bread' then shop[id]=true;return end
 callback(id,4,msg)
end
local function ask(id)text(id,'banana');text(id,'yes')end
local function state(p,b,s,m,c)assert(p.banana==b and p.shield==s and p.mark==m and p.calls==c)end
local n=0
reset();local p=fixture(1,2,0,-1);ask(1);state(p,1,1,1,1);text(1,'yes');ask(1);state(p,1,1,1,1);n=n+1
reset();p=fixture(1,0,0,-1);ask(1);state(p,0,0,-1,0);n=n+1
reset();p=fixture(1,1,0,-1,false);ask(1);state(p,1,0,-1,1);text(1,'yes');state(p,1,0,-1,1);p.canExchange=true;ask(1);state(p,0,1,1,2);n=n+1
reset();p=fixture(1,1,1,-1,false);ask(1);state(p,1,1,-1,1);n=n+1
reset();p=fixture(1,1,1,-1);ask(1);state(p,0,2,1,1);n=n+1
reset();p=fixture(1,1,0,1);ask(1);state(p,1,0,1,0);n=n+1
reset();p=fixture(1,1,0,0);ask(1);state(p,1,0,0,0);n=n+1
for _,msg in ipairs({'no','not yes','weather','yes please','no yes','yess'})do
 reset();p=fixture(1,1,0,-1);text(1,'banana');text(1,msg);text(1,'yes');state(p,1,0,-1,0);n=n+1
end
reset();p=fixture(1,1,0,-1);text(1,'yes');state(p,1,0,-1,0);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');assert(release(1));focus[1]=false;text(1,'yes');focus[1]=true;assert(greet(1));text(1,'yes');state(p,1,0,-1,0);n=n+1
reset();p=fixture(1,1,0,-1);local other=fixture(2,1,0,-1);text(1,'banana');text(2,'yes');state(other,1,0,-1,0);text(1,'yes');state(p,0,1,1,1);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');p.mark=1;text(1,'yes');state(p,1,0,1,0);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');p.banana=0;text(1,'yes');state(p,0,0,-1,0);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');text(1,' YES ');state(p,0,1,1,1);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');text(1,'bread');text(1,'yes');text(1,'yes');state(p,1,0,-1,0);assert(p.buys==1);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'bread');ask(1);state(p,0,1,1,1);assert(p.buys==0);n=n+1
reset();p=fixture(1,1,0,1);text(1,'bread');text(1,'yes');state(p,1,0,1,0);assert(p.buys==1);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');inrange[1]=false;text(1,'yes');assert(release(1));inrange[1]=true;assert(greet(1));text(1,'yes');state(p,1,0,-1,0);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'banana');p.valid=false;text(1,'yes');state(p,1,0,-1,0);n=n+1
reset();p=fixture(1,1,0,-1);text(1,'I found a banana');text(1,'yes');state(p,0,1,1,1);n=n+1
return n

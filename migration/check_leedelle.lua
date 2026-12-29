local script=...
local cb,actors,focus,messages,shop
CALLBACK_MESSAGE_DEFAULT=1
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2103]=2984,[2468]=3362})[i] end}
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local h={}
 function h:isFocused(id)return focus[id] end
 function h:setCallback(k,f)assert(k==CALLBACK_MESSAGE_DEFAULT);cb=f end
 function h:say(msg,id)assert(id and focus[id]);messages[id][#messages[id]+1]=msg end
 function h:addModule()end
 function h:onCreatureAppear()end;function h:onCreatureDisappear()end;function h:onCreatureSay()end;function h:onThink()end
 return h
end}
function Player(id)return actors[id] end
function getPlayerItemCount(id,i)assert(i==2103);return actors[id].flower end
function msgcontains(s,t)return s:lower():find(t:lower(),1,true)~=nil end
local proto={}
function proto:isPlayer()return self.valid end
function proto:isPremium()return self.premium end
function proto:exchangeItemsExact(i,n,j,c)
 assert(i==2984 and n==1 and j==3362 and c==1 and self.flower>=1)
 self.calls=self.calls+1
 if self.capacity<1600 or self.fail then return false,12 end
 self.flower=self.flower-1;self.legs=self.legs+1;self.capacity=self.capacity-1600;return true,0
end
local function reset()actors,focus,messages,shop={},{},{},{};assert(load(script))()end
local function fixture(id,flower,legs,capacity,premium)
 local p=setmetatable({flower=flower,legs=legs,capacity=capacity,valid=true,premium=premium,calls=0,buys=0}, {__index=proto})
 actors[id]=p;focus[id]=true;messages[id]={};return p
end
local function text(id,msg)
 if not focus[id] then return cb(id,4,msg) end
 -- Mock native XML keyword/merchant dispatch, which is retained exactly.
 -- Actual native controls must still prove this precedence.
 if msg=='honey flowers' or msg=='flowers' then return end
 if msg=='dagger' then shop[id]=true;return end
 if shop[id] and msg=='yes' then shop[id]=nil;actors[id].buys=actors[id].buys+1;return end
 return cb(id,4,msg)
end
local function state(p,f,l,c)assert(p.flower==f and p.legs==l and p.calls==c)end
local n=0
reset();local p=fixture(1,2,0,5000,true);text(1,'honey flower');state(p,1,1,1);text(1,'honey flower');state(p,0,2,2);text(1,'honey flower');state(p,0,2,2);n=n+1
reset();p=fixture(1,1,0,700,true);text(1,'honey flower');state(p,1,0,1);assert(messages[1][#messages[1]]:find('Make room',1,true));n=n+1
reset();p=fixture(1,1,0,1600,true);text(1,'honey flower');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,0,1599,true);text(1,'honey flower');state(p,1,0,1);n=n+1
reset();p=fixture(1,0,0,5000,true);text(1,'honey flower');state(p,0,0,0);n=n+1
reset();p=fixture(1,1,1,5000,true);p.fail=true;text(1,'honey flower');state(p,1,1,1);p.fail=false;text(1,'honey flower');state(p,0,2,2);n=n+1
reset();p=fixture(1,1,0,5000,false);text(1,'I found a honey flower');state(p,0,1,1);n=n+1
reset();p=fixture(1,1,0,5000,true);text(1,'honey flowers');text(1,'flowers');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0,5000,true);text(1,'yes');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0,5000,true);focus[1]=false;text(1,'honey flower');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0,5000,true);p.valid=false;text(1,'honey flower');state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0,5000,true);local other=fixture(2,1,0,5000,true);text(2,'honey flower');state(other,0,1,1);state(p,1,0,0);n=n+1
reset();p=fixture(1,1,0,5000,true);text(1,'dagger');text(1,'yes');state(p,1,0,0);assert(p.buys==1);n=n+1
return n

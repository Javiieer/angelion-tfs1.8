local script=...
CALLBACK_ONRELEASEFOCUS=1;CALLBACK_MESSAGE_DEFAULT=2;MESSAGE_WALKAWAY=3;TRUE=true
local cb,actors,focus,range,messages,shops
Angelion18={environment=function()return setmetatable({}, {__index=_G})end, client=function(i)return ({[11239]=10328,[11240]=10329})[i] end}
KeywordHandler={new=function()return{}end}
NpcSystem={parseParameters=function()end}
NpcHandler={new=function()
 local h={}
 function h:isFocused(id)return focus[id] end
 function h:isInRange(id)return range[id] end
 function h:setCallback(k,f)cb[k]=f end
 function h:setMessage()end
 function h:say(line,id)messages[id][#messages[id]+1]=line end
 function h:addFocus(id)focus[id]=true end
 function h:releaseFocus(id)focus[id]=false;cb[CALLBACK_ONRELEASEFOCUS](id) end
 function h:onCreatureAppear()end
 function h:onCreatureDisappear(id)self:releaseFocus(id)end
 function h:onCreatureSay()end
 function h:onThink()end
 return h
end}
function Player(id)return actors[id] end
function getCreatureName(id)return 'Scout '..id end
function msgcontains(s,t)return s:lower():find(t,1,true)~=nil end
function openAngelionShop(h,id,items)assert(focus[id]);shops[id]=items end
local proto={}
function proto:isPlayer()return self.valid end
function proto:getStorageValue(key)assert(key==85300);return self.stage end
function proto:getItemCount(id)assert(id==10328);return self.rice end
function proto:exchangeItemsExact(a,n,b,m)
 assert(a==10328 and n==1 and b==10329 and m==10 and self.rice>=1)
 self.calls=self.calls+1
 if self.fail or self.free < -450 then return false,12 end
 self.rice=self.rice-1;self.ball=self.ball+10;self.free=self.free+450
 return true,0
end
local function reset()cb,actors,focus,range,messages,shops={},{},{},{},{},{};assert(load(script))()end
local function fixture(id,stage,rice,ball,free)
 local p=setmetatable({stage=stage,rice=rice,ball=ball,free=free or 9999,valid=true,calls=0}, {__index=proto})
 actors[id]=p;focus[id]=false;range[id]=true;messages[id]={};cb[CALLBACK_MESSAGE_DEFAULT](id,4,'hi');return p
end
local function text(id,msg)return cb[CALLBACK_MESSAGE_DEFAULT](id,4,msg)end
local function state(p,r,b,c,stage)assert(p.rice==r and p.ball==b and p.calls==c and p.stage==stage)end
local n=0
reset();local p=fixture(1,4,2,0);text(1,'rice');text(1,'yes');state(p,1,10,1,4);text(1,'rice');text(1,'yes');state(p,0,20,2,4);text(1,'yes');state(p,0,20,2,4);n=n+1
reset();p=fixture(1,3,1,0);text(1,'rice');text(1,'yes');state(p,1,0,0,3);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');p.stage=3;text(1,'yes');state(p,1,0,0,3);n=n+1
reset();p=fixture(1,4,0,0);text(1,'rice');text(1,'yes');state(p,0,0,0,4);n=n+1
reset();p=fixture(1,4,1,0,-451);text(1,'rice');text(1,'yes');state(p,1,0,1,4);assert(messages[1][3]:find('Keep your ripe rice',1,true));p.free=0;text(1,'yes');state(p,1,0,1,4);text(1,'rice');text(1,'yes');state(p,0,10,2,4);n=n+1
reset();p=fixture(1,4,1,0,-450);text(1,'rice');text(1,'yes');state(p,0,10,1,4);n=n+1
reset();p=fixture(1,4,1,95);p.fail=true;text(1,'rice');text(1,'yes');state(p,1,95,1,4);p.fail=false;text(1,'rice');text(1,'yes');state(p,0,105,2,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');text(1,'yes please');text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');text(1,'no');text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');text(1,'weather');text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');text(1,'bye');text(1,'hi');text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');cb[CALLBACK_ONRELEASEFOCUS](1);text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');onCreatureDisappear(1);text(1,'hi');text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');p.valid=false;text(1,'yes');p.valid=true;text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);local q=fixture(2,4,1,0);text(1,'rice');text(2,'yes');state(q,1,0,0,4);text(1,'yes');state(p,0,10,1,4);n=n+1
reset();p=fixture(1,4,1,5);text(1,'rice');text(1,' YES ');state(p,0,15,1,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,4,1,0);text(1,'rice');text(1,'trade');assert(#shops[1]==6 and shops[1][1].id==3600 and shops[1][1].buy==4 and shops[1][5].subType==1 and shops[1][6].subType==3);text(1,'yes');state(p,1,0,0,4);n=n+1
reset();p=fixture(1,3,1,0);text(1,'trade');assert(#shops[1]==6);state(p,1,0,0,3);n=n+1
return n

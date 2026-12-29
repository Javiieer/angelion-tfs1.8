local script=...
local callback,greet,release,pre,actors,focus,messages,inrange,shop
CALLBACK_CREATURE_SAY=4; CALLBACK_MESSAGE_DEFAULT=1; CALLBACK_GREET=2; CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2425]=3313,[5889]=5889,[5908]=5908})[i] end}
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
function proto:getStorageValue(key)assert(key==98238);return self.mark end
function proto:setStorageValue(key,value)assert(key==98238 and (value==1 or value==2 and self.exchanged));self.mark=value end
function proto:getItemCount(i) return assert(self.counts[i]) end
function proto:getFreeCapacity()return self.free or 100000 end
function proto:getCapacity()return self.cap or 100000 end
function proto:getSlotItem(slot)if slot==3 then return {getWeight=function()return 1800+self.counts[3313]*8000+self.counts[5889]*500+self.counts[5908]*100 end} end end
function proto:removeItem(i,n)
 assert(i==5889 and n==1 and self.counts[i]>=1);self.removes=self.removes+1
 if self.fail=='partial' then self.counts[i]=self.counts[i]-1;return false end
 if self.fail=='fail' then return false end
 if self.fail=='lie' then return true end
 self.counts[i]=self.counts[i]-1;return true
end
function proto:addItemExact(i,n)assert(i==5889 and n==1);self.counts[i]=self.counts[i]+n;self.refunds=self.refunds+1;return true end
function proto:exchangeItemsExact(i,n,j,c)
 assert(i==3313 and n==1 and j==5908 and c==1 and self.counts[i]>=1)
 self.exchanges=self.exchanges+1
 if not self.canExchange then return false,12 end
 self.counts[i]=self.counts[i]-1;self.counts[j]=self.counts[j]+1;self.exchanged=true;return true,0
end
local function reset()actors,focus,messages,inrange,shop={},{},{},{},{};assert(load(script))()end
local function fixture(id,lance,steel,knife,mark,canExchange)
 local p=setmetatable({counts={[3313]=lance,[5889]=steel,[5908]=knife},mark=mark,canExchange=canExchange~=false,valid=true,removes=0,exchanges=0,refunds=0,buys=0},{__index=proto})
 actors[id]=p;focus[id]=true;inrange[id]=true;messages[id]={};assert(greet(id));return p
end
local function text(id,msg)
 if not pre(id,4,msg) then return end
 if not focus[id] or not inrange[id] then return end
 if shop[id] and (msg=='yes' or msg=='no') then
  shop[id]=nil;if msg=='yes' then actors[id].buys=actors[id].buys+1 end;return
 end
 if msg=='dagger' then shop[id]=true;return end
 callback(id,4,msg)
end
local function offer(id,word)text(id,word or 'obsidian knife');text(id,'yes')end
local function state(p,l,s,k,m,r,x)assert(p.counts[3313]==l and p.counts[5889]==s and p.counts[5908]==k and p.mark==m and p.removes==r and p.exchanges==x)end
local n=0
reset();local p=fixture(1,2,2,0,-1);offer(1);state(p,2,2,0,1,0,0);offer(1);state(p,1,1,1,2,1,1);offer(1);state(p,1,1,1,2,1,1);n=n+1
reset();p=fixture(1,1,1,0,-1);text(1,'piece of draconian steel');offer(1,'piece of draconian steel');state(p,0,0,1,2,1,1);n=n+1
for _,r in ipairs({{1,0},{0,1},{0,0}})do
 reset();p=fixture(1,r[1],r[2],0,1);offer(1);state(p,r[1],r[2],0,1,0,0);n=n+1
end
for _,f in ipairs({'fail','partial','lie'})do
 reset();p=fixture(1,1,1,0,1);p.fail=f;offer(1);state(p,1,1,0,1,1,0);assert(p.refunds==(f=='partial' and 1 or 0));n=n+1
end
reset();p=fixture(1,1,1,0,1,false);offer(1);state(p,1,1,0,1,1,1);assert(p.refunds==1);p.canExchange=true;offer(1);state(p,0,0,1,2,2,2);n=n+1
reset();p=fixture(1,1,1,1,1,false);offer(1);state(p,1,1,1,1,1,1);n=n+1
reset();p=fixture(1,1,1,1,1);offer(1);state(p,0,0,2,2,1,1);n=n+1
reset();p=fixture(1,1,1,0,2);offer(1);state(p,1,1,0,2,0,0);n=n+1
for _,msg in ipairs({'no','not yes','weather','yes please','no yes','yess'})do
 reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');text(1,msg);text(1,'yes');state(p,1,1,0,1,0,0);n=n+1
end
reset();p=fixture(1,1,1,0,-1);text(1,'yes');state(p,1,1,0,-1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'yes');state(p,1,1,0,1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');assert(release(1));focus[1]=false;text(1,'yes');focus[1]=true;assert(greet(1));text(1,'yes');state(p,1,1,0,1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);local other=fixture(2,1,1,0,1);text(1,'obsidian knife');text(2,'yes');state(other,1,1,0,1,0,0);text(1,'yes');state(p,0,0,1,2,1,1);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');p.mark=2;text(1,'yes');state(p,1,1,0,2,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');p.counts[5889]=0;text(1,'yes');state(p,1,0,0,1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');text(1,' YES ');state(p,0,0,1,2,1,1);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');text(1,'dagger');text(1,'yes');text(1,'yes');state(p,1,1,0,1,0,0);assert(p.buys==1);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'dagger');offer(1);state(p,0,0,1,2,1,1);assert(p.buys==0);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');inrange[1]=false;text(1,'yes');assert(release(1));inrange[1]=true;assert(greet(1));text(1,'yes');state(p,1,1,0,1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);text(1,'obsidian knife');p.valid=false;text(1,'yes');state(p,1,1,0,1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);p.free=0;p.cap=1000;offer(1);state(p,1,1,0,1,0,0);n=n+1
reset();p=fixture(1,1,1,0,1);p.free=0;p.cap=10300;offer(1);state(p,0,0,1,2,1,1);n=n+1
return n

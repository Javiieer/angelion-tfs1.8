local script=...
local cb,actors,focus,range,messages,keywords
MESSAGE_GREET=1;CALLBACK_CREATURE_SAY=2;CALLBACK_GREET=3;CALLBACK_FAREWELL=4;CALLBACK_ONRELEASEFOCUS=5
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2177]=3061,[2205]=3089,[2168]=3052})[i] end}
KeywordHandler={new=function()
 local h={}
 function h:reset()end
 function h:addKeyword(k,f,p)keywords[k[1]]={f,p} end
 return h
end}
NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
StdModule={say=function(cid,message,keywords,parameters)messages[cid][#messages[cid]+1]=parameters.text;return true end}
NpcHandler={new=function()
 local h={talkStart={}}
 function h:isFocused(id)return focus[id] end
 function h:isInRange(id)return range[id] end
 function h:setMessage(k,m)assert(k==MESSAGE_GREET and m=='Greetings, |PLAYERNAME|.') end
 function h:setCallback(k,f)cb[k]=f end
 function h:say(msg,id)assert(id and focus[id]);messages[id][#messages[id]+1]=msg end
 function h:addModule()end
 function h:onCreatureAppear()end;function h:onCreatureDisappear()end;function h:onCreatureSay()end;function h:onThink()end
 return h
end}
function Player(id)return actors[id] end
local proto={}
function proto:isPlayer()return self.valid end
function proto:getItemCount(i)return assert(self.items[i]) end
function proto:getFreeCapacity()return math.max(0,self.cap-self.weight) end
function proto:getCapacity()return self.cap end
function proto:getSlotItem(slot)
 if slot==3 then local p=self;return {getWeight=function()return p.weight end} end
end
function proto:removeItem(i,n)
 assert(i==3061 and n==1)
 self.removes=self.removes+1
 if self.failRemove=='before' then return false end
 assert(self.items[i]>=1);self.items[i]=self.items[i]-1;self.weight=self.weight-263
 return self.failRemove~='after'
end
function proto:addItemExact(i,n)
 assert(i==3061 and n==1 and self.weight+263<=self.cap)
 self.rollbacks=self.rollbacks+1;self.items[i]=self.items[i]+n;self.weight=self.weight+263;return true
end
function proto:addItem(i,n,drop)
 assert(i==3089 and n==1 and drop==false)
 self.adds=self.adds+1
 if self.failAdd or self.weight+80>self.cap then return nil end
 local id=self.equipped and 3052 or 3089;self.equipped=true;self.items[id]=self.items[id]+1;self.weight=self.weight+80
 return {isItem=function()return true end,getId=function()return id end}
end
local function reset()cb,actors,focus,range,messages,keywords={},{},{},{},{},{};assert(load(script))()end
local function fixture(id,c,a,i,cap,weight)
 local p=setmetatable({items={[3061]=c,[3089]=a,[3052]=i},cap=cap or 9999,weight=weight or (1800+263*c+80*(a+i)),equipped=a>0,valid=true,removes=0,adds=0,rollbacks=0}, {__index=proto})
 actors[id]=p;focus[id]=true;range[id]=true;messages[id]={};cb[CALLBACK_GREET](id);return p
end
local function text(id,msg)
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 for k,v in pairs(keywords) do if msg:lower():find(k,1,true) then return v[1](id,msg,{k},v[2]) end end
end
local function state(p,c,a,i,r,ad,rb)
 assert(p.items[3061]==c and p.items[3089]==a and p.items[3052]==i and p.removes==r and p.adds==ad and p.rollbacks==rb)
end
local n=0
reset();local p=fixture(1,2,0,0);text(1,'life crystal');assert(messages[1][1]:find('If you want to trade',1,true));text(1,'trade');text(1,'yes');state(p,1,1,0,1,1,0);text(1,'trade');text(1,'yes');state(p,0,1,1,2,2,0);text(1,'yes');state(p,0,1,1,2,2,0);n=n+1
reset();p=fixture(1,0,0,0);text(1,'trade');text(1,'yes');state(p,0,0,0,0,0,0);assert(messages[1][2]=='You do not have the item I need!');n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');text(1,'yes please');text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');text(1,'no');text(1,'yes');state(p,1,0,0,0,0,0);assert(messages[1][2]=='Ok then.');n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');cb[CALLBACK_ONRELEASEFOCUS](1);cb[CALLBACK_GREET](1);text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');cb[CALLBACK_FAREWELL](1);text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,1);text(1,'trade');text(1,'  YES  ');state(p,0,1,1,1,1,0);n=n+1
reset();p=fixture(1,1,1,0);text(1,'trade');text(1,'yes');state(p,0,1,1,1,1,0);n=n+1
reset();p=fixture(1,1,0,0,2063);text(1,'trade');text(1,'yes');state(p,0,1,0,1,1,0);n=n+1
reset();p=fixture(1,1,0,0,2062);text(1,'trade');text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);p.failAdd=true;text(1,'trade');text(1,'yes');state(p,1,0,0,1,1,1);assert(messages[1][2]=='Make room for your life ring first.');n=n+1
reset();p=fixture(1,1,1,1);p.failAdd=true;text(1,'trade');text(1,'yes');state(p,1,1,1,1,1,1);n=n+1
reset();p=fixture(1,1,0,0);p.failRemove='before';text(1,'trade');text(1,'yes');state(p,1,0,0,1,0,0);n=n+1
reset();p=fixture(1,1,0,0);p.failRemove='after';text(1,'trade');text(1,'yes');state(p,1,0,0,1,0,1);n=n+1
reset();p=fixture(1,1,0,0);local q=fixture(2,1,0,0);text(1,'trade');text(2,'yes');state(q,1,0,0,0,0,0);text(1,'yes');state(p,0,1,0,1,1,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');focus[1]=false;text(1,'yes');focus[1]=true;text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');p.valid=false;text(1,'yes');p.valid=true;text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
reset();p=fixture(1,1,0,0);text(1,'trade');text(1,'life crystal');text(1,'yes');state(p,1,0,0,0,0,0);n=n+1
return n

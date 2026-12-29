local script=...
local cb,actors,focus,range,messages,keywords,created,lastActor
MESSAGE_GREET=1;CALLBACK_CREATURE_SAY=2;CALLBACK_GREET=3;CALLBACK_FAREWELL=4;CALLBACK_ONRELEASEFOCUS=5
RETURNVALUE_NOERROR=0
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2148]=3031,[2152]=3035,[2160]=3043,[2088]=2969})[i] end}
KeywordHandler={new=function()
 local h={}
 function h:reset()end
 function h:addKeyword(k,f,p)keywords[k[1]]={f,p} end
 return h
end}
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
local proto={}
local worth={[3031]=1,[3035]=100,[3043]=10000}
function proto:isPlayer()return self.valid end
function proto:getItemCount(i)if i==2969 then return #self.keys end;return assert(self.coins[i]) end
function proto:weight()return 1800+10*(self.coins[3031]+self.coins[3035]+self.coins[3043])+100*#self.keys end
function proto:getFreeCapacity()return math.max(0,self.cap-self:weight()) end
function proto:getCapacity()return self.cap end
function proto:getSlotItem(slot)
 if slot==3 then local p=self;return {getWeight=function()return p:weight() end} end
end
function proto:removeItem(i,n)
 assert(n>0 and self.coins[i]>=n)
 self.removes=self.removes+1
 if self.failRemove==self.removes and self.failBefore then return false end
 self.coins[i]=self.coins[i]-n
 return self.failRemove~=self.removes
end
function proto:addItemExact(i,n)
 assert(worth[i] and n>0)
 self.adds=self.adds+1
 if self.failChange==self.adds or self:weight()+10*n>self.cap then return false end
 self.coins[i]=self.coins[i]+n;return true
end
function proto:addItemEx(key,drop)
 assert(drop==false and key.aid==3033 and not key.owner)
 self.keyAdds=self.keyAdds+1
 if self.failKey or self:weight()+100>self.cap then return 12 end
 self.keys[#self.keys+1]=key;key.owner=self
 if self.corruptAid then key.aid=0 end
 return RETURNVALUE_NOERROR
end
Game={createItem=function(id,n)
 assert(id==2969 and n==1)
 if lastActor and lastActor.failCreate then return nil end
 local key={aid=0}
 function key:setActionId(a)if lastActor and lastActor.failTag then return false end;self.aid=a;return true end
 function key:getActionId()return self.aid end
 function key:remove()
  assert(self.owner,'VirtualCylinder removal prohibited')
  for k,v in ipairs(self.owner.keys) do if v==self then table.remove(self.owner.keys,k);self.owner=nil;self.removed=true;return true end end
  return false
 end
 created[#created+1]=key;return key
end}
local function reset()cb,actors,focus,range,messages,keywords,created={},{},{},{},{},{},{};lastActor=nil;assert(load(script))()end
local function fixture(id,g,p,c,cap,keys,bank)
 local x=setmetatable({coins={[3031]=g,[3035]=p,[3043]=c},cap=cap or 99999,keys=keys or {},bank=bank or 0,valid=true,removes=0,adds=0,keyAdds=0}, {__index=proto})
 actors[id]=x;focus[id]=true;range[id]=true;messages[id]={};cb[CALLBACK_GREET](id);return x
end
local function text(id,msg)
 lastActor=actors[id]
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 for k,v in pairs(keywords) do if msg:lower():find(k,1,true) then return v[1](id,msg,{k},v[2]) end end
end
local function state(p,g,pl,c,k)
 assert(p.coins[3031]==g and p.coins[3035]==pl and p.coins[3043]==c and #p.keys==k)
end
local function buy(id)text(id,'key');text(id,'yes')end
local n=0
reset();local p=fixture(1,50,0,0);buy(1);state(p,0,0,0,1);assert(p.keys[1].aid==3033 and messages[1][2]=='Here it is.');n=n+1
reset();p=fixture(1,100,0,0);buy(1);buy(1);state(p,0,0,0,2);assert(p.keys[1]~=p.keys[2] and p.keys[1].aid==3033 and p.keys[2].aid==3033);n=n+1
reset();p=fixture(1,100,0,0);buy(1);text(1,'yes');state(p,50,0,0,1);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');text(1,'yes please');text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');text(1,'no');text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');cb[CALLBACK_ONRELEASEFOCUS](1);cb[CALLBACK_GREET](1);text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');cb[CALLBACK_FAREWELL](1);text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,49,0,0);buy(1);state(p,49,0,0,0);assert(messages[1][2]=='You do not have enough gold.');n=n+1
reset();p=fixture(1,0,0,0,nil,nil,1000);buy(1);state(p,0,0,0,0);assert(p.bank==1000);n=n+1
reset();p=fixture(1,0,1,0);buy(1);state(p,50,0,0,1);n=n+1
reset();p=fixture(1,20,1,0);buy(1);state(p,70,0,0,1);n=n+1
reset();p=fixture(1,0,0,1);buy(1);state(p,50,99,0,1);n=n+1
reset();p=fixture(1,51,2,1);buy(1);state(p,1,2,1,1);n=n+1
reset();p=fixture(1,50,0,0,1800);buy(1);state(p,50,0,0,0);assert(p.removes==0 and #created==0);n=n+1
reset();p=fixture(1,50,0,0,2300);buy(1);state(p,0,0,0,1);n=n+1
reset();p=fixture(1,0,1,0,1900);buy(1);state(p,0,1,0,0);assert(#created==1 and created[1].owner==nil and not created[1].removed and p.adds==2);n=n+1
reset();p=fixture(1,50,0,0);p.failKey=true;buy(1);state(p,50,0,0,0);assert(created[1].owner==nil and not created[1].removed);n=n+1
reset();local old={aid=3033,marker='old'};p=fixture(1,0,1,0,nil,{old});p.failKey=true;buy(1);state(p,0,1,0,1);assert(p.keys[1]==old and not old.removed);n=n+1
reset();old={aid=9999,marker='old'};p=fixture(1,50,0,0,nil,{old});buy(1);state(p,0,0,0,2);assert(p.keys[1]==old and old.aid==9999 and p.keys[2].aid==3033);n=n+1
reset();old={aid=3033};p=fixture(1,50,0,0,nil,{old});p.corruptAid=true;buy(1);state(p,50,0,0,1);assert(p.keys[1]==old and created[1].removed);n=n+1
reset();p=fixture(1,20,1,0);p.failRemove=2;p.failBefore=true;buy(1);state(p,20,1,0,0);n=n+1
reset();p=fixture(1,20,1,0);p.failRemove=2;buy(1);state(p,20,1,0,0);n=n+1
reset();p=fixture(1,50,0,0);p.failRemove=1;buy(1);state(p,50,0,0,0);n=n+1
reset();p=fixture(1,0,0,1);p.failChange=2;buy(1);state(p,0,0,1,0);n=n+1
reset();p=fixture(1,50,0,0);p.failTag=true;buy(1);state(p,50,0,0,0);assert(p.removes==0);n=n+1
reset();p=fixture(1,50,0,0);p.failCreate=true;buy(1);state(p,50,0,0,0);assert(p.removes==0);n=n+1
reset();p=fixture(1,50,0,0);local q=fixture(2,50,0,0);text(1,'key');text(2,'yes');state(q,50,0,0,0);text(1,'yes');state(p,0,0,0,1);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');focus[1]=false;text(1,'yes');focus[1]=true;text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');p.valid=false;text(1,'yes');p.valid=true;text(1,'yes');state(p,50,0,0,0);n=n+1
reset();p=fixture(1,50,0,0);text(1,'key');text(1,'weather');text(1,'yes');state(p,50,0,0,0);n=n+1
return n

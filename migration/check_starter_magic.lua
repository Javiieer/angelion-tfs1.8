local script=...
CALLBACK_CREATURE_SAY=1;CALLBACK_GREET=2;CALLBACK_FAREWELL=3;CALLBACK_ONRELEASEFOCUS=4;CALLBACK_MESSAGE_DEFAULT=5;RETURNVALUE_NOERROR=0
local cb,actors,focus,range,messages,shop
Angelion18={client=function(i)return ({[2190]=3074,[2182]=3066})[i] end}
ItemType=function(i)return {getName=function()return assert(({[3074]='wand of vortex',[3066]='snakebite rod'})[i])end}end
function Player(id)return actors[id]end
function selfSay(s,id)messages[id][#messages[id]+1]=s end
function msgcontains(s,k)return s:lower():find(k,1,true)~=nil end
FocusModule={new=function()end}
local proto={}
function proto:isPlayer()return self.valid end
function proto:isSorcerer()return self.voc==1 or self.voc==5 end
function proto:isDruid()return self.voc==2 or self.voc==6 end
function proto:getVocation()return {getId=function()return self.voc end}end
function proto:getStorageValue(k)assert(k==30002);return self.claim end
function proto:setStorageValue(k,v)
 assert(k==30002);self.writes=self.writes+1
 if self.storageFail and v==1 then return false end
 if self.storageInconsistent and v==1 then self.claim=2;return true end
 self.claim=v or -1;return true
end
function proto:getItemCount(i)return self.items[i] or 0 end
function proto:addItemEx(reward,drop)
 assert(drop==false and reward.owner==nil)
 self.additions=self.additions+1
 if self.full then return 1 end
 reward.owner=self;self.items[reward.id]=(self.items[reward.id] or 0)+1
 return RETURNVALUE_NOERROR
end
local createFail=false
Game={createItem=function(i,n)
 assert((i==3074 or i==3066) and n==1)
 if createFail then return nil end
 local o={id=i}
 function o:remove()assert(self.owner);self.owner.items[i]=self.owner.items[i]-1;self.owner=nil;return true end
 return o
end}
local function reset()
 cb,actors,focus,range,messages,shop={},{},{},{},{},{};createFail=false
 keywordHandler={reset=function()end}
 npcHandler={talkStart={}}
 function npcHandler:isFocused(id)return focus[id] end
 function npcHandler:isInRange(id)return range[id] end
 function npcHandler:say(s,id)selfSay(s,id)end
 function npcHandler:setCallback(k,f)cb[k]=f end
 function npcHandler:addModule()end
 assert(load(script))()
end
local function fixture(id,voc,claim,existing)
 local p=setmetatable({voc=voc,claim=claim or -1,valid=true,items=existing or {},writes=0,additions=0,cash=20},{__index=proto})
 actors[id]=p;focus[id]=true;range[id]=true;messages[id]={};cb[CALLBACK_GREET](id);return p
end
local function text(id,msg)
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 if focus[id] and range[id] then
  if msg=='small health' then shop[id]=true;return end
  if msg=='yes' and shop[id] then shop[id]=nil;actors[id].cash=0;actors[id].items[7876]=1;return end
 end
 return cb[CALLBACK_MESSAGE_DEFAULT](id,4,msg)
end
local function state(p,w,r,c,adds,writes)
 assert(p:getItemCount(3074)==w and p:getItemCount(3066)==r and p.claim==c and p.additions==adds and p.writes==writes)
end
local function claim(id,word)text(id,word or 'first wand');text(id,'yes')end
local n=0
for _,v in ipairs({1,2,5,6}) do
 reset();local p=fixture(1,v);claim(1,(v==2 or v==6) and 'first rod' or 'first wand')
 local w=(v==1 or v==5) and 1 or 0;local r=1-w
 state(p,w,r,1,1,1);claim(1);state(p,w,r,1,1,1);n=n+1
end
reset();local p=fixture(1,4);claim(1);state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,0);claim(1);state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1,1);claim(1);state(p,0,0,1,0,0);n=n+1
reset();p=fixture(1,1,0);claim(1);state(p,0,0,0,0,0);n=n+1
reset();p=fixture(1,1);p.full=true;claim(1);state(p,0,0,-1,1,0);p.full=false;text(1,'yes');state(p,0,0,-1,1,0);claim(1);state(p,1,0,1,2,1);n=n+1
reset();p=fixture(1,1);createFail=true;claim(1);state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1,-1,{[3074]=1});p.storageFail=true;claim(1);state(p,1,0,-1,1,1);n=n+1
reset();p=fixture(1,2,-1,{[3066]=1});p.storageInconsistent=true;claim(1);state(p,0,1,-1,1,2);n=n+1
reset();p=fixture(1,1,-1,{[3074]=1});claim(1);state(p,2,0,1,1,1);n=n+1
reset();p=fixture(1,1);text(1,'first wand');text(1,'yes please');text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');text(1,'weather');text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');text(1,'no');text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');cb[CALLBACK_FAREWELL](1);cb[CALLBACK_ONRELEASEFOCUS](1);cb[CALLBACK_GREET](1);text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');focus[1]=false;text(1,'yes');focus[1]=true;text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');range[1]=false;text(1,'yes');range[1]=true;text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');p.voc=2;text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'first wand');p.claim=1;text(1,'yes');state(p,0,0,1,0,0);n=n+1
reset();p=fixture(1,1);text(1,'yes');state(p,0,0,-1,0,0);n=n+1
reset();p=fixture(1,1);local q=fixture(2,2);text(1,'first wand');text(2,'yes');state(q,0,0,-1,0,0);text(1,' YES ');state(p,1,0,1,1,1);n=n+1
reset();p=fixture(1,1);text(1,'first wand');text(1,'small health');text(1,'yes');text(1,'yes');state(p,0,0,-1,0,0);assert(p.cash==0 and p.items[7876]==1);n=n+1
reset();p=fixture(1,1);text(1,'small health');text(1,'yes');state(p,0,0,-1,0,0);assert(p.cash==0 and p.items[7876]==1);n=n+1
return n

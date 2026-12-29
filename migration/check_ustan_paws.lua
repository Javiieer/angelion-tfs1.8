local script=...
local cb,greet,release,pre,actors,focus,messages,inrange,shop,handler
CALLBACK_CREATURE_SAY=4;CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return i end}
KeywordHandler={new=function()return{reset=function(_,id)shop[id]=nil end}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={talkStart={}};handler=n
 function n:isInRange(id)return inrange[id] end
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then cb=f elseif k==CALLBACK_CREATURE_SAY then pre=f elseif k==CALLBACK_GREET then greet=f elseif k==CALLBACK_ONRELEASEFOCUS then release=f end end
 function n:say(msg,id)assert(type(msg)=='string' and focus[id]);messages[id][#messages[id]+1]=msg end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function msgcontains(s,t)return s:lower():find(t:lower(),1,true)~=nil end
function Player(id)return actors[id] end


CONST_ME_MAGIC_GREEN=18

CONST_ME_MAGIC_GREEN=18
local types={{5896,50},{5897,50}}
local proto={}
function proto:isPlayer()return true end
function proto:getSex()return self.sex end
function proto:getStorageValue(k)assert(k==12004);return self.mark end
function proto:setStorageValue(k,v)assert(k==12004 and v==3 and self:hasOutfit(self.sex==1 and 144 or 148,1));self.mark=v end
function proto:hasOutfit(look,ad)if ad==0 then return self.base end;return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)error('donor acquisition has no premium gate') end
function proto:getItemCount(i)return assert(self.items[i]) end
function proto:removeItem(i,n)
 self.charges=self.charges+1
 if self.fail==i then if self.partial then self.items[i]=self.items[i]-1 end;return false end
 if self.lie==i then return true end
 assert(self.items[i]>=n);self.items[i]=self.items[i]-n;return true
end
function proto:addOutfitAddon(look,ad)assert(ad==1 and look==(self.sex==1 and 144 or 148));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(n>0);self.items[i]=self.items[i]+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==18);self.effects=self.effects+1 end}end
local function reset()actors,focus,messages,inrange,shop={},{},{},{},{};assert(load(script))()end
local function fixture(id,sex,sets,mark,own,cross)
 local p=setmetatable({sex=sex,items={},mark=mark,outfit={[sex==1 and 144 or 148]=own or 0,[sex==1 and 148 or 144]=cross or 0},base=true,grantOK=true,charges=0,refunds=0,effects=0,sales=0,gold=0},{__index=proto})
 for _,r in ipairs(types)do p.items[r[1]]=r[2]*sets end
 actors[id]=p;focus[id]=true;inrange[id]=true;messages[id]={};assert(greet(id));return p
end
-- Reproduce native dispatch ordering: pre callback before default; literal
-- shop substring prior to default. Native sale accounting modeled separately.
local function text(id,msg)
 if not pre(id,4,msg) then return end
 if not focus[id] or not inrange[id] then return end
 if shop[id] and (msg=='yes' or msg=='no') then
  local item=shop[id];shop[id]=nil
  if msg=='yes' then local p=actors[id];p.items[item]=p.items[item]-1;p.sales=p.sales+1;p.gold=p.gold+(item==5896 and 10 or 7)end
  return
 end
 if msg:find('bear paw',1,true) or msg:find('wolf paw',1,true) then shop[id]=msg:find('bear paw',1,true) and 5896 or 5897;return end
 cb(id,4,msg)
end
local function offer(id)text(id,'addon');text(id,'bear paws');text(id,'yes')end
local function state(p,sets,mark,bits,charges)
 for _,r in ipairs(types)do assert(p.items[r[1]]==r[2]*sets,r[1])end
 assert(p.mark==mark and p.outfit[p.sex==1 and 144 or 148]==bits and p.charges==charges and p.sales==0)
end
local n=0
for sex=0,1 do
 reset();local p=fixture(1,sex,2,-1);offer(1);state(p,1,3,1,2);assert(p.effects==1);text(1,'yes');text(1,'addon');text(1,'yes');state(p,1,3,1,2);n=n+1
end
for _,r in ipairs(types)do
 reset();local p=fixture(1,1,1,-1);p.items[r[1]]=r[2]-1;offer(1);assert(p.items[r[1]]==r[2]-1 and p.charges==0 and p.mark==-1);n=n+1
end
for k,r in ipairs(types)do
 reset();local p=fixture(1,1,1,-1);p.fail=r[1];offer(1);state(p,1,-1,0,k);assert(p.refunds==k-1);n=n+1
 reset();p=fixture(1,1,1,-1);p.fail=r[1];p.partial=true;offer(1);state(p,1,-1,0,k);assert(p.refunds==k);n=n+1
 reset();p=fixture(1,1,1,-1);p.lie=r[1];offer(1);state(p,1,-1,0,k);assert(p.refunds==k-1);n=n+1
end
reset();local p=fixture(1,1,1,3,1);text(1,'addon');text(1,'yes');state(p,1,3,1,0);n=n+1
reset();p=fixture(1,1,1,-1,1);text(1,'addon');text(1,'yes');state(p,1,-1,1,0);n=n+1
reset();p=fixture(1,1,1,3,0);text(1,'addon');text(1,'yes');state(p,1,3,0,0);n=n+1
reset();p=fixture(1,1,1,-1,0,1);text(1,'addon');text(1,'yes');state(p,1,-1,0,0);assert(p.outfit[148]==1);n=n+1
reset();p=fixture(1,1,1,-1,2);offer(1);state(p,0,3,3,2);n=n+1
reset();p=fixture(1,1,1,-1);p.base=false;offer(1);state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);p.grantOK=false;offer(1);state(p,1,-1,0,2);assert(p.refunds==2 and p.effects==0);n=n+1
for _,msg in ipairs({'no','not yes','weather','yes please'})do
 reset();p=fixture(1,1,1,-1);text(1,'addon');text(1,'bear paws');text(1,msg);text(1,'yes');state(p,1,-1,0,0);n=n+1
end
reset();p=fixture(1,1,1,-1);text(1,'addon');text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);text(1,'addon');text(1,'bear paws');assert(release(1));focus[1]=false;text(1,'yes');focus[1]=true;assert(greet(1));text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);local other=fixture(2,0,1,-1);text(1,'addon');text(1,'bear paws');text(2,'yes');state(other,1,-1,0,0);text(1,'yes');state(p,0,3,1,2);n=n+1
reset();p=fixture(1,1,1,-1);text(1,'addon');text(1,'bear paws');p.mark=3;text(1,'yes');state(p,1,3,0,0);n=n+1
reset();p=fixture(1,1,1,-1);text(1,'addon');text(1,'bear paws');text(1,' YES ');state(p,0,3,1,2);n=n+1
for _,msg in ipairs({'bear paw','wolf paw','bear paws'})do
 reset();p=fixture(1,1,1,-1);text(1,msg);text(1,'yes');text(1,'yes')
 local item=msg=='wolf paw' and 5897 or 5896;assert(p.items[item]==49 and p.sales==1 and p.gold==(item==5897 and 7 or 10) and p.mark==-1 and p.charges==0);n=n+1
end
reset();p=fixture(1,1,1,-1);text(1,'addon');text(1,'bear paws');text(1,'bear paw');text(1,'yes');text(1,'yes');assert(p.items[5896]==49 and p.items[5897]==50 and p.sales==1 and p.mark==-1 and p.gold==10);n=n+1
reset();p=fixture(1,1,1,-1);text(1,'bear paw');offer(1);state(p,0,3,1,2);n=n+1
reset();p=fixture(1,1,1,-1);text(1,'addon');inrange[1]=false;text(1,'bear paws');inrange[1]=true;assert(release(1));assert(greet(1));text(1,'yes');state(p,1,-1,0,0);n=n+1
return n

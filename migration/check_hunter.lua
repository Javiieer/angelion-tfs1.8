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




local materials={{5947,1},{5876,100},{5948,100},{5891,5},{5887,1},{5888,1},{5889,1},{5875,1}}
local proto={}
function proto:isPlayer()return true end
function proto:getSex()return self.sex end
function proto:isPremium()return self.premium end
function proto:getStorageValue(k)return self.flags[k] or -1 end
function proto:setStorageValue(k,v)
 assert((k==22003 or k==22004) and v==1)
 local bit=k==22003 and 1 or 2;bit=self.sex==1 and bit or 3-bit
 assert(self:hasOutfit(self.sex==1 and 129 or 137,bit));self.flags[k]=v
end
function proto:hasOutfit(look,ad)return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)return self.base and ad==0 and look==(self.sex==1 and 129 or 137)end
function proto:getItemCount(i)return assert(self.items[i])end
function proto:removeItem(i,n)
 self.charges=self.charges+1
 if self.fail==i then if self.partial then self.items[i]=self.items[i]-1 end;return false end
 if self.lie==i then return true end
 assert(self.items[i]>=n);self.items[i]=self.items[i]-n;return true
end
function proto:addOutfitAddon(look,ad)assert((ad==1 or ad==2) and look==(self.sex==1 and 129 or 137));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(n>0);self.items[i]=self.items[i]+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==13);self.effects=self.effects+1 end}end
local function reset()actors,focus,messages,inrange,shop={},{},{},{},{};assert(load(script))()end
local function fixture(id,sex,sets,mark,own,cross,premium,key)
 local p=setmetatable({sex=sex,items={},flags={[key]=mark},outfit={[sex==1 and 129 or 137]=own or 0,[sex==1 and 137 or 129]=cross or 0},base=true,premium=premium~=false,grantOK=true,charges=0,refunds=0,effects=0,sales=0,gold=0},{__index=proto})
 for _,r in ipairs(materials)do p.items[r[1]]=r[2]*sets end
 actors[id]=p;focus[id]=true;inrange[id]=true;messages[id]={};assert(greet(id));return p
end
local function text(id,msg)
 if not pre(id,4,msg) then return end
 if not focus[id] or not inrange[id] then return end
 if shop[id] and (msg=='yes' or msg=='no') then
  shop[id]=nil;if msg=='yes' then local p=actors[id];p.sales=p.sales+1;p.items[5875]=p.items[5875]-1;p.gold=p.gold+2000 end;return
 end
 if msg=='sniper gloves' or msg=='sell sniper gloves' then shop[id]=true;return end
 cb(id,4,msg)
end
local n=0
for _,key in ipairs({22003,22004})do
 local types=key==22003 and {{5947,1},{5876,100},{5948,100},{5891,5},{5887,1},{5888,1},{5889,1}} or {{5875,1}}
 local word=key==22003 and 'hooded cloak' or 'second'
 local function offer(id)text(id,word);text(id,'yes')end
 local function state(p,sets,mark,bits,charges)
  for _,r in ipairs(types)do assert(p.items[r[1]]==r[2]*sets,r[1])end
  assert(p:getStorageValue(key)==mark and p.outfit[p.sex==1 and 129 or 137]==bits and p.charges==charges)
 end
 for sex=0,1 do
  local maleBit=key==22003 and 1 or 2;local bit=sex==1 and maleBit or 3-maleBit
  reset();local p=fixture(1,sex,2,-1,0,0,true,key);offer(1);state(p,1,1,bit,#types);text(1,'yes');offer(1);state(p,1,1,bit,#types);n=n+1
  reset();p=fixture(1,sex,1,-1,bit,0,true,key);offer(1);state(p,1,-1,bit,0);n=n+1
  reset();p=fixture(1,sex,1,-1,0,3-bit,true,key);offer(1);state(p,1,-1,0,0);n=n+1
  reset();p=fixture(1,sex,1,-1,0,bit,true,key);offer(1);state(p,0,1,bit,#types);assert(p.outfit[sex==1 and 137 or 129]==bit);n=n+1
  reset();p=fixture(1,sex,1,-1,3-bit,0,true,key);p.flags[44007-key]=1;offer(1);state(p,0,1,3,#types);assert(p.flags[44007-key]==1);n=n+1
  for idx,r in ipairs(types)do
   reset();p=fixture(1,sex,1,-1,0,0,true,key);p.items[r[1]]=r[2]-1;offer(1);assert(p.charges==0 and p:getStorageValue(key)==-1);n=n+1
   for _,mode in ipairs({'fail','partial','lie'})do
    reset();p=fixture(1,sex,1,-1,0,0,true,key);if mode=='partial' then p.fail=r[1];p.partial=true else p[mode]=r[1]end;offer(1);state(p,1,-1,0,idx);assert(p.refunds==idx-(mode=='partial' and 0 or 1));n=n+1
   end
  end
  reset();p=fixture(1,sex,1,-1,0,0,false,key);offer(1);state(p,1,-1,0,0);n=n+1
  reset();p=fixture(1,sex,1,1,0,0,true,key);offer(1);state(p,1,1,0,0);n=n+1
  reset();p=fixture(1,sex,1,-1,0,0,true,key);p.grantOK=false;offer(1);state(p,1,-1,0,#types);assert(p.refunds==#types);n=n+1
 end
 for _,msg in ipairs({'no','not yes','weather','yes please'})do
  reset();local p=fixture(1,1,1,-1,0,0,true,key);text(1,word);text(1,msg);text(1,'yes');state(p,1,-1,0,0);n=n+1
 end
 reset();local p=fixture(1,1,1,-1,0,0,true,key);text(1,word);text(1,' YES ');state(p,0,1,key==22003 and 1 or 2,#types);n=n+1
 reset();p=fixture(1,1,1,-1,0,0,true,key);local b=fixture(2,0,1,-1,0,0,true,key);text(1,word);text(2,'yes');state(b,1,-1,0,0);text(1,'yes');state(p,0,1,key==22003 and 1 or 2,#types);n=n+1
 reset();p=fixture(1,1,1,-1,0,0,true,key);text(1,word);assert(release(1));focus[1]=false;text(1,'yes');focus[1]=true;assert(greet(1));text(1,'yes');state(p,1,-1,0,0);n=n+1
 reset();p=fixture(1,1,1,-1,0,0,true,key);text(1,key==22003 and 'second' or 'hooded cloak');offer(1);state(p,0,1,key==22003 and 1 or 2,#types);assert(p:getStorageValue(44007-key)==-1);n=n+1
end
for _,word in ipairs({'second addon','addon gloves'})do
 reset();local p=fixture(1,1,1,-1,0,0,true,22004);text(1,word);text(1,'yes');assert(p.flags[22004]==1 and p.outfit[129]==2 and p.items[5875]==0 and p.sales==0);n=n+1
end
for _,word in ipairs({'sniper gloves','sell sniper gloves'})do
 reset();local p=fixture(1,1,1,-1,0,0,true,22004);text(1,word);text(1,'yes');assert(p.flags[22004]==-1 and p.outfit[129]==0 and p.items[5875]==0 and p.sales==1 and p.gold==2000);n=n+1
end
reset();local p=fixture(1,1,1,-1,0,0,true,22004);text(1,'second');text(1,'sniper gloves');text(1,'yes');text(1,'yes');assert(p.flags[22004]==-1 and p.outfit[129]==0 and p.items[5875]==0 and p.sales==1 and p.gold==2000);n=n+1
return n

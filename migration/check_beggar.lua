local script,bit,key,male,female,types,word,price=...
local cb,greet,release,pre,actors,focus,messages,inrange,shop,handler,keyAccept
CALLBACK_CREATURE_SAY=4;CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return ({[2148]=3031,[2152]=3035,[2160]=3043})[i] or i end}
StdModule={say=function()end}
KeywordHandler={new=function()return{reset=function(_,id)shop[id]=nil end,addKeyword=function(_,words)
 assert(words[1]=='key')
 return {addChildKeyword=function(_,w,callback)if w[1]=='yes' then keyAccept=callback end end}
end}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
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



local siblingKey=44059-key
function getPlayerItemCount(cid,i)return actors[cid].items[Angelion18.client(i)] or 0 end
function doPlayerRemoveMoney(cid,n)assert(n==800);local p=actors[cid];if p.items[3035]<8 then return false end;p.items[3035]=p.items[3035]-8;return true end
function getPlayerGUID(cid)return cid end
function doPlayerAddItem(cid,i,n)assert(i==2087 and n==1);actors[cid].keyCount=(actors[cid].keyCount or 0)+1;return cid end
function doSetItemActionId(cid,aid)assert(aid==3940);actors[cid].keyAid=aid end
local proto={}
function proto:isPlayer()return true end
function proto:getSex()return self.sex end
function proto:isPremium()return self.premium end
function proto:getStorageValue(k)return self.flags[k] or -1 end
function proto:setStorageValue(k,v)assert(k==key and v==1 and self:hasOutfit(self.sex==1 and male or female,bit));self.flags[k]=v end
function proto:hasOutfit(look,ad)if ad==0 then return self.base and look==(self.sex==1 and male or female) end;return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)return (self.access or self.base) and ad==0 and look==(self.sex==1 and male or female)end
function proto:getItemCount(i)return assert(self.items[i]) end
function proto:removeItem(i,n)
 self.charges=self.charges+1
 if self.fail==i then if self.partial then self.items[i]=self.items[i]-1 end;return false end
 if self.lie==i then return true end
 assert(self.items[i]>=n);self.items[i]=self.items[i]-n;return true
end
function proto:addOutfitAddon(look,ad)assert(self.base and ad==bit and look==(self.sex==1 and male or female));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(n>0);self.items[i]=self.items[i]+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==13);self.effects=self.effects+1 end}end
local function reset()actors,focus,messages,inrange,shop={},{},{},{},{};assert(load(script))()end
local function fixture(id,sex,sets,mark,own,cross,premium)
 local p=setmetatable({sex=sex,items={},flags={[key]=mark},outfit={[sex==1 and male or female]=own or 0,[sex==1 and female or male]=cross or 0},base=true,premium=premium~=false,grantOK=true,charges=0,refunds=0,effects=0,sales=0},{__index=proto})
 for _,r in ipairs(types)do p.items[r[1]]=r[2]*sets end
 p.items[3043]=2*sets;p.initialCoins=2*sets;p.items[3035]=0;p.items[3031]=0
 actors[id]=p;focus[id]=true;inrange[id]=true;messages[id]={};assert(greet(id));return p
end
local function text(id,msg)
 if not pre(id,4,msg) then return end
 if not focus[id] or not inrange[id] then return end
 if shop[id] and (msg=='yes' or msg=='no') then
  shop[id]=nil;if msg=='yes' then keyAccept(id,msg) end;return
 end
 if msg=='key' then shop[id]=true;return end
 cb(id,4,msg)
end
local function offer(id)text(id,word);text(id,'yes')end
local function state(p,sets,mark,bits,charges)
 for _,r in ipairs(types)do assert(p.items[r[1]]==r[2]*sets,r[1])end
 assert(p.items[3043]==(price>0 and 2*sets or p.initialCoins) and p.items[3035]==0 and p.items[3031]==0)
 assert(p:getStorageValue(key)==mark and p.outfit[p.sex==1 and male or female]==bits and p.charges==charges)
end
local n=0
for sex=0,1 do
 reset();local p=fixture(1,sex,2,-1);offer(1);state(p,1,1,bit,#types+(price>0 and 1 or 0));assert(p.effects==1);text(1,'yes');offer(1);state(p,1,1,bit,#types+(price>0 and 1 or 0));n=n+1
end
for _,r in ipairs(types)do
 reset();local p=fixture(1,1,1,-1);p.items[r[1]]=r[2]-1;offer(1);assert(p.items[r[1]]==r[2]-1 and p.charges==0 and p:getStorageValue(key)==-1);n=n+1
end
for k,r in ipairs(types)do
 reset();local p=fixture(1,1,1,-1);p.fail=r[1];offer(1);state(p,1,-1,0,k);assert(p.refunds==k-1);n=n+1
 reset();p=fixture(1,1,1,-1);p.fail=r[1];p.partial=true;offer(1);state(p,1,-1,0,k);assert(p.refunds==k);n=n+1
 reset();p=fixture(1,1,1,-1);p.lie=r[1];offer(1);state(p,1,-1,0,k);assert(p.refunds==k-1);n=n+1
end
reset();local p=fixture(1,1,1,1,bit);offer(1);state(p,1,1,bit,0);n=n+1
reset();p=fixture(1,1,1,-1,bit);offer(1);state(p,1,-1,bit,0);n=n+1
reset();p=fixture(1,1,1,1,0);offer(1);state(p,1,1,0,0);n=n+1
reset();p=fixture(1,1,1,-1,0,bit);offer(1);state(p,1,-1,0,0);assert(p.outfit[female]==bit);n=n+1
reset();p=fixture(1,1,1,-1,3-bit);p.flags[siblingKey]=1;offer(1);state(p,0,1,3,#types+(price>0 and 1 or 0));assert(p.flags[siblingKey]==1);n=n+1
reset();p=fixture(1,1,1,-1,0,0,false);offer(1);state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);p.base=false;offer(1);state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);p.grantOK=false;offer(1);state(p,1,-1,0,#types+(price>0 and 1 or 0));assert(p.refunds==#types+(price>0 and 1 or 0) and p.effects==0);n=n+1
for _,msg in ipairs({'no','not yes','weather','yes please'})do
 reset();p=fixture(1,1,1,-1);text(1,word);text(1,msg);text(1,'yes');state(p,1,-1,0,0);n=n+1
end
reset();p=fixture(1,1,1,-1);text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);text(1,word);assert(release(1));focus[1]=false;text(1,'yes');focus[1]=true;assert(greet(1));text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);local other=fixture(2,0,1,-1);text(1,word);text(2,'yes');state(other,1,-1,0,0);text(1,'yes');state(p,0,1,bit,#types+(price>0 and 1 or 0));n=n+1
reset();p=fixture(1,1,1,-1);text(1,word);p.flags[key]=1;text(1,'yes');state(p,1,1,0,0);n=n+1
reset();p=fixture(1,1,1,-1);text(1,word);text(1,' YES ');state(p,0,1,bit,#types+(price>0 and 1 or 0));n=n+1
reset();p=fixture(1,1,1,-1);p.items[3035]=8;text(1,word);text(1,'key');text(1,'yes');text(1,'yes');state(p,1,-1,0,0);assert(p.keyCount==1 and p.keyAid==3940);n=n+1
reset();p=fixture(1,1,1,-1);text(1,'key');offer(1);state(p,0,1,bit,#types+(price>0 and 1 or 0));assert(not p.keyCount);n=n+1
reset();p=fixture(1,1,1,-1);p.items[3043]=0;p.items[3035]=8;p.base=false;p.premium=false;text(1,'key');text(1,'yes');assert(p.keyCount==1 and p.keyAid==3940 and p.items[3035]==0 and p:getStorageValue(key)==-1);n=n+1
reset();p=fixture(1,1,1,-1);text(1,word);inrange[1]=false;text(1,'yes');assert(release(1));inrange[1]=true;assert(greet(1));text(1,'yes');state(p,1,-1,0,0);n=n+1

for sex=0,1 do
 reset();p=fixture(1,sex,1,-1,0,0,true);p.base=false;offer(1);state(p,1,-1,0,0);assert(p.effects==0);n=n+1
 reset();p=fixture(1,sex,1,-1,0,0,true);p.base=false;p.access=true;offer(1);state(p,1,-1,0,0);assert(p.effects==0);n=n+1
end
reset();p=fixture(1,1,1,-1,0,3-bit,true);p.flags[siblingKey]=1;offer(1);state(p,0,1,bit,#types+(price>0 and 1 or 0));assert(p.outfit[female]==3-bit and p.flags[siblingKey]==1);n=n+1
-- Exact carried price, mixed denominations and full transaction rollback.
if price>0 then
local cases = {
 {2,0,0,0,0,0}, {3,11,23,1,11,23},
 {1,99,100,0,0,0}, {0,200,0,0,0,0}, {0,0,20000,0,0,0}
}
for _,coins in ipairs(cases) do
 reset();p=fixture(1,1,1,-1);p.items[3043]=coins[1];p.items[3035]=coins[2];p.items[3031]=coins[3]
 offer(1)
 assert(p:getStorageValue(key)==1 and p.outfit[male]==bit and p.effects==1)
 for _,r in ipairs(types) do assert(p.items[r[1]]==0) end
 assert(p.items[3043]==coins[4] and p.items[3035]==coins[5] and p.items[3031]==coins[6]);n=n+1
end
reset();p=fixture(1,1,1,-1);p.items[3043]=1;p.items[3035]=99;p.items[3031]=99;offer(1)
assert(p.charges==0 and p:getStorageValue(key)==-1 and p.items[3043]==1 and p.items[3035]==99 and p.items[3031]==99);for _,r in ipairs(types)do assert(p.items[r[1]]==r[2])end;n=n+1
for _,coin in ipairs({3043,3035,3031}) do
 for _,failure in ipairs({'fail','partial','lie'}) do
  reset();p=fixture(1,1,1,-1)
  if coin~=3043 then p.items[3043]=1;p.items[3035]=99;p.items[3031]=100 end
  local cc,cp,cg=p.items[3043],p.items[3035],p.items[3031]
  if failure=='lie' then p.lie=coin else p.fail=coin;p.partial=failure=='partial' end
  offer(1)
  assert(p:getStorageValue(key)==-1 and p.outfit[male]==0 and p.effects==0)
  assert(p.items[3043]==cc and p.items[3035]==cp and p.items[3031]==cg)
  for _,r in ipairs(types) do assert(p.items[r[1]]==r[2])end
  n=n+1
 end
end
reset();p=fixture(1,0,1,-1);text(1,'dress');text(1,'yes');state(p,0,1,bit,#types+1);n=n+1
else
 reset();p=fixture(1,1,1,-1);p.items[3043]=0;p.items[3035]=0;p.items[3031]=0;offer(1)
 assert(p:getStorageValue(key)==1 and p.outfit[male]==bit and p.items[3043]+p.items[3035]+p.items[3031]==0 and p.charges==#types);n=n+1
 reset();p=fixture(1,0,1,-1);p.items[3035]=99;p.items[3031]=47;offer(1)
 assert(p:getStorageValue(key)==1 and p.outfit[female]==bit and p.items[3043]==2 and p.items[3035]==99 and p.items[3031]==47 and p.charges==#types);n=n+1
end
-- If a material is absent, even a fully funded wallet stays untouched.
reset();p=fixture(1,1,1,-1);p.items[types[1][1]]=0;offer(1);assert(p.charges==0 and p.items[3043]==2 and p:getStorageValue(key)==-1);n=n+1
return n

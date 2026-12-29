local script, nativeKeywords=...
local cb,actors,focus,messages,handler,kw
CALLBACK_CREATURE_SAY=3;CALLBACK_MESSAGE_DEFAULT=7;CALLBACK_GREET=5;CALLBACK_ONRELEASEFOCUS=19
Angelion18={environment=function()return _G end,client=function(i)assert(i==5903);return i end}
NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
assert(load(nativeKeywords))()
StdModule={say=function(cid,msg,keywords,p)
 if not p.npcHandler:isFocused(cid) then return false end
 p.npcHandler:say(p.text,cid)
 if p.reset then kw:reset(cid) end
 return true
end}
NpcHandler={new=function(_,keywordHandler)
 kw=keywordHandler
 local n={}
 handler=n
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)cb[k]=f end
 function n:say(msg,id)assert(type(msg)=='string' and focus[id]);messages[id][#messages[id]+1]=msg end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function msgcontains(s,t)return s:lower():find(t:lower(),1,true)~=nil end
function Player(id)return actors[id] end
function getPlayerStorageValue(id,k)return actors[id]:getStorageValue(k)end
function setPlayerStorageValue(id,k,v)actors[id]:setStorageValue(k,v)end
local proto={}
function proto:isPlayer()return true end
function proto:getSex()return self.sex end
function proto:isPremium()return self.premium end
function proto:getStorageValue(k)return self.flags[k] or -1 end
function proto:setStorageValue(k,v)assert(k==6665 or (k==22115 and v==1 and self:hasOutfit(self.sex==1 and 130 or 138,2)));self.flags[k]=v end
function proto:hasOutfit(look,ad)return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)return self.base and ad==0 and look==(self.sex==1 and 130 or 138)end
function proto:getItemCount(i)assert(i==5903);return self.hats end
function proto:removeItem(i,n)
 assert(i==5903 and n==1);self.charges=self.charges+1
 if self.fail then if self.partial then self.hats=self.hats-1 end;return false end
 if self.lie then return true end
 self.hats=self.hats-1;return true
end
function proto:addOutfitAddon(look,ad)assert(ad==2 and look==(self.sex==1 and 130 or 138));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(i==5903 and n==1);self.hats=self.hats+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==13);self.effects=self.effects+1 end}end
local function reset()cb,actors,focus,messages={},{},{},{};assert(load(script))()end
local function fixture(id,sex,n,premium,mark,own,cross,other)
 local p=setmetatable({sex=sex,hats=n,premium=premium,flags={[22115]=mark},outfit={[sex==1 and 130 or 138]=own or 0,[sex==1 and 138 or 130]=cross or 0,[sex==1 and 133 or 141]=other or 0},base=true,grantOK=true,charges=0,refunds=0,effects=0},{__index=proto})
 actors[id]=p;focus[id]=true;messages[id]={};assert(cb[CALLBACK_GREET](id));return p
end
-- Apply actual native keyword tree and native handler's predispatch/default order.
local function text(id,msg)
 if not cb[CALLBACK_CREATURE_SAY](id,4,msg) then return end
 if not focus[id] then return end
 if kw:processMessage(id,msg) then return end
 cb[CALLBACK_MESSAGE_DEFAULT](id,4,msg)
end
local function offer(id)text(id,'mage hat');text(id,'yes')end
local function state(p,n,mark,bits,charges)
 assert(p.hats==n and p:getStorageValue(22115)==mark and p.outfit[p.sex==1 and 130 or 138]==bits and p.charges==charges)
end
local n=0
for sex=0,1 do
 reset();local p=fixture(1,sex,2,true,-1);offer(1);state(p,1,1,2,1);assert(p.effects==1);text(1,'yes');offer(1);state(p,1,1,2,1);n=n+1
end
reset();local p=fixture(1,1,0,true,-1);offer(1);state(p,0,-1,0,0);n=n+1
reset();p=fixture(1,1,1,false,-1);offer(1);state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,1,2);offer(1);state(p,1,1,2,0);n=n+1
reset();p=fixture(1,1,1,true,-1,2);offer(1);state(p,1,-1,2,0);n=n+1
reset();p=fixture(1,1,1,true,1,0);offer(1);state(p,1,1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1,0,2);offer(1);state(p,1,-1,0,0);assert(p.outfit[138]==2);n=n+1
reset();p=fixture(1,1,1,true,-1,1);offer(1);state(p,0,1,3,1);n=n+1
reset();p=fixture(1,1,1,true,-1);p.base=false;offer(1);state(p,1,-1,0,0);n=n+1
for _,mode in ipairs({'fail','partial','lie','grant'})do
 reset();p=fixture(1,1,1,true,-1)
 if mode=='grant' then p.grantOK=false elseif mode=='partial' then p.fail=true;p.partial=true else p[mode]=true end
 offer(1);state(p,1,-1,0,1);assert(p.refunds==((mode=='partial' or mode=='grant') and 1 or 0) and p.effects==0);n=n+1
end
reset();p=fixture(1,0,1,true,1,0,0,2);offer(1);state(p,1,1,2,0);assert(p.outfit[141]==2);offer(1);state(p,1,1,2,0);n=n+1
reset();p=fixture(1,0,1,true,0,0,0,2);offer(1);state(p,1,0,0,0);assert(p.outfit[141]==2);n=n+1
reset();p=fixture(1,0,1,true,1,0,0,2);p.grantOK=false;offer(1);state(p,1,1,0,0);assert(p.outfit[141]==2);n=n+1
for _,msg in ipairs({'no','yes please','not yes','weather'})do
 reset();p=fixture(1,1,1,true,-1);text(1,'mage hat');text(1,msg);text(1,'yes');state(p,1,-1,0,0);n=n+1
end
reset();p=fixture(1,1,1,true,-1);text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1);text(1,'mage hat');focus[1]=false;cb[CALLBACK_ONRELEASEFOCUS](1);text(1,'hi');focus[1]=true;cb[CALLBACK_GREET](1);text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1);local other=fixture(2,0,1,true,-1);text(1,'mage hat');text(2,'yes');state(other,1,-1,0,0);text(1,'yes');state(p,0,1,2,1);n=n+1
reset();p=fixture(1,1,1,true,-1);text(1,'addon');text(1,' YES ');state(p,0,1,2,1);n=n+1
-- Exact protected Paradox callback receives unrelated messages after cancelling
-- only the pending addon. It must still perform the authentic stage transition.
reset();p=fixture(1,1,1,true,-1);p.flags[6664]=1;text(1,'mage hat');text(1,'yenny the gentle');text(1,'crunors caress');assert(p:getStorageValue(6665)==1);text(1,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1);p.flags[6664]=1;text(1,'yenny the gentle');text(1,'no');text(1,'crunors caress');assert(p:getStorageValue(6665)==-1);n=n+1
return n

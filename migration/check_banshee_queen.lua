local script=...
local cb,greet,release,actors,focus,messages
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)assert(i==5922)return 5922 end}
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then cb=f elseif k==CALLBACK_GREET then greet=f elseif k==CALLBACK_ONRELEASEFOCUS then release=f end end
 function n:say(msg,id)assert(type(msg)=='string' and focus[id]);messages[id][#messages[id]+1]=msg end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function msgcontains(s,t)return s:lower():find(t:lower(),1,true)~=nil end
function Player(id)return actors[id] end
local proto={}
function proto:isPlayer()return true end
function proto:isPremium()return self.premium end
function proto:getSex()return self.sex end
function proto:getStorageValue(k)assert(k==21314);return self.claimed end
function proto:setStorageValue(k,v)assert(k==21314 and v==1 and self:hasOutfit(self.sex==1 and 145 or 149,1));self.claimed=v end
function proto:hasOutfit(look,ad)return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)return self.premium and self.base and ad==0 and look==(self.sex==1 and 145 or 149) end
function proto:getItemCount(i)assert(i==5922);return self.orchids end
function proto:removeItem(i,n)assert(i==5922 and n==50);self.charges=self.charges+1;if not self.removeOK or self.orchids<n then return false end;self.orchids=self.orchids-n;return true end
function proto:addOutfitAddon(look,ad)assert(ad==1 and look==(self.sex==1 and 145 or 149));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(i==5922 and n==50);self.orchids=self.orchids+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==13);self.effects=self.effects+1 end}end
local function reset()actors,focus,messages={},{},{};assert(load(script))()end
local function fixture(id,sex,n,premium,claimed,own,other)
 local p=setmetatable({sex=sex,orchids=n,premium=premium,claimed=claimed,outfit={[sex==1 and 145 or 149]=own or 0,[sex==1 and 149 or 145]=other or 0},base=true,removeOK=true,grantOK=true,charges=0,refunds=0,effects=0},{__index=proto})
 actors[id]=p;focus[id]=true;messages[id]={};assert(greet(id));return p
end
local function offer(id,msg)cb(id,4,msg or 'addon');cb(id,4,'yes')end
local function state(p,n,mark,bits,charges)
 assert(p.orchids==n and p.claimed==mark and p.outfit[p.sex==1 and 145 or 149]==bits and p.charges==charges)
end
local n=0
for sex=0,1 do
 reset();local p=fixture(1,sex,100,true,-1);offer(1,sex==1 and 'skull shoulder pad' or 'wings');state(p,50,1,1,1);assert(p.effects==1);offer(1);state(p,50,1,1,1);n=n+1
end
reset();local p=fixture(1,1,49,true,-1);offer(1);state(p,49,-1,0,0);n=n+1
reset();p=fixture(1,1,50,false,-1);offer(1);state(p,50,-1,0,0);n=n+1
reset();p=fixture(1,1,50,true,1,1);offer(1);state(p,50,1,1,0);n=n+1
reset();p=fixture(1,1,50,true,-1,1);offer(1);state(p,50,-1,1,0);n=n+1
reset();p=fixture(1,1,50,true,1,0);offer(1);state(p,50,1,0,0);n=n+1
reset();p=fixture(1,1,50,true,-1,0,1);offer(1);state(p,50,-1,0,0);assert(p.outfit[149]==1);n=n+1
reset();p=fixture(1,1,50,true,-1,2);offer(1);state(p,0,1,3,1);n=n+1
reset();p=fixture(1,1,50,true,-1);p.base=false;offer(1);state(p,50,-1,0,0);n=n+1
reset();p=fixture(1,1,50,true,-1);p.removeOK=false;offer(1);state(p,50,-1,0,1);n=n+1
reset();p=fixture(1,1,50,true,-1);p.grantOK=false;offer(1);state(p,50,-1,0,1);assert(p.refunds==1 and p.effects==0);n=n+1
for _,text in ipairs({'no','not yes','weather','yes please'})do
 reset();p=fixture(1,1,50,true,-1);cb(1,4,'addon');cb(1,4,text);cb(1,4,'yes');state(p,50,-1,0,0);n=n+1
end
reset();p=fixture(1,1,50,true,-1);cb(1,4,'yes');state(p,50,-1,0,0);n=n+1
reset();p=fixture(1,1,50,true,-1);cb(1,4,'addon');assert(release(1));focus[1]=false;assert(cb(1,4,'yes')==false);focus[1]=true;assert(greet(1));cb(1,4,'yes');state(p,50,-1,0,0);n=n+1
reset();p=fixture(1,1,50,true,-1);local other=fixture(2,0,50,true,-1);cb(1,4,'addon');cb(2,4,'yes');state(other,50,-1,0,0);cb(1,4,'yes');state(p,0,1,1,1);n=n+1
reset();p=fixture(1,1,50,true,-1);cb(1,4,'addon');cb(1,4,' YES ');state(p,0,1,1,1);n=n+1
return n

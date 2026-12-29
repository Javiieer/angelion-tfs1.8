local script=...
local cb,greet,release,actors,focus,messages
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return i end}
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

local types={{2181,1},{2182,1},{2183,1},{2185,1},{2186,1},{2187,1},{2188,1},{2189,1},{2190,1},{2191,1},{5904,10},{2193,20},{5809,1}}
local proto={}
function proto:isPlayer()return true end
function proto:isPremium()return self.premium end
function proto:getSex()return self.sex end
function proto:getStorageValue(k)assert(k==22663);return self.mark end
function proto:setStorageValue(k,v)assert(k==22663 and v==1 and self:hasOutfit(self.sex==1 and 130 or 138,1));self.mark=v end
function proto:hasOutfit(look,ad)return ((self.outfit[look] or 0)&ad)==ad end
function proto:canWearOutfit(look,ad)return self.base and ad==0 and look==(self.sex==1 and 130 or 138) end
function proto:getItemCount(i)return assert(self.items[i]) end
function proto:removeItem(i,n)
 self.charges=self.charges+1
 if self.fail==i then if self.partial then self.items[i]=self.items[i]-1 end;return false end
 if self.lie==i then return true end
 assert(self.items[i]>=n);self.items[i]=self.items[i]-n;return true
end
function proto:addOutfitAddon(look,ad)assert(ad==1 and look==(self.sex==1 and 130 or 138));if self.grantOK then self.outfit[look]=(self.outfit[look] or 0)|ad end;return self.grantOK end
function proto:addItemExact(i,n)assert(n>0);self.items[i]=self.items[i]+n;self.refunds=self.refunds+1;return true end
function proto:getPosition()return {sendMagicEffect=function(_,effect)assert(effect==13);self.effects=self.effects+1 end}end
local function reset()actors,focus,messages={},{},{};assert(load(script))()end
local function fixture(id,sex,sets,premium,mark,own,cross,other)
 local p=setmetatable({sex=sex,items={},premium=premium,mark=mark,outfit={[sex==1 and 130 or 138]=own or 0,[sex==1 and 138 or 130]=cross or 0,[sex==1 and 133 or 141]=other or 0},base=true,grantOK=true,charges=0,refunds=0,effects=0},{__index=proto})
 for _,r in ipairs(types)do p.items[r[1]]=r[2]*sets end
 actors[id]=p;focus[id]=true;messages[id]={};assert(greet(id));return p
end
local function offer(id,msg)cb(id,4,msg or 'addon');cb(id,4,'yes')end
local function state(p,sets,mark,bits,charges)
 for _,r in ipairs(types)do assert(p.items[r[1]]==r[2]*sets,r[1])end
 assert(p.mark==mark and p.outfit[p.sex==1 and 130 or 138]==bits and p.charges==charges)
end
local n=0
for sex=0,1 do
 reset();local p=fixture(1,sex,2,true,-1);offer(1,'mage wand');state(p,1,1,1,13);assert(p.effects==1);offer(1);state(p,1,1,1,13);n=n+1
end
for _,r in ipairs(types)do
 reset();local p=fixture(1,1,1,true,-1);p.items[r[1]]=r[2]-1;offer(1);assert(p.items[r[1]]==r[2]-1 and p.charges==0 and p.mark==-1);n=n+1
end
for k,r in ipairs(types)do
 reset();local p=fixture(1,1,1,true,-1);p.fail=r[1];offer(1);state(p,1,-1,0,k);assert(p.refunds==k-1);n=n+1
 reset();p=fixture(1,1,1,true,-1);p.fail=r[1];p.partial=true;offer(1);state(p,1,-1,0,k);assert(p.refunds==k);n=n+1
 reset();p=fixture(1,1,1,true,-1);p.lie=r[1];offer(1);state(p,1,-1,0,k);assert(p.refunds==k-1);n=n+1
end
reset();local p=fixture(1,1,1,false,-1);offer(1);state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,1,1);offer(1);state(p,1,1,1,0);n=n+1
reset();p=fixture(1,1,1,true,-1,1);offer(1);state(p,1,-1,1,0);n=n+1
reset();p=fixture(1,1,1,true,1,0);offer(1);state(p,1,1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1,0,1);offer(1);state(p,1,-1,0,0);assert(p.outfit[138]==1);n=n+1
reset();p=fixture(1,1,1,true,-1,2);offer(1);state(p,0,1,3,13);n=n+1
reset();p=fixture(1,1,1,true,-1);p.base=false;offer(1);state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1);p.grantOK=false;offer(1);state(p,1,-1,0,13);assert(p.refunds==13 and p.effects==0);n=n+1
reset();p=fixture(1,0,1,true,1,0,0,1);offer(1);state(p,1,1,1,0);assert(p.outfit[141]==1);offer(1);state(p,1,1,1,0);n=n+1
reset();p=fixture(1,0,1,true,0,0,0,1);offer(1);state(p,1,0,0,0);assert(p.outfit[141]==1);n=n+1
reset();p=fixture(1,0,1,true,1,0,0,1);p.grantOK=false;offer(1);state(p,1,1,0,0);assert(p.outfit[141]==1 and p.effects==0);n=n+1
reset();p=fixture(1,0,1,true,-1,0,0,1);offer(1);state(p,0,1,1,13);assert(p.outfit[141]==1);n=n+1
for _,text in ipairs({'no','not yes','weather','yes please','summoner wand'})do
 reset();p=fixture(1,1,1,true,-1);cb(1,4,'addon');cb(1,4,text);cb(1,4,'yes');state(p,1,-1,0,0);n=n+1
end
reset();p=fixture(1,1,1,true,-1);cb(1,4,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1);cb(1,4,'addon');assert(release(1));focus[1]=false;assert(cb(1,4,'yes')==false);focus[1]=true;assert(greet(1));cb(1,4,'yes');state(p,1,-1,0,0);n=n+1
reset();p=fixture(1,1,1,true,-1);local other=fixture(2,0,1,true,-1);cb(1,4,'addon');cb(2,4,'yes');state(other,1,-1,0,0);cb(1,4,'yes');state(p,0,1,1,13);n=n+1
reset();p=fixture(1,1,1,true,-1);cb(1,4,'addon');cb(1,4,' YES ');state(p,0,1,1,13);n=n+1
return n

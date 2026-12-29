local script=...
local callbacks,players,focus,dialog
local env=setmetatable({}, {__index=_G})
Angelion18={environment=function()return env end,client=function(id)assert(id==2681);return 3592 end}
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_FAREWELL=3;CALLBACK_CREATURE_DISAPPEAR=4
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)callbacks[k]=f end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function Player(id)return players[id] end
function selfSay(msg,id)dialog[#dialog+1]={msg,id}end
function msgcontains(msg,word)return msg:lower():find(word:lower(),1,true)~=nil end
local function actor(id,stage,grapes)
 local p={stage=stage,grapes=grapes,real=true,calls=0}
 function p:isPlayer()return self.real end
 function p:getStorageValue(k)assert(k==8300);return self.stage end
 function p:setStorageValue(k,v)assert(k==8300);if not self.failStage then self.stage=v end end
 function p:getItemCount(id)assert(id==3592);return self.grapes end
 function p:removeItem(id,n)assert(id==3592 and n==1);self.calls=self.calls+1;if self.failRemove then if self.partial then self.grapes=self.grapes-1 end;return false end;if self.grapes<1 then return false end;self.grapes=self.grapes-1;return true end
 function p:addItemExact(id,n)assert(id==3592 and n==1);self.grapes=self.grapes+n;return true end
 players[id]=p;focus[id]=true;return p
end
local function fresh(stage,grapes)
 callbacks,players,focus,dialog={},{},{},{}
 assert(load(script))()
 return actor(1,stage,grapes)
end
local function say(id,msg)assert(callbacks[1](id,4,msg))end
local function chain(id)for _,msg in ipairs({"failed","concealed","duties","exception"}) do say(id,msg)end end
local function claim(id)say(id,"grapes");say(id,"yes")end
local n=0
do local p=fresh(-1,2);chain(1);assert(p.stage==1 and p.grapes==2);claim(1);assert(p.stage==2 and p.grapes==1 and p.calls==1);claim(1);assert(p.stage==2 and p.grapes==1 and p.calls==1);n=n+1 end
do local p=fresh(-1,1);say(1,"failed");say(1,"yes");assert(p.stage==-1 and p.grapes==1 and p.calls==0);say(1,"concealed");say(1,"duties");say(1,"exception");assert(p.stage==-1);n=n+1 end
do local p=fresh(-1,0);chain(1);claim(1);assert(p.stage==1 and p.grapes==0 and p.calls==0);n=n+1 end
do local p=fresh(1,1);say(1,"yes");assert(p.stage==1 and p.grapes==1 and p.calls==0);say(1,"grapes");say(1,"no");say(1,"yes");assert(p.stage==1 and p.grapes==1);claim(1);assert(p.stage==2 and p.grapes==0);n=n+1 end
do local p=fresh(1,1);say(1,"grapes");say(1,"not yes");assert(p.stage==1 and p.grapes==1);say(1,"yes");assert(p.stage==1);n=n+1 end
do local p=fresh(2,1);claim(1);say(1,"failed");say(1,"yes");assert(p.stage==2 and p.grapes==1 and p.calls==0);n=n+1 end
do local p=fresh(1,1);p.failRemove=true;claim(1);assert(p.stage==1 and p.grapes==1 and p.calls==1);n=n+1 end
do local p=fresh(1,1);p.failRemove=true;p.partial=true;claim(1);assert(p.stage==1 and p.grapes==1 and p.calls==1);n=n+1 end
do local p=fresh(1,1);p.failStage=true;claim(1);assert(p.stage==1 and p.grapes==1 and p.calls==1);n=n+1 end
for _,event in ipairs({2,3,4}) do local p=fresh(1,1);say(1,"grapes");assert(callbacks[event](1));say(1,"yes");assert(p.stage==1 and p.grapes==1 and p.calls==0);n=n+1 end
do local p=fresh(1,1);local other=actor(2,1,1);say(1,"grapes");say(2,"yes");assert(other.stage==1 and other.grapes==1);say(1,"yes");assert(p.stage==2 and p.grapes==0);n=n+1 end
do local p=fresh(1,1);focus[1]=false;assert(callbacks[1](1,4,"grapes")==false);assert(p.stage==1 and p.calls==0);n=n+1 end
return n

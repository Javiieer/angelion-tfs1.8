local script=...
local callbacks,players,focus,dialog
local env=setmetatable({}, {__index=_G})
Angelion18={environment=function()return env end,client=function(n)assert(n==11112);return 10199 end}
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_FAREWELL=3;CALLBACK_CREATURE_DISAPPEAR=4;CALLBACK_CREATURE_SAY=5;RETURNVALUE_NOERROR=0
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:say(msg,id)dialog[#dialog+1]={msg,id}end
 function n:setCallback(k,f)callbacks[k]=f end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function Player(id)return players[id] end
function getCreatureName(id)return "Scout_"..id end
function getPlayerStorageValue(id,k)return players[id]:getStorageValue(k) end
function setPlayerStorageValue(id,k,v)players[id]:setStorageValue(k,v) end
function msgcontains(msg,word)return msg:lower():find(word:lower(),1,true)~=nil end
Game={createItem=function(id,count)
 assert(id==10199 and count==1)
 local item={id=id,owner=nil,removed=false}
 function item:remove()assert(not self.removed);self.removed=true;if self.owner then self.owner.crest=self.owner.crest-1 end;return true end
 return item
end}
local function actor(id,start,progress,gate,done,crest)
 local p={stores={[93800]=start,[93802]=progress,[39721]=gate,[8823]=done},crest=crest or 0,xp=0,room=true,real=true,adds=0}
 function p:isPlayer()return self.real end
 function p:getStorageValue(k)return self.stores[k] or -1 end
 function p:setStorageValue(k,v)if not (self.failStage and k==8823) then self.stores[k]=v end end
 function p:getItemCount(id)assert(id==10199);return self.crest end
 function p:addItemEx(item,drop)assert(drop==false and item.id==10199);self.adds=self.adds+1;if not self.room then return 1 end;item.owner=self;self.crest=self.crest+1;return 0 end
 function p:addExperience(n)assert(n==10000);if self.failXp then return false end;self.xp=self.xp+n;return true end
 players[id]=p;focus[id]=true;return p
end
local function fresh(start,progress,gate,done,crest)
 callbacks,players,focus,dialog={},{},{},{};assert(load(script))()
 return actor(1,start,progress,gate,done,crest)
end
local function say(id,msg)assert(callbacks[1](id,4,msg))end
local function expect(p,a,b,c,d,crest,xp)
 assert(p:getStorageValue(93800)==a and p:getStorageValue(93802)==b and p:getStorageValue(39721)==c and p:getStorageValue(8823)==d and p.crest==crest and p.xp==xp and p:getStorageValue(3931)==-1 and p:getStorageValue(42324)==-1)
end
local n=0
do local p=fresh(-1,-1,-1,-1);say(1,"mission");say(1,"yes");expect(p,1,-1,-1,-1,0,0);n=n+1 end
do local p=fresh(1,1,-1,-1);say(1,"yes");expect(p,1,1,-1,-1,0,0);say(1,"mission");say(1,"yes");expect(p,1,5,-1,-1,0,0);say(1,"mission");expect(p,1,7,1,-1,0,0);say(1,"mission");expect(p,1,7,1,-1,0,0);n=n+1 end
do local p=fresh(1,1,-1,-1);say(1,"mission");say(1,"no");say(1,"yes");expect(p,1,1,-1,-1,0,0);n=n+1 end
do local p=fresh(1,1,-1,-1);say(1,"mission");say(1,"not yes");say(1,"yes");expect(p,1,1,-1,-1,0,0);n=n+1 end
for _,ev in ipairs({2,3,4}) do local p=fresh(1,1,-1,-1);say(1,"mission");assert(callbacks[ev](1));say(1,"yes");expect(p,1,1,-1,-1,0,0);n=n+1 end
do local p=fresh(1,1,-1,-1);local other=actor(2,1,1,-1,-1);say(1,"mission");say(2,"yes");expect(other,1,1,-1,-1,0,0);say(1,"yes");expect(p,1,5,-1,-1,0,0);n=n+1 end
do local p=fresh(1,1,-1,-1);say(1,"mission");p.stores[93802]=7;say(1,"yes");expect(p,1,7,-1,-1,0,0);n=n+1 end
do local p=fresh(1,7,1,1);say(1,"mission");expect(p,1,7,1,2,1,10000);say(1,"mission");expect(p,1,7,1,2,1,10000);assert(p.adds==1);n=n+1 end
do local p=fresh(1,7,1,1);p.room=false;say(1,"mission");expect(p,1,7,1,1,0,0);p.room=true;say(1,"mission");expect(p,1,7,1,2,1,10000);n=n+1 end
do local p=fresh(1,7,1,1,2);p.failStage=true;say(1,"mission");expect(p,1,7,1,1,2,0);n=n+1 end
do local p=fresh(1,7,1,1,2);p.failXp=true;say(1,"mission");expect(p,1,7,1,1,2,0);n=n+1 end
do local p=fresh(1,7,1,1);focus[1]=false;assert(callbacks[1](1,4,"mission")==false);expect(p,1,7,1,1,0,0);n=n+1 end
return n

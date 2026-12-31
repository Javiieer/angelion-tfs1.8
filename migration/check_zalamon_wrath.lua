local script,variant=...
local cb,actors,focus,dialog,marks={},{},{},{},{}
local ids={[5901]=5901,[8309]=953,[12245]=11328,[11112]=10199}
local env=setmetatable({}, {__index=_G})
Angelion18={environment=function()return env end,client=function(id)return assert(ids[id])end}
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_FAREWELL=3;CALLBACK_CREATURE_DISAPPEAR=4;CALLBACK_CREATURE_SAY=5;RETURNVALUE_NOERROR=0;MAPMARK_CROSS=1
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:say(msg,id)dialog[#dialog+1]={msg,id}end
 function n:setCallback(k,f)cb[k]=f end
 function n:addModule()end
 return n
end}
function Player(id)return actors[id] end
function getCreatureName(id)return "Scout_"..id end
function getPlayerStorageValue(id,k)return actors[id]:getStorageValue(k) end
function setPlayerStorageValue(id,k,v)actors[id]:setStorageValue(k,v) end
function msgcontains(msg,word)return msg:lower():find(word:lower(),1,true)~=nil end
function getPlayerItemCount(id,sid)return actors[id]:getItemCount(ids[sid])end
function doPlayerRemoveItem(id,sid,count)return actors[id]:removeItem(ids[sid],count)end
function doPlayerAddItem(id,sid,count)
 local p=actors[id];if p.room then p.inv[ids[sid]]=p:getItemCount(ids[sid])+count else p.floor=p.floor+count end;return true
end
function doPlayerAddMapMark(id,pos,kind,name)marks[#marks+1]={id,pos.x,pos.y,pos.z,kind,name}end
Game={createItem=function(id,count)
 assert(id==11328 and count==1)
 local item={id=id,owner=nil,removed=false}
 function item:remove()assert(not self.removed);self.removed=true;if self.owner then self.owner.inv[id]=self.owner.inv[id]-1 end;return true end
 return item
end}
local function actor(id,w,n,c)
 local p={stores={[8823]=2,[42324]=1},inv={[5901]=w,[953]=n,[11328]=c},room=true,floor=0}
 function p:isPlayer()return true end
 function p:getStorageValue(k)return self.stores[k] or -1 end
 function p:setStorageValue(k,v)if not (self.failStage and k==42324)then self.stores[k]=v end end
 function p:getItemCount(k)return self.inv[k] or 0 end
 function p:removeItem(k,n)
  if self:getItemCount(k)<n then return false end
  if self.failNails and k==953 then self.inv[k]=self.inv[k]-1;return false end
  self.inv[k]=self.inv[k]-n;return true
 end
 function p:addItemExact(k,n)self.inv[k]=self:getItemCount(k)+n;return true end
 function p:addItemEx(i,drop)assert(drop==false);if not self.room then return 1 end;i.owner=self;self.inv[i.id]=self:getItemCount(i.id)+1;return 0 end
 actors[id]=p;focus[id]=true;return p
end
local function fresh(w,n,c)cb,actors,focus,dialog,marks={},{},{},{},{};assert(load(script))();return actor(1,w,n,c)end
local function say(msg,id)assert(cb[1](id or 1,4,msg))end
local function start()say("mission");say("yes");say("crate")end
local function speech(needle)
 local m=dialog[#dialog][1];if type(m)=="table"then m=m[1]end
 return m:find(needle,1,true)~=nil
end
local function expect(p,w,n,c,stage,floor,num)
 assert(p.inv[5901]==w and p.inv[953]==n and p.inv[11328]==c and p:getStorageValue(42324)==stage and p:getStorageValue(8823)==2 and p.floor==floor and #marks==num)
 if num==2 then assert(marks[1][2]==33356 and marks[1][3]==31180 and marks[1][4]==7 and marks[1][6]=="Maintenance Tunnel Entry" and marks[2][2]==33173 and marks[2][3]==31075 and marks[2][4]==7 and marks[2][6]=="Resistance Hideout") end
end
local cases=0
if variant=="baseline" then
 do local p=fresh(1,3,0);start();p.inv[953]=0;say("yes");expect(p,0,0,0,1,0,0);assert(speech("Alright."));cases=cases+1 end
 do local p=fresh(1,3,0);start();p.room=false;say("yes");expect(p,0,0,0,2,1,2);cases=cases+1 end
 return cases
end
do local p=fresh(2,5,1);start();say("yes");expect(p,1,2,2,2,0,2);assert(speech("Alright."));say("mission");say("yes");expect(p,1,2,2,2,0,2);cases=cases+1 end
do local p=fresh(1,3,0);start();p.inv[953]=0;say("yes");expect(p,1,0,0,1,0,0);assert(speech("3 should be enough"));cases=cases+1 end
do local p=fresh(1,3,0);start();p.inv[5901]=0;say("yes");expect(p,0,3,0,1,0,0);assert(speech("3 should be enough"));cases=cases+1 end
do local p=fresh(1,3,0);start();p.room=false;say("yes");expect(p,1,3,0,1,0,0);assert(speech("You do not have enough room or capacity."));p.room=true;say("yes");expect(p,1,3,0,1,0,0);start();say("yes");expect(p,0,0,1,2,0,2);cases=cases+1 end
do local p=fresh(1,3,2);start();p.failNails=true;say("yes");expect(p,1,3,2,1,0,0);cases=cases+1 end
do local p=fresh(1,3,2);start();p.failStage=true;say("yes");expect(p,1,3,2,1,0,0);cases=cases+1 end
do local p=fresh(0,3,0);say("mission");say("yes");say("crate");say("yes");expect(p,0,3,0,1,0,0);cases=cases+1 end
do local p=fresh(1,2,0);say("mission");say("yes");say("crate");say("yes");expect(p,1,2,0,1,0,0);cases=cases+1 end
for _,msg in ipairs({"no","not yes","hello"}) do local p=fresh(1,3,0);start();say(msg);say("yes");expect(p,1,3,0,1,0,0);cases=cases+1 end
for _,ev in ipairs({2,3,4})do local p=fresh(1,3,0);start();assert(cb[ev](1));say("yes");expect(p,1,3,0,1,0,0);cases=cases+1 end
do local p=fresh(1,3,0);local q=actor(2,1,3,0);start();say("yes",2);expect(q,1,3,0,1,0,0);say("yes");expect(p,0,0,1,2,0,2);cases=cases+1 end
do local p=fresh(1,3,0);start();focus[1]=false;assert(cb[1](1,4,"yes")==false);expect(p,1,3,0,1,0,0);cases=cases+1 end
return cases

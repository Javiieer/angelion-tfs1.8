local script=...
local callbacks,players,focus,dialog
local env=setmetatable({}, {__index=_G})
Angelion18={environment=function()return env end,client=function(id)return assert(({[11109]=10196,[5876]=5876,[5878]=5878,[11111]=10198})[id])end}
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_FAREWELL=3;CALLBACK_CREATURE_DISAPPEAR=4;CALLBACK_ONRELEASEFOCUS=5;RETURNVALUE_NOERROR=0
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:isInRange(id)return players[id] and players[id].inRange end
 function n:say(msg,id)dialog[#dialog+1]={msg,id}end
 function n:setCallback(k,f)callbacks[k]=f end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function Player(id)return players[id] end
Game={createItem=function(id,count)
 assert(id==10198 and count==1)
 local item={id=id,owner=nil,removed=false}
 function item:remove()
  assert(not self.removed);self.removed=true
  if self.owner then self.owner.items[id]=self.owner.items[id]-1;self.owner.reserved=self.owner.reserved-1 end
  return true
 end
 return item
end}
local function actor(id,stage,a,b,c,existing)
 local p={stage=stage,ritual=-1,inRange=true,items={[10196]=a,[5876]=b,[5878]=c,[10198]=existing or 0},xp=0,room=true,reserved=0,real=true,removeCalls=0}
 function p:isPlayer()return self.real end
 function p:getStorageValue(k)assert(k==72372 or k==17935);return k==72372 and self.stage or self.ritual end
 function p:setStorageValue(k,v)assert(k==72372 or k==17935);if k==72372 then if not self.failStage then self.stage=v end elseif not self.failRitual then self.ritual=v end end
 function p:getItemCount(id)return self.items[id] or 0 end
 function p:addItemEx(item,drop)assert(drop==false and item.id==10198);if not self.room then return 1 end;item.owner=self;self.items[10198]=self.items[10198]+1;self.reserved=self.reserved+1;return 0 end
 function p:removeItem(id,n)
  assert(id~=10198 and n==5);self.removeCalls=self.removeCalls+1
  if self.failId==id then self.items[id]=self.items[id]-(self.partial or 0);return false end
  if self.items[id]<n then return false end;self.items[id]=self.items[id]-n;return true
 end
 function p:addItemExact(id,n)assert(id~=10198);self.items[id]=self.items[id]+n;return true end
 function p:addExperience(n)assert(n==10000);if self.failXp then return false end;self.xp=self.xp+n;return true end
 players[id]=p;focus[id]=true;return p
end
local function fresh(stage,a,b,c,existing)
 callbacks,players,focus,dialog={},{},{},{}
 assert(load(script))()
 assert(callbacks[1] and callbacks[2] and callbacks[3] and callbacks[4])
 return actor(1,stage,a,b,c,existing)
end
local function say(id,msg)assert(callbacks[1](id,4,msg))end
local function claim(id)say(id,"products");say(id,"yes")end
local function expect(p,stage,a,b,c,crest,xp)
 assert(p.stage==stage and p.items[10196]==a and p.items[5876]==b and p.items[5878]==c and p.items[10198]==crest and p.xp==xp)
end
local n=0
do local p=fresh(-1,5,5,5);say(1,"banana");claim(1);say(1,"yes");expect(p,-1,5,5,5,0,0);assert(p.removeCalls==0);n=n+1 end
do local p=fresh(-1,10,10,10);say(1,"mission");expect(p,-1,10,10,10,0,0);say(1,"yes");expect(p,1,10,10,10,0,0);say(1,"products");expect(p,1,10,10,10,0,0);say(1,"yes");expect(p,2,5,5,5,1,10000);claim(1);say(1,"banana");expect(p,2,5,5,5,1,10000);n=n+1 end
do local p=fresh(1,5,5,0);claim(1);expect(p,1,5,5,0,0,0);assert(p.removeCalls==0);n=n+1 end
do local p=fresh(1,5,5,5);p.room=false;claim(1);expect(p,1,5,5,5,0,0);assert(p.removeCalls==0);p.room=true;claim(1);expect(p,2,0,0,0,1,10000);n=n+1 end
do local p=fresh(2,5,5,5,1);claim(1);say(1,"banana");expect(p,2,5,5,5,1,0);n=n+1 end
do local p=fresh(1,5,5,5,2);p.failId=5876;p.partial=2;claim(1);expect(p,1,5,5,5,2,0);assert(p.reserved==0);n=n+1 end
do local p=fresh(1,5,5,5,2);p.failId=5878;claim(1);expect(p,1,5,5,5,2,0);assert(p.reserved==0);n=n+1 end
do local p=fresh(1,5,5,5);p.failXp=true;claim(1);expect(p,1,5,5,5,0,0);n=n+1 end
do local p=fresh(1,5,5,5);p.failStage=true;claim(1);expect(p,1,5,5,5,0,0);n=n+1 end
do local p=fresh(-1,5,5,5);say(1,"mission");say(1,"no");say(1,"yes");expect(p,-1,5,5,5,0,0);n=n+1 end
do local p=fresh(1,5,5,5);say(1,"products");say(1,"no");say(1,"yes");expect(p,1,5,5,5,0,0);n=n+1 end
do local p=fresh(1,5,5,5);say(1,"products");say(1,"banana");say(1,"yes");expect(p,1,5,5,5,0,0);n=n+1 end
for _,event in ipairs({2,3,4}) do local p=fresh(1,5,5,5);say(1,"products");assert(callbacks[event](1));say(1,"yes");expect(p,1,5,5,5,0,0);n=n+1 end
do local p=fresh(1,5,5,5);local other=actor(2,1,5,5,5);say(1,"products");say(2,"yes");expect(other,1,5,5,5,0,0);say(1,"yes");expect(p,2,0,0,0,1,10000);claim(2);expect(other,2,0,0,0,1,10000);n=n+1 end
do local p=fresh(1,5,5,5);focus[1]=false;assert(callbacks[1](1,4,"products")==false);expect(p,1,5,5,5,0,0);n=n+1 end
do local p=fresh(1,5,5,5);p.real=false;assert(callbacks[1](1,4,"products")==false);expect(p,1,5,5,5,0,0);n=n+1 end
assert(n==18,n)
local function ritual(r,s,a,b,c,crest)
 local p=fresh(s,a,b,c,crest);p.ritual=r;return p
end
local function same(p,r,s,a,b,c,crest,xp)
 assert(p.ritual==r, "unexpected ritual "..p.ritual);expect(p,s,a,b,c,crest,xp)
end
local function offer(id)say(id,"mission");say(id,"yes")end
-- Full continuation, including no fabricated 13; crystal boundary supplied by
-- read-only callback test separately; mocked stage15 only to test NPC return.
do local p=ritual(10,-1,8,9,10,2);say(1,"mission");same(p,11,-1,8,9,10,2,0);say(1,"yes");same(p,11,-1,8,9,10,2,0);offer(1);same(p,12,-1,3,4,5,2,0);say(1,"yes");same(p,12,-1,3,4,5,2,0);say(1,"mission");same(p,14,-1,3,4,5,2,0);say(1,"mission");same(p,14,-1,3,4,5,2,0);p.ritual=15;say(1,"mission");same(p,16,-1,3,4,5,2,0);say(1,"mission");same(p,17,-1,3,4,5,2,0);n=n+1 end
-- Existing dance prompt and reminder preserve exact stage8→9 and no debit.
do local p=ritual(8,-1,5,5,5);say(1,"krunus");same(p,8,-1,5,5,5,0,0);say(1,"mission");say(1,"krunus");same(p,9,-1,5,5,5,0,0);say(1,"mission");same(p,9,-1,5,5,5,0,0);n=n+1 end
for _,q in ipairs({{4,5,5},{5,4,5},{5,5,4}}) do local p=ritual(11,1,q[1],q[2],q[3],1);offer(1);same(p,11,1,q[1],q[2],q[3],1,0);assert(p.removeCalls==0);n=n+1 end
for _,id in ipairs({10196,5876,5878}) do local p=ritual(11,2,5,5,5,2);p.failId=id;p.partial=2;offer(1);same(p,11,2,5,5,5,2,0);n=n+1 end
do local p=ritual(11,1,5,5,5);p.failRitual=true;offer(1);same(p,11,1,5,5,5,0,0);p.failRitual=false;offer(1);same(p,12,1,0,0,0,0,0);n=n+1 end
for _,w in ipairs({"no","banana","yesterday","yes please","cancel"}) do local p=ritual(11,2,5,5,5,1);say(1,"mission");say(1,w);say(1,"yes");same(p,11,2,5,5,5,1,0);n=n+1 end
for _,event in ipairs({2,3,4,5}) do local p=ritual(11,1,5,5,5);say(1,"mission");assert(callbacks[event](1));say(1,"yes");same(p,11,1,5,5,5,0,0);n=n+1 end
do local p=ritual(11,1,5,5,5);say(1,"mission");p.ritual=14;say(1,"yes");same(p,14,1,5,5,5,0,0);n=n+1 end
do local p=ritual(11,1,5,5,5);say(1,"mission");p.inRange=false;say(1,"yes");same(p,11,1,5,5,5,0,0);p.inRange=true;say(1,"yes");same(p,11,1,5,5,5,0,0);n=n+1 end
do local p=ritual(11,1,5,5,5);local q=actor(2,-1,5,5,5);q.ritual=11;say(1,"mission");say(2,"yes");same(q,11,-1,5,5,5,0,0);say(1,"yes");same(p,12,1,0,0,0,0,0);n=n+1 end
do local p=ritual(13,1,5,5,5);say(1,"mission");say(1,"yes");same(p,13,1,5,5,5,0,0);n=n+1 end
-- Explicit products menu during any ritual stage keeps previous separate behavior.
for r=8,16 do local p=ritual(r,-1,10,10,10);say(1,"quest");say(1,"mission");say(1,"yes");same(p,r,1,10,10,10,0,0);claim(1);same(p,r,2,5,5,5,1,10000);n=n+1 end
-- Product quest cannot consume sacrifice prompt; sacrifice cannot mint crest or XP.
do local p=ritual(11,1,10,10,10);say(1,"mission");say(1,"products");say(1,"yes");same(p,11,2,5,5,5,1,10000);offer(1);same(p,12,2,0,0,0,1,10000);n=n+1 end
return n

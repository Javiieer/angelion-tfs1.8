local script=...
local cb,players,focus,dialog,effects
local env=setmetatable({}, {__index=_G})
Angelion18={environment=function()return env end,client=function(id)return assert(({[2386]=3274,[8293]=919,[2148]=3031,[2152]=3035,[2160]=3043})[id]) end}
Storage={DemonOak={Progress=1013,Done=1010}}
CALLBACK_MESSAGE_DEFAULT=1;CONST_ME_YELLOWENERGY=2
KeywordHandler={new=function()return {addKeyword=function()end}end}
StdModule={say=function()end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:say(msg,id)dialog[#dialog+1]={msg,id}end
 function n:setCallback(_,f)cb=f end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function Player(id)return players[id] end
function Npc()return {getPosition=function()return{sendMagicEffect=function()effects=effects+1 end}end}end
function getPlayerStorageValue(id,k)return players[id].storage[k] or -1 end
function setPlayerStorageValue(id,k,v)players[id].storage[k]=v end
function msgcontains(msg,m)return msg:lower():find(m:lower(),1,true)~=nil end
function getPlayerMoney()error("legacy gold called")end
function doPlayerAddItem()error("legacy add called")end
function doPlayerRemoveItem()error("legacy remove called")end
function doPlayerRemoveMoney()error("legacy removeMoney called")end
local function fresh(progress,done,axe,g,p,c)
 players,focus,dialog,effects={},{}, {},0
 assert(load(script))()
 local x={storage={[1013]=progress,[1010]=done},items={[3274]=axe,[919]=0,[3031]=g,[3035]=p,[3043]=c},exchangeRoom=true,changeRoom=true,free=100000,exchangeCalls=0,originalAxeTag="custom axe",existingRewardTag="other hallowed"}
 function x:isPlayer()return true end
 function x:getItemCount(id)return self.items[id] or 0 end
 function x:getFreeCapacity()return self.free end
 function x:getMoney()return self.items[3031]+100*self.items[3035]+10000*self.items[3043] end
 function x:exchangeItemsExact(remove,n,add,k)
  assert(remove==3274 and add==919 and n==1 and k==1);self.exchangeCalls=self.exchangeCalls+1
  if not self.exchangeRoom or self.items[remove]<1 then return false end
  self.items[remove]=self.items[remove]-1;self.items[add]=self.items[add]+1;return true
 end
 function x:addItemExact(id,k)
  if not self.changeRoom then return false end
  self.items[id]=self.items[id]+k;return true
 end
 function x:removeItem(id,k)
  if self.failId==id then self.failId=nil;if self.partial then self.items[id]=self.items[id]-self.partial end;return false end
  if self.items[id]<k then return false end
  self.items[id]=self.items[id]-k;return true
 end
 players[1]=x;focus[1]=true;return x
end
local function bless()assert(cb(1,4,"axe"));assert(cb(1,4,"yes"))end
local function expect(x,axe,h,g,p,c)assert(x.items[3274]==axe and x.items[919]==h and x.items[3031]==g and x.items[3035]==p and x.items[3043]==c)end
local n=0
do local x=fresh(1,-1,1,0,10,0);assert(cb(1,4,"demon oak"));assert(cb(1,4,"yes") and x.storage[1013]==2);bless();expect(x,0,1,0,0,0);assert(effects==1);bless();expect(x,0,1,0,0,0);n=n+1 end
do local x=fresh(0,-1,1,0,10,0);assert(cb(1,4,"mission"));assert(cb(1,4,"yes"));bless();assert(x.storage[1013]==0);expect(x,1,0,0,10,0);n=n+1 end
do local x=fresh(2,1,0,0,0,0);assert(cb(1,4,"mission") and x.storage[1010]==2);n=n+1 end
do local x=fresh(2,-1,1,99,9,0);bless();expect(x,1,0,99,9,0);n=n+1 end
do local x=fresh(2,-1,0,0,10,0);bless();expect(x,0,0,0,10,0);n=n+1 end
do local x=fresh(2,-1,1,0,10,0);x.exchangeRoom=false;bless();expect(x,1,0,0,10,0);n=n+1 end
do local x=fresh(2,-1,1,100,9,0);bless();expect(x,0,1,0,0,0);n=n+1 end
do local x=fresh(2,-1,1,0,0,1);bless();expect(x,0,1,0,90,0);n=n+1 end
do local x=fresh(2,-1,1,0,0,1);x.changeRoom=false;bless();expect(x,1,0,0,0,1);n=n+1 end
do local x=fresh(2,-1,1,100,9,0);x.failId=3035;bless();expect(x,1,0,100,9,0);n=n+1 end
do local x=fresh(2,-1,1,100,9,0);x.failId=3035;x.partial=2;bless();expect(x,1,0,100,9,0);n=n+1 end
do local x=fresh(2,-1,1,0,0,1);x.failId=3043;bless();expect(x,1,0,0,0,1);n=n+1 end
do local x=fresh(2,-1,2,0,20,0);bless();expect(x,1,1,0,10,0);bless();expect(x,0,2,0,0,0);n=n+1 end
do local x=fresh(2,-1,1,0,10,0);focus[1]=false;assert(cb(1,4,"axe")==false);expect(x,1,0,0,10,0);n=n+1 end
do local x=fresh(2,-1,1,0,10,0);x.free=0;bless();expect(x,1,0,0,10,0);assert(x.exchangeCalls==0);n=n+1 end
do local x=fresh(2,-1,1,0,10,0);x.items[919]=1;x.exchangeRoom=false;bless();expect(x,1,1,0,10,0);assert(x.exchangeCalls==1 and x.originalAxeTag=="custom axe" and x.existingRewardTag=="other hallowed");n=n+1 end
do local x=fresh(2,-1,1,0,0,1);x.items[919]=1;x.exchangeRoom=false;bless();expect(x,1,1,0,0,1);assert(x.exchangeCalls==1 and x.existingRewardTag=="other hallowed");n=n+1 end
return n

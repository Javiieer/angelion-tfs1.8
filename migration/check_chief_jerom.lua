local chief,jerom=...
local callbacks,players,focus,dialog,effects
local env=setmetatable({}, {__index=_G})
Angelion18={environment=function()return env end,client=function(id)assert(id==8584 or id==7731);return id==8584 and 7754 or 646 end}
TRUE=true;CALLBACK_MESSAGE_DEFAULT=1;CONST_ME_HOLYAREA=2
KeywordHandler={new=function()return {} end}
NpcSystem={parseParameters=function()end}
FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id]==true end
 function n:say(msg,id)dialog[#dialog+1]={id,msg}end
 function n:setCallback(_,f)callbacks[#callbacks+1]=f end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function Player(id)return players[id] end
function getPlayerStorageValue(id,k)assert(k==42329);return players[id].stage end
function setPlayerStorageValue(id,k,v)assert(k==42329);players[id].stage=v;return true end
function msgcontains(msg,m)return msg:lower():find(m:lower(),1,true)~=nil end
function getCreaturePosition(id)return {x=0,y=0,z=0}end
function doSendMagicEffect(_,e)assert(e==CONST_ME_HOLYAREA);effects=effects+1 end
function doPlayerAddItem()error("legacy grant called")end
function doPlayerRemoveItem()error("legacy removal called")end
local function new(id,stage,neck,rope,room)
 local p={stage=stage,neck=neck,rope=rope,room=room,addcalls=0,swaps=0,real=true}
 function p:isPlayer()return self.real end
 function p:getItemCount(item)if item==7754 then return self.neck else assert(item==646);return self.rope end end
 function p:setStorageValue(k,v)assert(k==42329);self.stage=v;return true end
 function p:addItemExact(item,count)assert(item==7754 and count==1);self.addcalls=self.addcalls+1;if not self.room then return false end;self.neck=self.neck+1;return true end
 function p:exchangeItemsExact(remove,n,add,m)assert(remove==7754 and n==1 and add==646 and m==1);self.swaps=self.swaps+1;if not self.room or self.neck<1 then return false end;self.neck=self.neck-1;self.rope=self.rope+1;return true end
 players[id]=p;focus[id]=true;return p
end
local function fresh()
 callbacks,players,focus,dialog,effects={},{},{},{},0
 assert(load(chief))();assert(load(jerom))();assert(#callbacks==2)
 return callbacks[1],callbacks[2]
end
local cases=0
-- Normal original start, real one-shot handoff, replay. Default -1 and explicit 0 are initial states.
do local c,j=fresh();local p=new(92,0,0,0,true);assert(c(92,4,"mission") and p.stage==1);assert(c(92,4,"elvenhair rope") and p.stage==2 and p.neck==1 and p.addcalls==1);assert(c(92,4,"elvenhair rope") and p.neck==1 and p.addcalls==1);assert(j(92,4,"mission") and p.stage==3 and p.neck==0 and p.rope==1 and p.swaps==1 and effects==1);assert(j(92,4,"mission") and p.rope==1 and p.swaps==1);cases=cases+1 end
do local c,j=fresh();local p=new(92,-1,0,0,true);assert(c(92,4,"elvenhair rope") and p.stage==-1 and p.addcalls==0);assert(c(92,4,"mission") and p.stage==1 and p.neck==0);assert(c(92,4,"mission") and p.stage==1);assert(c(92,4,"elvenhair rope") and p.stage==2 and p.neck==1 and p.addcalls==1);assert(c(92,4,"mission") and p.stage==2);assert(j(92,4,"mission") and p.stage==3 and p.rope==1 and p.neck==0);assert(c(92,4,"mission") and p.stage==3);cases=cases+1 end
for _,stage in ipairs({-2,-10,1,2,3,4}) do local c,j=fresh();local p=new(92,stage,0,0,true);assert(c(92,4,"mission") and p.stage==stage and p.addcalls==0);cases=cases+1 end
do local c,j=fresh();local p=new(92,1,0,0,false);assert(c(92,4,"elvenhair rope") and p.stage==1 and p.neck==0 and p.addcalls==1);p.room=true;assert(c(92,4,"elvenhair rope") and p.stage==2 and p.neck==1 and p.addcalls==2);cases=cases+1 end
do local c,j=fresh();local p=new(92,2,0,0,true);assert(j(92,4,"mission") and p.stage==2 and p.neck==0 and p.rope==0 and p.swaps==0 and effects==0);cases=cases+1 end
do local c,j=fresh();local p=new(92,2,1,0,false);assert(j(92,4,"mission") and p.stage==2 and p.neck==1 and p.rope==0 and p.swaps==1 and effects==0);p.room=true;assert(j(92,4,"mission") and p.stage==3 and p.neck==0 and p.rope==1 and p.swaps==2);cases=cases+1 end
do local c,j=fresh();local p=new(92,2,2,1,true);assert(j(92,4,"mission") and p.stage==3 and p.neck==1 and p.rope==2);cases=cases+1 end
for _,stage in ipairs({-1,0,1,3,4}) do local c,j=fresh();local p=new(92,stage,1,0,true);assert(j(92,4,"mission") and p.stage==stage and p.neck==1 and p.swaps==0);cases=cases+1 end
do local c,j=fresh();local p=new(92,1,0,0,true);focus[92]=false;assert(c(92,4,"elvenhair rope")==false and p.stage==1 and p.addcalls==0);p.stage=2;p.neck=1;assert(j(92,4,"mission")==false and p.swaps==0);cases=cases+1 end
do local c,j=fresh();local p=new(92,1,0,0,true);p.real=false;assert(c(92,4,"elvenhair rope")==false and p.stage==1 and p.addcalls==0);p.stage=2;p.neck=1;assert(j(92,4,"mission")==false and p.swaps==0);cases=cases+1 end
do local c,j=fresh();local p=new(92,1,0,0,true);local other=new(93,1,0,0,true);assert(c(92,4,"elvenhair rope") and p.stage==2 and p.neck==1 and other.stage==1 and other.neck==0);assert(j(92,4,"mission") and p.stage==3 and other.stage==1 and other.rope==0);cases=cases+1 end
return cases

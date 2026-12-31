local script=...
local cb,greet,actors,focus,messages
TRUE=true;CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONTHINK=3;CALLBACK_ONRELEASEFOCUS=19;CALLBACK_CREATURE_SAY=20;MESSAGE_WALKAWAY=4;MESSAGE_FAREWELL=5;MESSAGE_GREET=6
Angelion18={environment=function()return setmetatable({}, {__index=_G})end,client=function(i)return assert(({[8310]=954,[8867]=8039,[8869]=8041,[8853]=8025,[8883]=8055})[i])end}
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then cb=f elseif k==CALLBACK_GREET then greet=f end end
 function n:say(msg,id)if type(msg)=='table' then for _,line in ipairs(msg)do n:say(line,id)end else messages[id][#messages[id]+1]=msg end end
 function n:setMessage()end;function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
local proto={}
function proto:isPlayer()return true end
function proto:getLevel()return self.level end
function proto:isSorcerer()return self.voc==1 end
function proto:isDruid()return self.voc==2 end
function proto:isPaladin()return self.voc==3 end
function proto:isKnight()return self.voc==4 end
function proto:getItemCount(k)return self.items[k] or 0 end
function proto:setStorageValue(k,v)
 assert(k==65100)
 if v==3 then assert(self.exchanged and self.items[self.reward]==self.oldReward+1)end
 self.storage[k]=v
end
function proto:exchangeItemsExact(remove,cost,reward,count)
 assert(remove==954 and cost==1 and reward==self.reward and count==1 and self.storage[65100]==2)
 self.calls=self.calls+1
 if not self.fit then return false,1 end
 assert(self.items[954]>=1);self.items[954]=self.items[954]-1;self.items[reward]=self.items[reward]+1;self.exchanged=true;return true,0
end
function Player(id)return actors[id] end
function msgcontains(str,t)return str:lower():find(t:lower(),1,true)~=nil end
function getPlayerLevel(id)return actors[id].level end
function getPlayerStorageValue(id,key)return actors[id].storage[key] or -1 end
function setPlayerStorageValue(id,key,value)actors[id]:setStorageValue(key,value)end
function getPlayerItemCount(id,item)return actors[id].items[item] or 0 end
function doPlayerRemoveItem()error('legacy removal must not execute')end
function doPlayerAddItem()error('legacy floor-capable grant must not execute')end
function openAngelionShop()error('not in this stage')end
local rewards={8039,8041,8025,8055}
local function fixture(id,voc,stage,count,fit,level,prior)
 local reward=rewards[voc]
 local items={[954]=count};if reward then items[reward]=prior or 0 end
 local p=setmetatable({voc=voc,level=level or 80,storage={[65100]=stage},items=items,fit=fit,calls=0,reward=reward,oldReward=prior or 0},{__index=proto})
 actors[id]=p;focus[id]=true;messages[id]={};greet(id);return p
end
local function reset()actors,focus,messages={},{},{};assert(load(script))()end
local function success(id)
 for _,s in ipairs(messages[id])do if s:find('AMAZING',1,true) then return true end end
 return false
end
local n=0
for voc=1,4 do
 reset();local p=fixture(1,voc,2,2,true,80,1);cb(1,4,'mission');assert(p.storage[65100]==3 and p.items[954]==1 and p.items[p.reward]==2 and p.calls==1 and success(1));n=n+1
 cb(1,4,'mission');cb(1,4,'yes');assert(p.storage[65100]==3 and p.items[954]==1 and p.items[p.reward]==2 and p.calls==1);n=n+1
 reset();p=fixture(1,voc,2,2,false,80,1);cb(1,4,'mission');assert(p.storage[65100]==2 and p.items[954]==2 and p.items[p.reward]==1 and p.calls==1 and not success(1) and messages[1][#messages[1]]=='You do not have enough room or capacity.');n=n+1
 cb(1,4,'mission');assert(p.storage[65100]==2 and p.items[954]==2 and p.items[p.reward]==1 and p.calls==2 and not success(1));n=n+1
 p.fit=true;cb(1,4,'mission');assert(p.storage[65100]==3 and p.items[954]==1 and p.items[p.reward]==2 and p.calls==3 and success(1));n=n+1
 reset();p=fixture(1,voc,2,0,true);cb(1,4,'mission');assert(p.storage[65100]==2 and p.items[954]==0 and p.items[p.reward]==0 and p.calls==0 and not success(1));n=n+1
 reset();p=fixture(1,voc,-1,1,true,80);cb(1,4,'mission');cb(1,4,'yes');assert(p.storage[65100]==1 and p.items[954]==1 and p.calls==0);n=n+1
end
reset();local p=fixture(1,1,-1,1,true,79);cb(1,4,'mission');cb(1,4,'yes');assert(p.storage[65100]==-1 and p.calls==0);n=n+1
reset();p=fixture(1,1,2,1,true);focus[1]=false;assert(cb(1,4,'mission')==false and p.calls==0 and p.storage[65100]==2);n=n+1
reset();p=fixture(1,1,2,1,true);local other=fixture(2,2,2,1,false);cb(1,4,'mission');assert(p.storage[65100]==3 and other.storage[65100]==2 and other.calls==0 and other.items[954]==1);n=n+1
return n

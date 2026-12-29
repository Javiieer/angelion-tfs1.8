local script=...
local cb,greet,release,actors,focus,messages
TRUE=true;CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;CALLBACK_ONRELEASEFOCUS=3
Angelion18={environment=function()return setmetatable({}, {__index=_G})end}
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
NpcHandler={new=function()
 local n={}
 function n:isFocused(id)return focus[id] end
 function n:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then cb=f elseif k==CALLBACK_GREET then greet=f elseif k==CALLBACK_ONRELEASEFOCUS then release=f end end
 function n:say(msg,id)if type(msg)=='table' then for _,line in ipairs(msg)do n:say(line,id)end else messages[id][#messages[id]+1]=msg end end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
function msgcontains(str,t)return str:lower():find(t:lower(),1,true)~=nil end
function getPlayerStorageValue(id,key)return actors[id].storage[key] or -1 end
function setPlayerStorageValue(id,key,value)actors[id].storage[key]=value end
function doPlayerRemoveItem(id,item,count)
 assert(item==11128 and count==1)
 local p=actors[id];p.attempts=p.attempts+1
 if p.items<1 then return false end
 p.items=p.items-1;return true
end
function doPlayerAddExp(id,exp)assert(exp==5000);actors[id].xp=actors[id].xp+exp end
local function fixture(id,tomes,stage)
 actors[id]={items=tomes,storage={[85300]=stage},xp=0,attempts=0};focus[id]=true;messages[id]={};assert(greet(id));return actors[id]
end
local function reset()actors,focus,messages={},{},{};assert(load(script))()end
local function state(p,tomes,stage,xp,attempts)
 assert(p.items==tomes and p.storage[85300]==stage and p.xp==xp and p.attempts==attempts)
end
local n=0
reset();local p=fixture(1,14,-1)
for i=1,14 do
 cb(1,4,'tome');state(p,15-i,i==1 and -1 or math.min(i-1,12),math.max(0,i-13)*5000,i-1)
 cb(1,4,'yes');state(p,14-i,math.min(i,12),math.max(0,i-12)*5000,i);n=n+1
end
cb(1,4,'tome');cb(1,4,'yes');state(p,0,12,10000,15);n=n+1
cb(1,4,'yes');state(p,0,12,10000,15);n=n+1
for _,reply in ipairs({'no','weather','not yes','yes please','noyes','no thank you'})do
 reset();p=fixture(1,2,-1);cb(1,4,'tome');cb(1,4,reply);state(p,2,-1,0,0);cb(1,4,'yes');state(p,2,-1,0,0);n=n+1
end
reset();p=fixture(1,2,-1);cb(1,4,'tome');cb(1,4,' YES  ');state(p,1,1,0,1);n=n+1
reset();p=fixture(1,2,-1);cb(1,4,'yes');state(p,2,-1,0,0);n=n+1
reset();p=fixture(1,0,-1);cb(1,4,'tome');cb(1,4,'yes');state(p,0,-1,0,1);p.items=1;cb(1,4,'yes');state(p,1,-1,0,1);n=n+1
reset();p=fixture(1,2,-1);cb(1,4,'tome');assert(release(1));focus[1]=false;assert(cb(1,4,'yes')==false);focus[1]=true;assert(greet(1));cb(1,4,'yes');state(p,2,-1,0,0);n=n+1
reset();p=fixture(1,2,-1);cb(1,4,'tome');assert(greet(1));cb(1,4,'yes');state(p,2,-1,0,0);n=n+1
reset();p=fixture(1,2,-1);local other=fixture(2,2,-1);cb(1,4,'tome');cb(2,4,'yes');state(other,2,-1,0,0);cb(1,4,'yes');state(p,1,1,0,1);n=n+1
reset();p=fixture(1,2,-1);cb(1,4,'tome');cb(1,4,'tome');cb(1,4,'yes');state(p,1,1,0,1);n=n+1
return n

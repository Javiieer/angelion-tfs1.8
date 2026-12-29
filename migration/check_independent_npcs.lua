local script,npc,expected=...
local cb,greet,players,focused,dialog,queue,handler
Angelion18={environment=function() return setmetatable({}, {__index=_G}) end}
CALLBACK_MESSAGE_DEFAULT=1;CALLBACK_GREET=2;MESSAGE_GREET=1;MESSAGE_FAREWELL=2;MESSAGE_WALKAWAY=3
KeywordHandler={new=function()return{}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return{}end}
function msgcontains(str,token)return str:lower():find(token:lower(),1,true)~=nil end
function getPlayerStorageValue(id,k)return players[id][k] or -1 end
function setPlayerStorageValue(id,k,v)players[id][k]=v end
function selfSay(msg,id)
 assert(type(msg)=='string' and focused[id], 'native selfSay requires string and live focus')
 dialog[id][#dialog[id]+1]=msg
end
NpcHandler={new=function()
 local n={};handler=n
 function n:setCallback(k,f)if k==CALLBACK_MESSAGE_DEFAULT then cb=f elseif k==CALLBACK_GREET then greet=f end end
 function n:isFocused(id)return focused[id] end
 function n:say(msg,id)
  assert(focused[id] and type(msg)=='table')
  queue[id]={table.unpack(msg)}
 end
 function n:releaseFocus(id)queue[id]=nil;focused[id]=nil end
 function n:setMessage()end
 function n:addModule()end
 function n:onCreatureAppear()end;function n:onCreatureDisappear()end;function n:onCreatureSay()end;function n:onThink()end
 return n
end}
local function reset()
 players={[1]={},[2]={}};focused={[1]=true,[2]=true};dialog={[1]={},[2]={}};queue={}
 assert(load(script))();assert(greet(1) and greet(2))
end
local function equal(a,b)
 assert(a and #a==#b)
 for i,v in ipairs(b) do assert(a[i]==v,i)end
end
local function flush(id)
 for _,text in ipairs(queue[id] or {}) do selfSay(text,id)end
 queue[id]=nil
end
local key=npc=='lugri' and 14003 or 14004
local journal=npc=='lugri' and 14503 or 14504
local threshold=npc=='lugri' and 4000 or 5000
local boss=npc=='lugri' and 14103 or 14104
local checks=0
reset();cb(1,4,'task');equal(queue[1],expected[1]);assert(not queue[2] and not players[1][key]);checks=checks+1
cb(2,4,'yes');assert(not players[2][key] and not queue[2]);checks=checks+1
flush(1);equal(dialog[1],expected[1]);assert(#dialog[2]==0);checks=checks+1
cb(1,4,'yes');assert(players[1][key]==0 and players[1][journal]==1 and not players[1][boss] and not players[2][key]);if npc=='lugri' then equal(queue[1],expected[4])else assert(dialog[1][#dialog[1]]:find('Come back to me',1,true))end;checks=checks+1
cb(1,4,'yes');assert(players[1][key]==0 and players[1][journal]==1 and not players[2][key]);checks=checks+1
reset();cb(1,4,'task');cb(2,4,'task');handler:releaseFocus(1);assert(not queue[1] and queue[2]);flush(2);equal(dialog[2],expected[1]);assert(#dialog[1]==0 and not players[1][key]);focused[1]=true;assert(greet(1));cb(1,4,'yes');assert(not players[1][key]);checks=checks+1
reset();players[1][key]=threshold-1;cb(1,4,'task');assert(not players[1][boss] and not queue[1]);players[1][key]=threshold;cb(1,4,'task');assert(players[1][boss]==1 and not players[2][boss]);if npc=='lugri' then equal(queue[1],expected[2])end;checks=checks+1
if npc=='lugri' then
 reset();players[1][key]=threshold;players[1][boss]=2;cb(1,4,'task');equal(dialog[1],expected[3]);assert(not focused[1] and not queue[1] and players[1][boss]==3 and #dialog[2]==0);checks=checks+1
 cb(1,4,'task');assert(#dialog[1]==2 and players[1][boss]==3);checks=checks+1
end
return checks

"""Standalone deterministic Lupa tests for Lazaran; no game/runtime."""
import unittest
from pathlib import Path
from lupa.lua55 import LuaRuntime

SOURCE=(Path(__file__).parent/'lua/lazaran.lua').read_text('utf8')
STUB=r'''
Angelion18={environment=function() return _G end,client=function(id) return ({[11073]=10159,[2562]=3465,[11111]=10198})[id] or id end}
CALLBACK_MESSAGE_DEFAULT=1 CALLBACK_ONADDFOCUS=18 CALLBACK_ONRELEASEFOCUS=19
TALKTYPE_PRIVATE_NP=5 RETURNVALUE_NOERROR=0 FLUID_BEER=3
local callbacks={}
local npcId=101
local states={[101]={focuses={}},[102]={focuses={}}}
local players={} local npcs={}
local now=0 local queue={} local log={} local speech_ok=true
local function say(cid,msg,kind,who)
 log[#log+1]={cid=cid,msg=msg,kind=kind,who=who,t=now}
end
for _,id in ipairs({101,102}) do
 local self={id=id,x=10,y=10,z=7}
 function self:getId() return self.id end
 function self:getPosition() return {x=self.x,y=self.y,z=self.z} end
 function self:say(msg,kind,ghost,p,pos)
  assert(npcId==nil,"timer incorrectly ran with native script context")
  assert(kind==TALKTYPE_PRIVATE_NP and ghost==false and pos.x==self.x and pos.y==self.y)
  if not speech_ok then return false end
  say(p.id,msg,kind,self.id);return true
 end
 npcs[id]=self
end
function Npc(id) return npcs[id or npcId] end
function Player(id) return players[id] end
KeywordHandler={new=function() return {} end}
NpcSystem={parseParameters=function() end}
FocusModule={new=function() return {} end}
NpcHandler={new=function()
 return {setCallback=function(_,k,f) callbacks[k]=f end,
 addModule=function() end,
 getNpcState=function() assert(npcId);return states[npcId] end,
 isFocused=function(_,cid) for _,v in pairs(states[npcId].focuses) do if v==cid then return true end end return false end}
end}
function selfSay(msg,cid)
 assert(npcId,"legacy selfSay without current NPC");say(cid,msg,5,npcId)
end
function msgcontains(msg,key)
 if msg==nil or key==nil then return false end
 msg,key=msg:lower(),key:lower()
 if msg==key then return true end
 return msg:find(key) and not msg:find('(%w+)'..key)
end
function addEvent(f,delay,...)
 local a={...};for _,v in ipairs(a) do assert(type(v)=='number' or type(v)=='string') end
 queue[#queue+1]={f=f,t=now+delay,a=a};return #queue
end
function advance(ms)
 local cutoff=now+ms
 while true do
  local k
  for i,e in ipairs(queue) do if e.t<=cutoff and (not k or e.t<queue[k].t) then k=i end end
  if not k then break end
  local e=table.remove(queue,k);now=e.t
  local old=npcId;npcId=nil;e.f(table.unpack(e.a));npcId=old
 end
 now=cutoff
end
function add(cid,stage,skulls,room)
 local p={id=cid,guid=cid+1000,stage=stage,skulls=skulls or 0,room=room~=false,x=10,y=10,z=7,aid=0,rewards=0,removed=0}
 function p:getGuid()return self.guid end
 function p:getItemCount(id,subtype)
  assert(id==3465 and subtype==3);return self.beer and 1 or 0
 end
 function p:exchangeItemsExact(id,n,r,m,subtype)
  assert(id==3465 and n==1 and r==10198 and m==1 and subtype==3)
  self.exchanges=(self.exchanges or 0)+1
  if not self.room or not self.beer then return false,1 end
  self.beer=nil;self.rewards=self.rewards+1;return true,0
 end
 function p:getStorageValue(k)assert(k==17935);return self.stage end
 function p:setStorageValue(k,v)assert(k==17935);self.stage=v end
 function p:getPosition()return {x=self.x,y=self.y,z=self.z} end
 function p:addItemEx(item,drop)
  assert(not drop and item.id==10159 and item.aid==24151)
  if not self.room then return 1 end
  self.skulls=self.skulls+1;self.aid=item.aid;return 0
 end
 players[cid]=p;return p
end
function focus(cid)
 local fs=states[npcId].focuses;fs[cid]=cid;assert(callbacks[18](cid))
end
function release(cid)
 states[npcId].focuses[cid]=nil;assert(callbacks[19](cid))
end
function talk(cid,msg) return callbacks[1](cid,4,msg) end
function selectNpc(id) npcId=id end
function setSpeech(ok) speech_ok=ok end
function doPlayerRemoveItem(cid,item,n)
 assert(item==11073 and n==1)
 local p=players[cid];if p.skulls==0 then return false end
 p.skulls=p.skulls-1;return true
end
local removedItems=0
Game={createItem=function(id,n)
 assert(id==10159 and n==1)
 local i={id=id}
 function i:setActionId(aid)self.aid=aid end
 function i:remove()removedItems=removedItems+1 end
 return i
end}
function removedCount()return removedItems end
function getPlayerItemById(cid,deep,id,subtype)
 assert(deep and id==2562 and subtype==3);return {uid=players[cid].beer and cid or 0}
end
function doRemoveItem(cid)players[cid].beer=nil end
function doPlayerAddItem(cid,id,n)assert(id==11111 and n==1);local p=players[cid];if not p.room then p.floor=(p.floor or 0)+1;return false end;p.rewards=p.rewards+1 end
function spoken(cid) local out={} for _,e in ipairs(log) do if e.cid==cid then out[#out+1]=e.msg end end return table.concat(out,"\n") end
function count(cid) local n=0 for _,e in ipairs(log) do if e.cid==cid then n=n+1 end end return n end
'''
class Lazaran(unittest.TestCase):
    def run_case(self,script):
        l=LuaRuntime();l.execute(STUB);l.execute(SOURCE);l.execute(script)

    def test_initial_stage_and_delayed_accept(self):
        self.run_case(r'''
local p=add(1,-1);focus(1);talk(1,"help");talk(1,"yes");assert(p.stage==1)
talk(1,"mission");talk(1,"yes");assert(p.stage==1 and count(1)==3)
advance(3499);assert(count(1)==3);advance(1)
assert(spoken(1):find("green men came with wolves",1,true));talk(1,"yes");assert(p.stage==2)
talk(1,"help");talk(1,"yes");assert(p.stage==2)
''')

    def test_stage4_exact_lines_and_capacity(self):
        self.run_case(r'''
local p=add(1,4,0,false);focus(1);talk(1,"mission");talk(1,"yes");assert(p.stage==4)
advance(3500);assert(count(1)==2 and spoken(1):find("Me and Ulala talk about land outside",1,true))
advance(3500);assert(count(1)==3 and spoken(1):find("What holy skull sees, tribe sees",1,true))
talk(1,"yes");assert(p.stage==4 and p.skulls==0 and removedCount()==1)
p.room=true;talk(1,"mission");advance(7000);talk(1,"yes");assert(p.stage==5 and p.skulls==1 and p.aid==24151)
talk(1,"yes");assert(p.stage==5 and p.skulls==1)
talk(1,"help");talk(1,"yes");assert(p.stage==5 and p.skulls==1)
''')

    def test_focus_token_and_new_prompt_cancel(self):
        self.run_case(r'''
local p=add(1,4);focus(1);talk(1,"mission");advance(3000)
release(1);focus(1);advance(4000);assert(count(1)==1);talk(1,"yes");assert(p.stage==4)
talk(1,"mission");advance(2000);talk(1,"mission");advance(1500)
assert(count(1)==3);advance(2000);assert(count(1)==4);talk(1,"cancel")
advance(3500);talk(1,"yes");assert(p.stage==4 and p.skulls==0 and count(1)==4)
talk(1,"mission");talk(1,"help");advance(7000);talk(1,"yes");assert(p.stage==4 and count(1)==5)
''')

    def test_location_guid_stage_and_speech_guard(self):
        self.run_case(r'''
local p=add(1,4);focus(1);talk(1,"mission");p.x=15;advance(7000);assert(count(1)==1);p.x=10;talk(1,"yes");assert(p.stage==4)
talk(1,"mission");p.z=8;advance(7000);assert(count(1)==2);p.z=7
talk(1,"mission");p.guid=999;advance(7000);assert(count(1)==3)
talk(1,"mission");p.stage=6;advance(7000);assert(count(1)==4)
talk(1,"yes");assert(p.stage==6);p.stage=4
talk(1,"mission");setSpeech(false);advance(7000);talk(1,"yes");assert(p.stage==4 and p.skulls==0)
''')

    def test_parallel_players_and_npc_instances(self):
        self.run_case(r'''
local a,b=add(1,4),add(2,1)
focus(1);talk(1,"mission")
selectNpc(102);focus(2);talk(2,"mission")
advance(3500);assert(count(1)==2 and count(2)==2);talk(2,"yes");assert(b.stage==2 and a.stage==4)
selectNpc(101);advance(3500);talk(1,"yes");assert(a.stage==5 and a.skulls==1)
''')

    def test_stage17_delivery_and_later_original_exchange(self):
        self.run_case(r'''
local p=add(1,17);focus(1);talk(1,"mission");advance(4000)
assert(p.stage==17 and spoken(1):find("prepare afterparty",1,true))
release(1);advance(4000);assert(p.stage==17)
focus(1);talk(1,"mission");advance(7999);assert(p.stage==17);advance(1)
assert(p.stage==18 and spoken(1):find("POT of brown water",1,true))
talk(1,"yes");assert(p.stage==18)
p.beer=true;talk(1,"mission");talk(1,"yes");assert(p.stage==19 and p.rewards==1 and not p.beer)
''')

    def test_missing_items_and_existing_transitions(self):
        self.run_case(r'''
local p=add(1,3);focus(1);talk(1,"mission");talk(1,"yes");assert(p.stage==3)
p.skulls=1;talk(1,"yes");assert(p.stage==3 and p.skulls==1)
talk(1,"mission");talk(1,"yes");assert(p.stage==4 and p.skulls==0)
p.stage=6;talk(1,"mission");talk(1,"yes");assert(p.stage==6)
p.skulls=1;talk(1,"mission");talk(1,"yes");assert(p.stage==7 and p.skulls==0)
talk(1,"mission");talk(1,"yes");assert(p.stage==8)
''')


    def test_final_subtype_cancel_capacity_retry_and_persistence(self):
        self.run_case(r'''
local p=add(1,18,0,false);local q=add(2,18)
focus(1);focus(2)
p.water=true;q.beer=true
talk(1,"mission");talk(1,"yes")
assert(p.stage==18 and p.water and p.rewards==0 and not p.exchanges)
p.beer=true;talk(1,"mission");talk(1,"no");talk(1,"yes")
assert(p.stage==18 and p.beer and not p.exchanges)
talk(1,"mission");talk(1,"yesterday");talk(1,"yes")
assert(p.stage==18 and p.beer and not p.exchanges)
talk(1,"mission");talk(2,"yes");assert(q.stage==18 and q.beer)
talk(1,"yes");assert(p.stage==18 and p.beer and p.rewards==0 and p.exchanges==1 and not p.floor)
talk(1,"yes");assert(p.exchanges==1)
p.room=true;talk(1,"mission");talk(1,"yes")
assert(p.stage==19 and not p.beer and p.water and p.rewards==1 and p.exchanges==2)
p.beer=true;release(1);focus(1);talk(1,"mission");talk(1,"yes")
assert(p.stage==19 and p.beer and p.rewards==1)
talk(2,"mission");talk(2,"yes");assert(q.stage==19 and q.rewards==1 and not q.beer)
''')

if __name__=='__main__':unittest.main()

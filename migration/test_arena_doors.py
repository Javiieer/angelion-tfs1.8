"""Targeted native-API mocks, no server, map mutation or DB."""
import ast
import unittest
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).parent
SOURCE=(HERE/'lua/arena_doors.lua').read_text('utf8')
STUB=r'''
MESSAGE_INFO_DESCR=22
CONST_PROP_BLOCKSOLID=1
RETURNVALUE_NOERROR=0
CONST_ME_NONE=0
function Position(x,y,z) return {x=x,y=y,z=z} end
function same(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end
local tiles={}
local function key(p) return p.x..":"..p.y..":"..p.z end
function Tile(p) return tiles[key(p)] end
function addTile(p,ground,solid,query)
 local t={}
 function t:getGround() return ground and true or nil end
 function t:hasProperty(prop) assert(prop==CONST_PROP_BLOCKSOLID);return solid end
 function t:queryAdd(player,flags) assert(player and flags==0);return query end
 tiles[key(p)]=t
end
function fixture(aid,rank,paid,from)
 tiles={}
 local pos=Position(10,20,7)
 local item={aid=aid,pos=pos}
 function item:getActionId() return self.aid end
 function item:getPosition() return self.pos end
 local p={pos=from,rank=rank,paid=paid,calls=0,messages={},teleport=true}
 function p:getStorageValue(k)
  if k==42355 then return self.rank elseif k==42351 then return self.paid end
  error("unexpected storage")
 end
 function p:sendTextMessage(kind,msg)
  assert(kind==MESSAGE_INFO_DESCR);self.messages[#self.messages+1]=msg
 end
 function p:getPosition()return self.pos end
 function p:teleportTo(dest,push,effect)
  assert(push==true and effect==CONST_ME_NONE)
  self.calls=self.calls+1
  if not self.teleport then return false end
  self.pos=dest;return true
 end
 return p,item,pos
end
function permit(aid,rank,paid,side,dy)
 local p,d,at=fixture(aid,rank,paid,Position(10+side,20+(dy or 0),7))
 local dest=Position(10-side,20,7);addTile(dest,true,false,0)
 assert(callback(p,d,at,nil,nil)==true)
 assert(same(p.pos,dest) and p.calls==1 and #p.messages==0)
 assert(p.rank==rank and p.paid==paid and d.aid==aid and same(d.pos,at))
end
function refuse(aid,rank,paid,msg,side)
 local from=Position(10+side,20,7)
 local p,d,at=fixture(aid,rank,paid,from);addTile(Position(10-side,20,7),true,false,0)
 assert(callback(p,d,at,nil,nil)==true)
 assert(same(p.pos,from) and p.calls==0 and #p.messages==1 and p.messages[1]==msg)
 assert(p.rank==rank and p.paid==paid and d.aid==aid and same(d.pos,at))
end
'''
class ArenaDoors(unittest.TestCase):
    def checked(self,code):
        l=LuaRuntime()
        l.execute(STUB)
        l.globals().callback=l.execute(SOURCE)
        l.execute(code)

    def test_generator_only_exact_use_branch(self):
        generator=(HERE/'angelion.py').read_text()
        m=ast.parse(generator)
        f=next(n for n in ast.walk(m) if isinstance(n,ast.FunctionDef) and n.name=='adapted')
        # The branch must return precisely the template, with no dependency on target conversion.
        env={'LUA':HERE/'lua'}
        exec(compile(ast.Module(body=[f],type_ignores=[]),str(HERE/'angelion.py'),'exec'),env)
        self.assertEqual(env['adapted'](None,'quests/arenadoors.lua','Use',''),SOURCE.rstrip())
        self.assertEqual(generator.count("if rel == 'quests/arenadoors.lua' and kind == 'Use':"),1)

    def test_paid_directions_and_diagonal(self):
        self.checked('permit(42357,0,1,-1);permit(42357,0,1,1);permit(42357,0,1,-1,1)')

    def test_exact_rank_thresholds_both_directions(self):
        self.checked('''
for _,side in ipairs({-1,1}) do
 permit(42366,1,0,side);permit(42366,3,0,side)
 permit(42376,2,0,side);permit(42376,3,0,side)
 permit(42386,3,0,side)
end''')

    def test_denied_rank_and_payment_and_unknown_selector(self):
        self.checked('''
for _,side in ipairs({-1,1}) do
 refuse(42357,3,0,"You must pay first.",side)
 refuse(42357,0,-1,"You must pay first.",side)
 refuse(42357,0,2,"You must pay first.",side)
 refuse(42366,0,1,"You can not enter room.",side)
 refuse(42376,1,1,"You can not enter room.",side)
 refuse(42386,2,1,"You can not enter room.",side)
 refuse(42386,4,1,"You can not enter room.",side)
 refuse(999,3,1,"You can not enter room.",side)
end''')

    def test_invalid_position_and_target_is_unused(self):
        self.checked('''
for _,from in ipairs({Position(10,19,7),Position(8,20,7),Position(9,20,6),Position(9,22,7)}) do
 local p,d,at=fixture(42357,0,1,from)
 assert(callback(p,d,at,nil,nil)==true and p.calls==0 and same(p.pos,from))
end
local p,d,at=fixture(42357,0,1,Position(9,20,7));addTile(Position(11,20,7),true,false,0)
assert(callback(p,d,Position(11,20,7),nil,nil)==true and p.calls==0)
assert(callback(p,d,nil,nil,nil)==true and p.calls==0)
assert(callback(p,nil,at)==true and p.calls==0)
local poison=setmetatable({},{__index=function() error("target accessed") end})
assert(callback(p,d,at,poison,poison)==true and p.calls==1)
''')

    def test_missing_blocked_and_failed_teleport(self):
        self.checked('''
for _,case in ipairs({{false,false,0},{true,true,0},{true,false,1}}) do
 local from=Position(9,20,7);local p,d,at=fixture(42366,1,0,from)
 addTile(Position(11,20,7),case[1],case[2],case[3])
 assert(callback(p,d,at,nil,nil)==true and p.calls==0 and same(p.pos,from))
 assert(p.messages[1]=="You can not enter room.")
end
local from=Position(9,20,7);local p,d,at=fixture(42366,1,0,from)
assert(callback(p,d,at,nil,nil)==true and p.calls==0 and same(p.pos,from))
addTile(Position(11,20,7),true,false,0);p.teleport=false
assert(callback(p,d,at,nil,nil)==true and p.calls==1 and same(p.pos,from))
assert(p.messages[#p.messages]=="You can not enter room.")
''')

if __name__=='__main__':unittest.main()

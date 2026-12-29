"""Source and mock gate shielding matrix, pure offline Lua, no engine."""
import argparse,hashlib,json,re
from pathlib import Path
from zipfile import ZipFile
from lupa.lua55 import LuaRuntime
MOCK=r'''
local pm={__eq=function(a,b)return a.x==b.x and a.y==b.y and a.z==b.z end}
function Position(x,y,z)return setmetatable({x=x,y=y,z=z},pm) end
local function key(p)return p.x..","..p.y..","..p.z end
function Tile(p)return world[key(p)] end
Angelion18={client=function(id)return assert(({1945,1946})[0] or ({[1945]=2772,[1946]=2773,[1524]=2162,[1526]=2164,[1050]=1295,[1049]=1294})[id],id)end}
local function object(p,id,aid,uid)
 local o={id=id,p=p,aid=aid or 0,uid=uid or 70000,count=1}
 function o:getId()return self.id end
 function o:getPosition()return self.p end
 function o:getActionId()return self.aid end
 function o:getUniqueId()return self.uid end
 function o:getCount()return self.count end
 function o:transform(id)
  if self.fail==id then return true end -- Lua API may falsely return success.
  if self.throw==id then error("simulated transformation error") end
  self.id=id;return true
 end
 return o
end
local function tile(p,ground,obj)
 local t={g={getId=function()return ground end},items={obj},count=0}
 function t:getGround()return self.g end
 function t:getItems()return self.items end
 function t:getCreatureCount()return self.count end
 world[key(p)]=t;return t
end
function setup(aid,anchor,cells,rail,wall)
 world={};messages={}
 local p=Position(table.unpack(anchor));lever=object(p,2772,aid)
 lt=tile(p,7350,lever);pieces={}
 for _,a in ipairs(cells) do
  local p=Position(table.unpack(a));local o=object(p,rail,0)
  local t=tile(p,429,o);pieces[#pieces+1]={o,t}
 end
 actor={sendCancelMessage=function(self,s)messages[#messages+1]=s end}
 return actor,lever
end
function check(gate,aid,anchor,cells,rail,wall,mode)
 local p,item=setup(aid,anchor,cells,rail,wall)
 local function ids(expected,leverId)
  assert(lever.id==leverId)
  for _,x in ipairs(pieces)do assert(x[1].id==expected)end
 end
 if mode=="cycle" then
  assert(gate(p,item)==true);ids(wall,2773)
  assert(gate(p,item)==true);ids(rail,2772)
  assert(gate(p,item)==true);ids(wall,2773)
  assert(gate(p,item)==true);ids(rail,2772);assert(#messages==0)
 elseif mode=="occupied" then
  pieces[#pieces][2].count=1;assert(gate(p,item)==true);ids(rail,2772);assert(#messages==1)
 elseif mode=="wrongground" then
  pieces[#pieces][2].g={getId=function()return 1 end};assert(gate(p,item)==true);ids(rail,2772)
 elseif mode=="extra" then
  local t=pieces[#pieces][2];t.items[2]=object(t.items[1].p,rail,0);assert(gate(p,item)==true);ids(rail,2772)
 elseif mode=="tagged" then
  pieces[#pieces][1].aid=123;assert(gate(p,item)==true);ids(rail,2772)
 elseif mode=="uid" then
  pieces[#pieces][1].uid=42;assert(gate(p,item)==true);ids(rail,2772)
 elseif mode=="outofsync" then
  pieces[#pieces][1].id=wall;assert(gate(p,item)==true)
  assert(lever.id==2772 and pieces[#pieces][1].id==wall);for i=1,#pieces-1 do assert(pieces[i][1].id==rail)end
 elseif mode=="wronganchor" then
  local clone=object(Position(anchor[1]+1,anchor[2],anchor[3]),2772,aid)
  assert(gate(p,clone)==true);ids(rail,2772)
 elseif mode=="foreignlever" then
  local clone=object(Position(table.unpack(anchor)),2772,aid)
  assert(gate(p,clone)==true);ids(rail,2772)
 elseif mode=="rollback" then
  pieces[#pieces][1].fail=wall;assert(gate(p,item)==true);ids(rail,2772);assert(#messages==1)
 elseif mode=="rollbackthrow" then
  pieces[#pieces][1].throw=wall;assert(gate(p,item)==true);ids(rail,2772);assert(#messages==1)
 elseif mode=="leverfail" then
  lever.fail=2773;assert(gate(p,item)==true);ids(rail,2772);assert(#messages==1)
 elseif mode=="reverseblocked" then
  assert(gate(p,item)==true);pieces[#pieces][2].count=1;assert(gate(p,item)==true);ids(wall,2773)
 else error(mode) end
end
'''
# Explicit base original donor parity and all other generated files identical.
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def verify(root,base,candidate,source):
    rel='angelion/mechanisms.lua'
    b={str(p.relative_to(base)):sha(p) for p in base.rglob('*') if p.is_file()};c={str(p.relative_to(candidate)):sha(p) for p in candidate.rglob('*') if p.is_file()}
    assert len(b)==len(c)==1397 and b.keys()==c.keys() and {k for k in b if b[k]!=c[k]}=={rel}
    original=(base/rel).read_text();new=(candidate/rel).read_text();marker='-- Coordinates and item types'
    assert new[:new.index(marker)]+source.read_text()==new
    start=new.index('-- Four Inquisition switches shield');end=new.index('function M.gate(player,item)',start)
    restored=new[:start]+new[end:];restored=restored.replace('    if inqShield[n] then return inqShieldSwitch(player,item,n) end\n','',1)
    assert restored==original
    lua=LuaRuntime();lua.execute(MOCK);module=lua.execute(new);count=0
    specs=[]
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
      for i,aid in enumerate(range(12965,12969),1):
        donor=z.read(f'data/actions/scripts/other/inq{i}.lua').decode('utf-8-sig')
        coords=[list(map(int,x)) for x in re.findall(r'wall\d+ = \{x=(\d+), y=(\d+), z=(\d+), stackpos=1\}',donor)]
        anchor={12965:[33240,31722,11],12966:[33224,31722,11],12967:[33224,31734,11],12968:[33240,31734,11]}[aid]
        rail,wall=(2162,1295) if i%2 else (2164,1294)
        assert len(coords)==(13 if i%2 else 9)
        for mode in ('cycle','occupied','wrongground','extra','tagged','uid','outofsync','wronganchor','foreignlever','rollback','rollbackthrow','leverfail','reverseblocked'):
          lua.globals().check(module['gate'],aid,lua.table_from(anchor),lua.table_from([lua.table_from(x) for x in coords]),rail,wall,mode);count+=1
        specs.append({'aid':aid,'cells':len(coords),'rail':rail,'shield':wall,'donor_sha':hashlib.sha256(donor.encode()).hexdigest()})
    return {'pass':True,'cases':count,'specs':specs,'changed_only':rel,'base_sha':b[rel],'candidate_sha':c[rel],'source_sha':sha(source),'other_1396_unchanged':True}
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--root',type=Path,required=True);p.add_argument('--base',type=Path,required=True);p.add_argument('--candidate',type=Path,required=True);p.add_argument('--source',type=Path,required=True);a=p.parse_args();print(json.dumps(verify(a.root,a.base,a.candidate,a.source),indent=2))

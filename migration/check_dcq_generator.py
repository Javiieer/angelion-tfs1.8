"""Portable DCQ token generator exact native action regression."""
import argparse,importlib.util
from pathlib import Path
from zipfile import ZipFile
from lupa import LuaRuntime

def test(root,generated=None):
    spec=importlib.util.spec_from_file_location('mechanisms',root/'migration/mechanisms.py')
    mech=importlib.util.module_from_spec(spec);spec.loader.exec_module(mech)
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
        donor=z.read('data/actions/scripts/dcq/tictac.lua').decode()
    callback=mech.special('dcq/tictac.lua','Use',donor)
    assert 'Angelion18.thing' not in callback and mech.special('dcq/tictac.lua','StepIn',donor) is None
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+callback.rstrip()+'\n'
        assert (generated/'data/angelion/Use/dcq/tictac.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    local mt={__eq=function(a,b)return a.x==b.x and a.y==b.y and a.z==b.z end}
    function Position(x,y,z)
      if type(x)=="table" then return Position(x.x,x.y,x.z) end
      return setmetatable({x=x,y=y,z=z,sendMagicEffect=function(self,n)assert(n==12);effects=effects+1 end},mt)
    end
    origin=Position(32838,32263,14);output=Position(32838,32264,14)
    player={isPlayer=function()return true end};nonplayer={isPlayer=function()return false end}
    Tile=function(p)assert(p==output);if not tilePresent then return nil end;return {getGround=function()return groundPresent and {} or nil end}end
    Game={createItem=function(id,count,p)
      assert((id==6556 or id==6557) and count==1 and p==output)
      createCalls=createCalls+1
      if failItem==id then return nil end
      local it={id=id,removed=false}
      function it:remove()assert(not self.removed);self.removed=true;removed=removed+1 end
      items[#items+1]=it;return it
    end}
    function setup(leverId,uid,p,fi,ft,missingTile,missingGround)
      items={};removed=0;effects=0;createCalls=0;failItem=fi;failTransform=ft
      tilePresent=not missingTile;groundPresent=not missingGround
      lever={id=leverId,uid=uid,p=p,getUniqueId=function(self)return self.uid end,
        getId=function(self)return self.id end,getPosition=function(self)return self.p end,
        transform=function(self,id)if failTransform then return false end;self.id=id;return true end}
    end
    function check(id,n1,n2,calls,rm,fx)
      local a,b=0,0
      for _,it in ipairs(items) do if not it.removed then if it.id==6556 then a=a+1 else b=b+1 end end end
      assert(lever.id==id and a==n1 and b==n2 and createCalls==calls and removed==rm and effects==fx)
    end
    ''')
    lua.globals().action=lua.execute(callback)
    lua.execute(r'''
    setup(2772,12940,origin);assert(action(player,lever,origin,nil));check(2773,1,1,2,0,1)
    assert(action(player,lever,origin,nil));check(2772,1,1,2,0,1)
    assert(action(player,lever,origin,nil));check(2773,2,2,4,0,2)
    assert(action(player,lever,origin,nil));check(2772,2,2,4,0,2)
    setup(2772,12940,origin,6556);assert(action(player,lever,origin));check(2772,0,0,1,0,0)
    setup(2772,12940,origin,6557);assert(action(player,lever,origin));check(2772,0,0,2,1,0)
    setup(2772,12940,origin,nil,true);assert(not action(player,lever,origin));check(2772,0,0,2,2,0)
    setup(2772,12940,origin,nil,false,true);assert(action(player,lever,origin));check(2772,0,0,0,0,0)
    setup(2772,12940,origin,nil,false,false,true);assert(action(player,lever,origin));check(2772,0,0,0,0,0)
    setup(2772,1,origin);assert(not action(player,lever,origin));check(2772,0,0,0,0,0)
    setup(2772,12940,output);assert(not action(player,lever,origin));check(2772,0,0,0,0,0)
    setup(2772,12940,origin);assert(not action(player,lever,output));check(2772,0,0,0,0,0)
    assert(not action(nonplayer,lever,origin));check(2772,0,0,0,0,0)
    setup(1234,12940,origin);assert(not action(player,lever,origin));check(1234,0,0,0,0,0)
    ''')
    print('DCQ UID12940: native no target, pair/open/reset/repeat, exact partial rollback, guard and unrelated object rejection PASS')
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

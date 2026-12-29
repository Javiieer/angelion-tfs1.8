"""Portable Skjaar purchase regression, no server or database."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    template=(root/'migration/lua/skjaar.lua').read_text()
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
        assert (generated/'data/npc/scripts/angelion/Skjaar.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    RETURNVALUE_NOERROR=0
    Angelion18={environment=function() return _G end,client=function(id) assert(id==2089);return 2970 end}
    local function node() return {addChildKeyword=function(self,k,fn,p) self[k[1]]=fn end} end
    handlers={}
    KeywordHandler={new=function() return {addKeyword=function(self,k,fn,p) local n=node();handlers[k[1]]=n;return n end} end}
    NpcHandler={new=function() return {isFocused=function() return focused end,say=function(self,text,cid) assert(cid==92);messages[#messages+1]=text end,addModule=function() end} end}
    NpcSystem={parseParameters=function()end};StdModule={say=function()end};FocusModule={new=function() return {} end}
    local player={}
    Player=function(cid) assert(cid==92);return exists and player or nil end
    function player:getMoney() return balance end
    function player:addItemEx(item,drop)
      assert(drop==false and item.aid==3142 and item.id==2970)
      inserts=inserts+1
      if not fits then return 1 end
      item.inInventory=true;inventory=inventory+1;return 0
    end
    function player:removeMoney(amount)
      assert(amount==1000 and inventory>0)
      debits=debits+1
      if not paid then return false end
      balance=balance-amount;return true
    end
    Game={createItem=function(id,count)
      assert(id==2970 and count==1)
      if not create then return nil end
      return {id=id,setActionId=function(self,aid) self.aid=aid end,remove=function(self)
        assert(not self.removed);self.removed=true
        if self.inInventory then inventory=inventory-1 end
        removals=removals+1;return true
      end}
    end}
    function setup(m,f,p,c,fo,ex,old)
      balance=m;fits=f;paid=p;create=c;focused=fo;exists=ex;inventory=old or 0
      messages={};inserts=0;debits=0;removals=0
    end
    function run(topic)
      return handlers[topic].yes(92,"yes",{}, {}, nil)
    end
    function check(m,k,i,d,r,msg)
      assert(balance==m and inventory==k and inserts==i and debits==d and removals==r)
      assert(messages[#messages]==msg)
    end
    ''')
    lua.execute(template)
    lua.execute(r'''
    setup(2200,true,true,true,true,true);assert(run("key"));check(1200,1,1,1,0,"Here it is.")
    assert(run("mission"));check(200,2,2,2,0,"Here it is.")
    setup(999,true,true,true,true,true);assert(run("key"));check(999,0,0,0,0,"You do not have enough gold.")
    setup(2200,false,true,true,true,true);assert(run("key"));check(2200,0,1,0,1,"You do not have enough room or capacity.")
    setup(2200,true,false,true,true,true,1);assert(run("mission"));check(2200,1,1,1,1,"You do not have enough gold.")
    setup(2200,true,true,false,true,true);assert(run("key"));check(2200,0,0,0,0,"You do not have enough room or capacity.")
    setup(2200,true,true,true,false,true);assert(not run("key"));check(2200,0,0,0,0,nil)
    setup(2200,true,true,true,true,false);assert(not run("key"));check(2200,0,0,0,0,nil)
    assert(handlers.key.no==StdModule.say and handlers.mission.no==StdModule.say)
    ''')
    print('Skjaar: 8 callback cases + cancellation binding PASS')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

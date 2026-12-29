"""Portable exact UID11191 ring grant, native transformed-item identity, no motor/DB."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    template=(root/'migration/lua/rewards.lua').read_text()
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
        assert (generated/'data/angelion/rewards.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    RETURNVALUE_NOERROR=0;MESSAGE_INFO_DESCR=1;CONST_SLOT_RING=9
    player={}
    function player:getStorageValue(key) return flags[key] or -1 end
    function player:setStorageValue(key,value) assert(key==expectedKey);flags[key]=value;marks=marks+1 end
    function player:sendCancelMessage(msg) messages[#messages+1]=msg end
    function player:sendTextMessage(kind,msg) assert(kind==1);messages[#messages+1]=msg end
    function player:addItemExact(id,count)
      generic=generic+1;assert(count==1);return genericSuccess
    end
    function player:getSlotItem(slot) assert(slot==9);return inSlot end
    function player:addItemEx(item,drop)
      assert(drop==false and item.id==3097)
      additions=additions+1
      if mode=="denied" then return 1 end
      item.owner=self
      if mode=="active" then item.id=3099;inSlot=item
      elseif mode=="foreignSlot" then item.id=3099;inSlot={id=3099}
      elseif mode=="wrongId" then item.id=3100
      elseif mode=="foreignOwner" then item.owner={} end
      return 0
    end
    Game={createItem=function(id,count)
      assert(id==3097 and count==1)
      if mode=="createFail" then return nil end
      creates=creates+1
      return {
        id=id,getId=function(self)return self.id end,getCount=function()return 1 end,
        getTopParent=function(self)return self.owner end,
        remove=function(self) assert(not self.removed);self.removed=true;removals=removals+1 end
      }
    end}
    function setup(m,key,st,g)
      mode=m;expectedKey=key;flags={[key]=st};messages={};marks=0;generic=0;adds=0;additions=0;creates=0;removals=0;inSlot=nil;genericSuccess=g
    end
    function check(mark,create,add,remove,fallback,msg)
      assert(marks==mark and creates==create and additions==add and removals==remove and generic==fallback)
      assert(messages[#messages]==msg)
    end
    function prize(key,id) return {key=key,item=id,count=1,message="found",empty="empty"} end
    ''')
    lua.globals().grant=lua.execute(template)
    lua.execute(r'''
    setup("active",11191,-1,true);grant(player,prize(11191,3097));check(1,1,1,0,0,"found");assert(flags[11191]==1)
    grant(player,prize(11191,3097));check(1,1,1,0,0,"empty")
    setup("inactive",11191,-1,true);grant(player,prize(11191,3097));check(1,1,1,0,0,"found")
    setup("denied",11191,-1,true);grant(player,prize(11191,3097));check(0,1,1,1,0,"You do not have enough room or capacity.");assert(flags[11191]==-1)
    mode="active";grant(player,prize(11191,3097));check(1,2,2,1,0,"found")
    for _,m in ipairs({"foreignSlot","wrongId","foreignOwner"}) do setup(m,11191,-1,true);grant(player,prize(11191,3097));check(0,1,1,1,0,"You do not have enough room or capacity.");assert(flags[11191]==-1) end
    setup("createFail",11191,-1,true);grant(player,prize(11191,3097));check(0,0,0,0,0,"You do not have enough room or capacity.")
    setup("active",11191,1,true);grant(player,prize(11191,3097));check(0,0,0,0,0,"empty")
    setup("active",12345,-1,true);grant(player,prize(12345,3097));check(1,0,0,0,1,"found")
    setup("active",11192,-1,true);grant(player,prize(11192,3082));check(1,0,0,0,1,"found")
    setup("active",11192,-1,false);grant(player,prize(11192,3082));check(0,0,0,0,1,"You do not have enough room or capacity.")
    ''')
    print('Fibula UID11191: active/inactive exact pointer, denial/retry/repeat/foreign transform/create failure and other rewards unchanged PASS')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

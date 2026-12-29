"""Portable inventory-only Daniel reward checks; no motor, DB or map."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    template=(root/'migration/lua/daniel_steelsoul.lua').read_text()
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
        assert (generated/'data/npc/scripts/angelion/Daniel Steelsoul.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    CALLBACK_MESSAGE_DEFAULT=7
    callbacks={};actors={};messages={}
    Angelion18={environment=function()return _G end,client=function(id)assert(id==7887);return 814 end}
    KeywordHandler={new=function()return {}end}
    NpcHandler={new=function()return {isFocused=function(self,cid)return actors[cid] and actors[cid].focused end,setCallback=function(self,id,fn)callbacks[id]=fn end,addModule=function()end} end}
    NpcSystem={parseParameters=function()end};FocusModule={new=function()return {}end}
    msgcontains=function(msg,needle)return msg==needle end
    local proto={}
    function proto:addItemExact(id,count,subtype)
      assert(id==814 and count==1 and subtype==1)
      self.calls=self.calls+1
      assert(self.stage>=5 and self.stage~=15)
      if not self.fit then return false,1 end
      self.rewards=self.rewards+1;return true,0
    end
    Player=function(cid)return actors[cid].exists and actors[cid] or nil end
    getPlayerStorageValue=function(cid,key)assert(key==23000);return actors[cid].stage end
    setPlayerStorageValue=function(cid,key,v)assert(key==23000);actors[cid].stage=v end
    selfSay=function(msg,cid)messages[#messages+1]={cid,msg}end
    function setup(cid,stage,fit,focus,exists)
      actors[cid]=setmetatable({stage=stage,fit=fit,focused=focus,exists=exists,rewards=0,calls=0},{__index=proto})
    end
    function send(cid,msg)return callbacks[CALLBACK_MESSAGE_DEFAULT](cid,4,msg)end
    function check(cid,st,count,calls)
      local a=actors[cid];assert(a.stage==st and a.rewards==count and a.calls==calls)
    end
    ''')
    lua.execute(template)
    lua.execute(r'''
    setup(92,-1,true,true,true);send(92,"mission");check(92,-1,0,0)
    send(92,"yes");check(92,1,0,0);send(92,"mission");check(92,1,0,0)
    for stage=1,4 do setup(92,stage,true,true,true);send(92,"mission");check(92,stage,0,0) end
    setup(92,-1,true,true,true);send(92,"mission");send(92,"no");check(92,-1,0,0)
    setup(92,5,true,true,true);send(92,"mission");check(92,15,1,1)
    send(92,"mission");send(92,"yes");check(92,15,1,1)
    setup(92,15,true,true,true);send(92,"mission");check(92,15,0,0)
    setup(92,5,false,true,true);send(92,"mission");check(92,5,0,1)
    assert(messages[#messages][2]=="You do not have enough room or capacity.")
    actors[92].fit=true;send(92,"mission");check(92,15,1,2)
    setup(92,5,true,false,true);assert(not send(92,"mission"));check(92,5,0,0)
    setup(92,5,true,true,false);send(92,"mission");check(92,5,0,0)
    setup(92,5,true,true,true);setup(93,4,true,true,true);send(92,"mission");send(93,"mission");check(92,15,1,1);check(93,4,0,0)
    for _,stage in ipairs({6,14,16}) do setup(92,stage,true,true,true);send(92,"mission");check(92,15,1,1) end
    ''')
    print('Daniel: native callback focused/intro/1–4/cancel/seeded/repeat/capacity retry/absence/independence and donor >=5 except15 PASS')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

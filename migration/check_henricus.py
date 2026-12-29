"""Portable Henricus early quest, cancellation and exact inventory-only vial grant."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    template=(root/'migration/lua/henricus.lua').read_text()
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
        assert (generated/'data/npc/scripts/angelion/Henricus.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    TRUE=true;CALLBACK_MESSAGE_DEFAULT=7;CALLBACK_GREET=5;CALLBACK_ONRELEASEFOCUS=19
    callbacks={};actors={};messages={}
    Angelion18={environment=function()return _G end,client=function(id)assert(id==7494);return 133 end}
    KeywordHandler={new=function()return {}end};NpcSystem={parseParameters=function()end};FocusModule={new=function()return {}end}
    NpcHandler={new=function()return {isFocused=function(self,cid)return actors[cid] and actors[cid].focused end,say=function(self,msg,cid)messages[#messages+1]={cid,msg} end,setCallback=function(self,id,fn)callbacks[id]=fn end,addModule=function()end,onCreatureDisappear=function()end,onCreatureAppear=function()end,onCreatureSay=function()end,onThink=function()end}end}
    msgcontains=function(msg,needle)return msg==needle end
    local proto={}
    function proto:addItemExact(id,count)
      assert(id==133 and count==1 and self.flags[1889]==19 and self.flags[1996]==nil)
      self.attempts=self.attempts+1
      if not self.fit then return false,1 end
      self.vials=self.vials+1;return true,0
    end
    Player=function(cid)return actors[cid].exists and actors[cid] or nil end
    getPlayerStorageValue=function(cid,k)return actors[cid].flags[k] or -1 end
    setPlayerStorageValue=function(cid,k,v)
      local a=actors[cid];if k==1996 then assert(a.vials==1 and v==1) end
      a.flags[k]=v
    end
    function setup(cid,stage,fit,focused,exists,permit,nexus)
      actors[cid]=setmetatable({flags={},fit=fit,focused=focused,exists=exists,attempts=0,vials=0},{__index=proto})
      if stage>=0 then actors[cid].flags[1889]=stage end
      if permit then actors[cid].flags[1996]=permit end
      if nexus then actors[cid].flags[1883]=nexus end
      callbacks[CALLBACK_GREET](cid)
    end
    function send(cid,msg)return callbacks[CALLBACK_MESSAGE_DEFAULT](cid,4,msg)end
    function check(cid,stage,permit,nexus,reward,items,attempts)
      local a=actors[cid]
      assert(getPlayerStorageValue(cid,1889)==stage and getPlayerStorageValue(cid,1996)==permit and getPlayerStorageValue(cid,1883)==nexus and getPlayerStorageValue(cid,14916)==reward and a.vials==items and a.attempts==attempts)
    end
    ''')
    lua.execute(template)
    lua.execute(r'''
    setup(92,-1,true,true,true);send(92,"mission");check(92,-1,-1,-1,-1,0,0)
    send(92,"join");send(92,"yes");check(92,1,-1,-1,-1,0,0)
    send(92,"yes");check(92,1,-1,-1,-1,0,0);send(92,"mission");check(92,2,-1,-1,-1,0,0)
    setup(92,-1,true,true,true);send(92,"join");send(92,"no");send(92,"yes");check(92,-1,-1,-1,-1,0,0)
    for _,cb in ipairs({CALLBACK_GREET,CALLBACK_ONRELEASEFOCUS}) do setup(92,-1,true,true,true);send(92,"join");callbacks[cb](92);send(92,"yes");check(92,-1,-1,-1,-1,0,0)end
    setup(92,-1,true,true,true);send(92,"join");onCreatureDisappear(92);send(92,"yes");check(92,-1,-1,-1,-1,0,0)
    setup(92,-1,true,true,true);setup(93,-1,true,true,true);send(92,"join");send(93,"yes");check(93,-1,-1,-1,-1,0,0);send(92,"yes");check(92,1,-1,-1,-1,0,0)
    setup(92,18,true,true,true);send(92,"mission");send(92,"yes");check(92,19,-1,-1,-1,0,0)
    send(92,"mission");check(92,19,1,-1,-1,1,1);send(92,"mission");check(92,19,1,-1,-1,1,1)
    setup(92,19,false,true,true);send(92,"mission");check(92,19,-1,-1,-1,0,1)
    assert(messages[#messages][2]=="You do not have enough room or capacity.")
    actors[92].fit=true;send(92,"mission");check(92,19,1,-1,-1,1,2)
    setup(92,19,true,false,true);assert(not send(92,"mission"));check(92,19,-1,-1,-1,0,0)
    setup(92,19,true,true,false);send(92,"mission");check(92,19,-1,-1,-1,0,0)
    setup(92,19,true,true,true,1,1);send(92,"mission");send(92,"yes");check(92,19,1,1,1,0,0)
    setup(92,19,true,true,true,1,1);send(92,"mission");send(92,"no");send(92,"yes");check(92,19,1,1,-1,0,0)
    ''')
    print('Henricus: intro, cancellation/focus/disappear/isolation, stage18→19, exact no-drop grant/retry/repeat, existing completion branch PASS')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

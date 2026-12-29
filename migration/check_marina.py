"""Portable exact Marina exchange and dialogue state regressions, no server/database."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    template=(root/'migration/lua/marina.lua').read_text()
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
        assert (generated/'data/npc/scripts/angelion/Marina.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    TRUE=true;MESSAGE_GREET=1;CALLBACK_GREET=5;CALLBACK_MESSAGE_DEFAULT=7;CALLBACK_ONRELEASEFOCUS=19
    callbacks={};actors={};messages={}
    Angelion18={environment=function() return _G end,client=function(id) assert(id==5902 or id==5879 or id==5886);return id end}
    KeywordHandler={new=function() return {} end}
    NpcHandler={new=function() return {
      isFocused=function(self,cid) return actors[cid] and actors[cid].focused end,
      say=function(self,msg,cid) messages[#messages+1]={cid,msg} end,
      setMessage=function()end,setCallback=function(self,id,fn) callbacks[id]=fn end,addModule=function()end
    } end}
    NpcSystem={parseParameters=function()end};FocusModule={new=function() return {} end}
    msgcontains=function(s,q) return s==q end
    local proto={}
    function proto:exchangeItemsExact(old,n,new,g)
      assert(old==5879 and n==10 and new==5886 and g==1)
      self.exchanges=self.exchanges+1
      if not self.fit or self.silk<n then return false,1 end
      self.silk=self.silk-n;self.yarn=self.yarn+g;return true,0
    end
    function proto:removeItem(id,n)
      assert(id==5902 and n==50)
      self.removals=self.removals+1
      if not self.removeOk or self.honey<n then return false end
      self.honey=self.honey-n;return true
    end
    Player=function(cid) return actors[cid] end
    getPlayerStorageValue=function(cid,key) assert(key==8647);return actors[cid].stage end
    setPlayerStorageValue=function(cid,key,v) assert(key==8647);actors[cid].stage=v end
    getPlayerItemCount=function(cid,id) return id==5902 and actors[cid].honey or id==5879 and actors[cid].silk or actors[cid].yarn end
    function setup(cid,stage,honey,silk,fit,removeOk)
      actors[cid]=setmetatable({stage=stage,honey=honey,silk=silk,yarn=0,fit=fit,removeOk=removeOk,focused=true,exchanges=0,removals=0},{__index=proto})
      callbacks[CALLBACK_GREET](cid)
    end
    function send(cid,msg) return callbacks[CALLBACK_MESSAGE_DEFAULT](cid,4,msg) end
    function check(cid,stage,honey,silk,yarn,exchanges,removals)
      local a=actors[cid];assert(a.stage==stage and a.honey==honey and a.silk==silk and a.yarn==yarn and a.exchanges==exchanges and a.removals==removals)
    end
    ''')
    lua.execute(template)
    lua.execute(r'''
    setup(92,-1,50,20,true,true);send(92,"silk yarn");send(92,"yes")
    check(92,-1,50,20,0,0,0);send(92,"yes");check(92,2,50,20,0,0,0)
    local lines=messages[#messages][2];assert(type(lines)=="table" and #lines==3 and lines[3]:find("50 honeycombs",1,true))
    send(92,"50 honeycombs");send(92,"yes");check(92,3,0,20,0,0,1)
    send(92,"silk yarn");send(92,"yes");check(92,3,0,10,1,1,1)
    send(92,"yes");check(92,3,0,10,1,1,1)
    send(92,"silk yarn");send(92,"yes");check(92,3,0,0,2,2,1)
    setup(92,2,49,0,true,true);send(92,"50 honeycombs");send(92,"yes");check(92,2,49,0,0,0,0)
    setup(92,3,0,9,true,true);send(92,"silk yarn");send(92,"yes");check(92,3,0,9,0,0,0)
    setup(92,3,0,10,true,true);send(92,"silk yarn");send(92,"no");send(92,"yes");check(92,3,0,10,0,0,0)
    send(92,"silk yarn");send(92,"yes");check(92,3,0,0,1,1,0)
    setup(92,3,0,11,false,true);send(92,"silk yarn");send(92,"yes");check(92,3,0,11,0,1,0)
    assert(messages[#messages][2]=="You do not have enough room or capacity.")
    actors[92].fit=true;send(92,"yes");check(92,3,0,11,0,1,0)
    send(92,"silk yarn");send(92,"yes");check(92,3,0,1,1,2,0)
    setup(92,2,50,0,true,false);send(92,"50 honeycombs");send(92,"yes");check(92,2,50,0,0,0,1)
    setup(92,3,0,10,true,true);setup(93,3,0,10,true,true);send(92,"silk yarn");send(93,"yes");check(93,3,0,10,0,0,0)
    callbacks[CALLBACK_ONRELEASEFOCUS](92);send(92,"yes");check(92,3,0,10,0,0,0)
    send(92,"silk yarn");actors[92].focused=false;assert(not send(92,"yes"));check(92,3,0,10,0,0,0)
    setup(92,-1,50,0,true,true);send(92,"silk yarn");send(92,"no");send(92,"yes");check(92,-1,50,0,0,0,0)
    setup(92,2,50,0,true,true);send(92,"50 honeycombs");send(92,"no");send(92,"yes");check(92,2,50,0,0,0,0)
    ''')
    print('Marina: 12 native callback mock paths PASS (chain/repeat, thresholds, cancel, capacity retry, failure, player/focus isolation)')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

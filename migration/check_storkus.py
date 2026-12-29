"""Portable Storkus progression, exact final inventory exchange, no engine/DB."""
from pathlib import Path
import argparse
from lupa import LuaRuntime

def test(root, generated=None):
    template=(root/'migration/lua/storkus.lua').read_text()
    if generated:
        expected='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'+template.rstrip()+'\n'
        assert (generated/'data/npc/scripts/angelion/Storkus.lua').read_text()==expected
    lua=LuaRuntime()
    lua.execute(r'''
    TRUE,FALSE=true,false;CALLBACK_MESSAGE_DEFAULT=7
    callbacks={};actors={};messages={}
    Angelion18={environment=function()return _G end,client=function(id)assert(id==9020 or id==9019);return id==9020 and 8192 or 8191 end}
    KeywordHandler={new=function()return {}end}
    NpcHandler={new=function()return {isFocused=function(self,cid)return actors[cid] and actors[cid].focused end,setCallback=function(self,id,fn)callbacks[id]=fn end,say=function(self,msg,cid)messages[#messages+1]={cid,msg}end,addModule=function()end}end}
    NpcSystem={parseParameters=function()end};FocusModule={new=function()return {}end}
    msgcontains=function(msg,needle)return msg==needle end
    local proto={}
    function proto:exchangeItemsExact(old,cost,new,num)
      assert(old==8192 and cost==50 and new==8191 and num==1 and self.rank==5 and self.access==-1)
      self.exchanges=self.exchanges+1
      if not self.fit or self.tokens<cost then return false,1 end
      self.tokens=self.tokens-cost;self.doll=self.doll+num;return true,0
    end
    Player=function(cid)return actors[cid].exists and actors[cid] or nil end
    getPlayerStorageValue=function(cid,key)assert(key==9020);return actors[cid].rank end
    setPlayerStorageValue=function(cid,key,v)
      local a=actors[cid]
      if key==9020 then
        if v==6 then assert(a.doll==1) end
        a.rank=v
      else assert(key==25235 and v==1 and a.doll==1 and a.rank==6);a.access=v end
    end
    getPlayerItemCount=function(cid,id)assert(id==9020);return actors[cid].tokens end
    doPlayerRemoveItem=function(cid,id,n)
      assert(id==9020 and n~=50)
      local a=actors[cid];if a.tokens<n then return false end
      a.tokens=a.tokens-n;a.removals=a.removals+1;return true
    end
    doPlayerAddExp=function(cid,n)local a=actors[cid];if n==100000 then assert(a.doll==1 and a.rank==6) end;a.xp=a.xp+n end
    function setup(cid,rank,tokens,fit,focus,exists)
      actors[cid]=setmetatable({rank=rank,tokens=tokens,fit=fit,focused=focus,exists=exists,doll=0,access=-1,xp=0,exchanges=0,removals=0},{__index=proto})
    end
    function send(cid,msg)return callbacks[CALLBACK_MESSAGE_DEFAULT](cid,4,msg)end
    function offer(cid)send(cid,"vampire lord token");send(cid,"yes")end
    function check(cid,rank,tokens,doll,access,xp,ex,rm)
      local a=actors[cid];assert(a.rank==rank and a.tokens==tokens and a.doll==doll and a.access==access and a.xp==xp and a.exchanges==ex and a.removals==rm)
    end
    ''')
    lua.execute(template)
    lua.execute(r'''
    setup(92,-1,100,true,true,true)
    local remaining,total=100,0
    local costs,xps={1,4,5,10,30,50},{1000,5000,10000,20000,50000,100000}
    for rank=1,6 do
      offer(92);remaining=remaining-costs[rank];total=total+xps[rank]
      check(92,rank,remaining,rank==6 and 1 or 0,rank==6 and 1 or -1,total,rank==6 and 1 or 0,math.min(rank,5))
    end
    offer(92);check(92,6,0,1,1,186000,1,5)
    for r=1,6 do local rank=r==1 and -1 or r-1;setup(92,rank,costs[r]-1,true,true,true);offer(92);check(92,rank,costs[r]-1,0,-1,0,0,0) end
    setup(92,5,51,false,true,true);offer(92);check(92,5,51,0,-1,0,1,0)
    assert(messages[#messages][2]=="You do not have enough room or capacity.")
    actors[92].fit=true;send(92,"yes");check(92,5,51,0,-1,0,1,0)
    offer(92);check(92,6,1,1,1,100000,2,0)
    setup(92,5,50,true,true,true);send(92,"vampire lord token");send(92,"no");send(92,"yes");check(92,5,50,0,-1,0,0,0)
    setup(92,0,1,true,true,true);offer(92);check(92,0,1,0,-1,0,0,0)
    setup(92,5,50,true,false,true);assert(not send(92,"vampire lord token"));check(92,5,50,0,-1,0,0,0)
    setup(92,5,50,true,true,true);setup(93,5,50,true,true,true);send(92,"vampire lord token");send(93,"yes");check(93,5,50,0,-1,0,0,0)
    send(92,"yes");check(92,6,0,1,1,100000,1,0)
    ''')
    print('Storkus: six ranks/exact costs+XP, all insufficient thresholds, final capacity/retry/replay, cancel/rank0/focus/player isolation PASS')

if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('generated',nargs='?',type=Path);ns=ap.parse_args()
    test(Path(__file__).resolve().parents[1],ns.generated)

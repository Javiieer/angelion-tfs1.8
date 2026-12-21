#!/usr/bin/env python3
"""Run generated RevScript entry points with checked doubles of target TFS APIs."""
import argparse, json, subprocess, tempfile
from pathlib import Path

STUB = r"""
local use, step = {}, {}
MESSAGE_INFO_DESCR, TALKTYPE_MONSTER_SAY = 25, 19
function Action()
    return {
        uid=function(self, uid) assert(not self.key); self.key=uid end,
        register=function(self)
            assert(self.key and not use[self.key] and self.onUse)
            use[self.key]=self.onUse
            return true
        end
    }
end
function MoveEvent()
    return {
        type=function(self, typ) assert(typ=="stepin"); self.typ=typ; return true end,
        aid=function(self, aid) assert(not self.key); self.key=aid end,
        register=function(self)
            assert(self.typ=="stepin" and self.key and not step[self.key] and self.onStepIn)
            step[self.key]=self.onStepIn
            return true
        end
    }
end
local function pos(x,y,z) return {x=x,y=y,z=z} end
local function object(uid, aid, cid, here)
    return {
      getUniqueId=function() return uid end,
      getActionId=function() return aid end,
      getId=function() return cid end,
      getPosition=function() return here end,
    }
end
local function player()
    local p={items={},s={},talk=0,text=0,grantAttempts=0,cancel=0,setCalls=0}
    function p:getPlayer() return self end
    function p:getStorageValue(k) return self.s[k] or -1 end
    function p:setStorageValue(k,v) self.s[k]=v; self.setCalls=self.setCalls+1; return true end
    function p:addItemExact(cid,count)
        assert(type(cid)=="number" and type(count)=="number" and count>0)
        self.grantAttempts=self.grantAttempts+1
        if self.room==false then return false, 3 end
        self.items[cid]=(self.items[cid] or 0)+count
        return true, 0
    end
    function p:sendTextMessage(code,text) assert(code==25 and #text>1); self.text=self.text+1 end
    function p:sendCancelMessage(text) assert(#text>1); self.cancel=self.cancel+1 end
    function p:say(text,code) assert(code==19 and #text>1); self.talk=self.talk+1 end
    return p
end
local function size(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
"""
CHECK=r"""
assert(size(use)==#rewards, "unexpected action registration")
assert(size(step)==#movements, "unexpected movement registration")
assert(not use[61904] and not use[61905] and not use[61906] and not use[64111] and not use[64115])
assert(not use[7511] and not use[7777] and not use[1801])
assert(not step[30024] and not step[30025])
for _, r in ipairs(rewards) do
    local uid,x,y,z,cid,storage,reward,count=table.unpack(r)
    local run=assert(use[uid], "missing UID " .. uid)
    local p=player()
    local item=object(uid,0,cid,pos(x,y,z))
    assert(run(p,nil)==false)
    assert(run(p,object(uid+1,0,cid,pos(x,y,z)))==false)
    assert(run(p,object(uid,0,cid+1,pos(x,y,z)))==false)
    assert(run(p,object(uid,0,cid,pos(x+1,y,z)))==false)
    assert(p.grantAttempts==0 and p.setCalls==0)
    p.room=false
    assert(run(p,item) and p.cancel==1 and p.items[reward]==nil and p:getStorageValue(storage)==-1)
    p.room=true
    assert(run(p,item) and p.items[reward]==count and p:getStorageValue(storage)==1 and p.text==1 and p.setCalls==1)
    assert(run(p,item) and p.grantAttempts==2 and p.text==2 and p.items[reward]==count and p.setCalls==1)
    local other=player()
    assert(run(other,item) and other.items[reward]==count and p.items[reward]==count)
end
for _,m in ipairs(movements) do
    local aid,cid,storage,anchors=table.unpack(m)
    local run=assert(step[aid], "missing AID " .. aid)
    local p=player()
    for _,xyz in ipairs(anchors) do
        local p=player()
        local x,y,z=table.unpack(xyz)
        local at=pos(x,y,z)
        assert(run({getPlayer=function() return nil end},nil,at,at))
        assert(run(p,nil,at,at))
        assert(run(p,object(0,aid+1,cid,at),at,at))
        assert(run(p,object(0,aid,cid+1,at),at,at))
        local wrong=pos(x,y,z+1)
        assert(run(p,object(0,aid,cid,at),wrong,at))
        assert(p.setCalls==0 and p.talk==0)
        local item=object(0,aid,cid,at)
        assert(run(p,item,at,wrong) and p.talk==1 and p:getStorageValue(storage)==1)
        assert(run(p,item,at,wrong) and p.talk==1 and p.setCalls==1)
    end
end
print(string.format("PASS: %d Action.onUse and %d MoveEvent.onStepIn selectors; all attached coordinates and guard/retry paths", #rewards, #movements))
"""
def lua_values(value):
    if isinstance(value,(tuple,list)):return '{'+','.join(map(lua_values,value))+'}'
    return str(int(value))

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--lua',required=True,type=Path);ap.add_argument('--overlay',required=True,type=Path)
    a=ap.parse_args()
    report=json.loads((a.overlay/'actions-stage2-evidence.json').read_text(encoding='utf-8'))
    reward=[[r['uid'],*r['anchor'],r['storage'],r['client_prize'],r['count']] for r in report['rewards']]
    movement=[[m['aid'],m['client_item'],m['storage'],m['points']] for m in report['step_flags']]
    text=(STUB+'\n'+'\n'.join(p.read_text(encoding='utf-8') for p in sorted((a.overlay/'data/scripts').rglob('*.lua')))
          +'\nlocal rewards='+lua_values(reward)+'\nlocal movements='+lua_values(movement)+'\n'+CHECK)
    with tempfile.TemporaryDirectory() as d:
        f=Path(d)/'harness.lua';f.write_text(text,encoding='utf-8')
        subprocess.run([str(a.lua.resolve()),str(f)],check=True)
if __name__=='__main__':main()

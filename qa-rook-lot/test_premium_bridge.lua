local root=arg[1] or "qa-rook-lot"
local native,bridge={},{}
local mode="native"
function MoveEvent()
    local a={ids={}}
    function a:type(what) self.event=what end
    function a:id(id) self.ids[#self.ids+1]=id end
    function a:uid(...) self.ids={...} end
    function a:register()
        local dst=mode=="native" and native or bridge
        dst[self.event or "stepin"]=self
    end
    return a
end
MESSAGE_EVENT_ADVANCE=1; CONST_ME_MAGIC_BLUE=2; CONST_ME_NONE=3
local effects=0
function Position(x,y,z)
    return {x=x,y=y,z=z,sendMagicEffect=function(_,effect) assert(effect==CONST_ME_MAGIC_BLUE); effects=effects+1 end}
end
function addEvent() end -- market check isn't part of the bridge
dofile(assert(arg[2], "pass the native tiles.lua file"))
mode="bridge"
dofile(root.."/data/scripts/movements/angelion_rook_premium_bridge.lua")
assert(native.stepout and bridge.stepin and not bridge.stepout)
local function fixture(uid,y)
    local tile=Position(32057,y,7)
    local obj={uid=uid,itemid=452,getId=function(self) return self.itemid end,
        transform=function(self,id) self.itemid=id; return true end}
    local p={premium=true,instance=0,attempts={},says=0,blocked={},getId=function() return 1 end,
        getPlayer=function(self) return self end, isPlayer=function() return true end, isInGhostMode=function() return false end,
        getInstanceId=function(self) return self.instance end,isPremium=function(self) return self.premium end,
        sendTextMessage=function(self,kind) assert(kind==MESSAGE_EVENT_ADVANCE); self.says=self.says+1 end,
        sendCancelMessage=function(self) self.says=self.says+1 end,
        teleportTo=function(self,d,push,fx)
            assert(d.x==32060 and d.z==7 and not push and fx==CONST_ME_NONE)
            self.attempts[#self.attempts+1]=d.y
            return not self.blocked[d.y]
        end}
    return tile,obj,p
end
for i,uid in ipairs(bridge.stepin.ids) do
    local y=32191+i
    local tile,obj,p=fixture(uid,y)
    local on=bridge.stepin.onStepIn
    assert(on(p,obj,tile) and obj.itemid==453 and #p.attempts==0 and p.says==0)
    assert(on(p,obj,tile) and obj.itemid==453)
    assert(native.stepout.onStepOut(p,obj,tile,tile) and obj.itemid==452)
    p.premium=false
    assert(on(p,obj,tile) and obj.itemid==452 and p.attempts[1]==y and p.says==1)
    p.blocked[y]=true; p.attempts={}
    assert(on(p,obj,tile) and #p.attempts==2 and p.attempts[1]==y and p.attempts[2]~=y and p.says==2)
    p.blocked[p.attempts[2]]=true; p.attempts={}
    assert(on(p,obj,tile)==false and #p.attempts==2 and p.says==3)
    p.attempts={}; p.instance=1
    assert(on(p,obj,tile) and #p.attempts==0)
    p.instance=0
    assert(on({getPlayer=function() return nil end},obj,tile) and #p.attempts==0)
    assert(on(p,obj,Position(32058,y,7)) and #p.attempts==0)
end
assert(effects==4)
print("OK: 18 casos en dos baldosas; StepOut nativo ejecutado")

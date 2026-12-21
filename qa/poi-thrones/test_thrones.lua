local calls, p
local mt = { __eq = function(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end }
local methods = {}
function Position(x,y,z) return setmetatable({x=x,y=y,z=z,sendMagicEffect=methods.sendMagicEffect},mt) end
local function key(pos) return ("%d,%d,%d"):format(pos.x,pos.y,pos.z) end
function methods.sendMagicEffect(self,n) table.insert(calls,"fx:"..key(self)..":"..n) end

local ids = {10001,10002,10003,10004,10005,10007,10008}
local gates = {14334,14333,14332,14339,14330,14329,14328}
local locations = {
    {32840,32324,15},{32909,32207,15},{32757,32243,15},{32875,32264,15},
    {32785,32275,15},{32839,32305,15},{32717,32381,13},
}
local names = {"verminor","infernatil","tafariel","apocalypse","pumin","ashfalor","bazir"}
local registered = {}
local event = {
    type=function(_,v) assert(v=="stepin") end,
    uid=function(_,v) assert(not registered[v]); registered[v]=true end,
    register=function(self) self.active=true end,
}
function MoveEvent() return event end
CONST_ME_NONE, MESSAGE_EVENT_ADVANCE = 0, 22
dofile(arg[1])
assert(event.active)
local n=0
for _ in pairs(registered) do n=n+1 end
assert(n==14)
for i,uid in ipairs(ids) do assert(registered[uid] and registered[gates[i]]) end

local old=assert(io.open(arg[2],"rb")):read("*a")
old=old:gsub(string.char(180),"'"):gsub("Veminor","Verminor")
-- Keep the donor's apostrophes valid while comparing intent, not its encoding.
old=old:gsub("(%a)'s([%s])","%1’s%2")
local originalEnv = {
    getPlayerStorageValue=function(_,id) return oldValues[id] or -1 end,
    setPlayerStorageValue=function(_,id,v) oldValues[id]=v; table.insert(calls,"write:"..id..":"..v) end,
    getCreaturePosition=function() return p end,
    doSendMagicEffect=function(pos,fx) table.insert(calls,"fx:"..key(pos)..":"..fx) end,
    doTeleportThing=function(_,pos) p=Position(pos.x,pos.y,pos.z); table.insert(calls,"move:"..key(pos)) end,
    doPlayerSendTextMessage=function(_,kind,msg) assert(kind==22); table.insert(calls,"msg:"..msg:gsub("’","'")) end,
    MESSAGE_EVENT_ADVANCE=22,
}
assert(load(old,"@legacy","t",originalEnv))()
local kvValues, label, refuse
local kv = {
    scoped=function(self,scope) label=label.."/"..scope; return self end,
    get=function(_,name) assert(label=="/angelion-poi/thrones"); return kvValues[name] end,
    set=function(_,name,value)
        assert(label=="/angelion-poi/thrones" and value==true)
        if refuse then return false end
        kvValues[name]=value
        for i,v in ipairs(names) do
            if v==name then table.insert(calls,"write:"..ids[i]..":1"); return true end
        end
        error("unexpected state key")
    end,
}
local player = {
    kv=function() label=""; return kv end,
    getPosition=function() return p end,
    getStorageValue=function() error("must not read Forge/Paradox numeric storage") end,
    setStorageValue=function() error("must not change Forge/Paradox numeric storage") end,
    sendTextMessage=function(_,kind,msg) assert(kind==22); table.insert(calls,"msg:"..msg) end,
    teleportTo=function(_,pos,push,fx)
        assert(not push and fx==0); p=pos; table.insert(calls,"move:"..key(pos)); return true
    end,
}
local creature={getPlayer=function() return player end}
local cases=0
local function compare(i, uid, pos, marked)
    local id=ids[i]
    oldValues={}; if marked then oldValues[id]=1 end
    calls={}; p=pos
    assert(originalEnv.onStepIn(1,{uid=uid},pos)==nil) -- Legacy return is outside the function.
    local expected=table.concat(calls,";")
    kvValues={}; if marked then kvValues[names[i]]=true end
    calls={}; p=pos
    assert(event.onStepIn(creature,{uid=uid},pos,pos))
    assert(table.concat(calls,";")==expected, ("%d %s\n%s\n%s"):format(uid,tostring(marked),expected,table.concat(calls,";")))
    cases=cases+1
end
for i,id in ipairs(ids) do
    local pos=Position(table.unpack(locations[i]))
    local gate=Position(32824,32231-i,12)
    compare(i,id,pos,false)
    compare(i,id,pos,true)
    compare(i,gates[i],gate,false)
    compare(i,gates[i],gate,true)
end
calls={}; p=Position(32785,32275,15); kvValues={}
assert(event.onStepIn({getPlayer=function() end},{uid=10005},p,p) and #calls==0)
assert(event.onStepIn(creature,{uid=10001},p,p) and #calls==0)
assert(event.onStepIn(creature,{uid=999},p,p) and #calls==0)
refuse=true
assert(event.onStepIn(creature,{uid=10005},p,p)==false and #calls==0)
print(("%d donor-parity cases and 4 safety cases passed"):format(cases))

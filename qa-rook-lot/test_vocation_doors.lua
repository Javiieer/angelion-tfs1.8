local doors={}
function Action()
    local a={}
    function a:aid(...) self.ids={...} end
    function a:register() for _,id in ipairs(self.ids) do assert(not doors[id]); doors[id]=self end end
    return a
end
RETURNVALUE_NOERROR=0
local effects=0
function Position(x,y,z) return {x=x,y=y,z=z,sendMagicEffect=function() effects=effects+1 end} end
local occupied,blocked,missing,fail=false,false,false,false
function Tile()
    if missing then return nil end
    return {getGround=function() return true end,getCreatureCount=function() return occupied and 1 or 0 end,
        queryAdd=function() return blocked and 1 or RETURNVALUE_NOERROR end}
end
local vocation,origin,instance,destination
local actor={
    getPosition=function() return origin end,getInstanceId=function() return instance end,
    getVocation=function() return {getId=function() return vocation end} end,
    sendCancelMessage=function() end,
    teleportTo=function(_,p) if fail then return false end destination=p; return true end
}
dofile((arg[1] or "qa-rook-lot").."/data/scripts/actions/angelion_vocation_doors.lua")
for _,g in ipairs({{4531,32085,32003,1676,1},{4532,32111,32003,6203,2},
    {4533,32112,31988,1644,3},{4534,32085,31988,1644,4}}) do
    local aid,x,y,id,v=table.unpack(g)
    local f=assert(doors[aid]).onUse
    local gate=Position(x,y,8)
    local item={actionid=aid,getPosition=function() return gate end,getId=function() return id end}
    instance=0
    for _,side in ipairs({-1,1}) do
        origin=Position(x,y+side,8)
        for n=0,8 do
            vocation=n; destination=nil
            assert(f(actor,item)==true)
            if n==v or n==v+4 then
                assert(destination and destination.x==x and destination.y==y-side and destination.z==8)
            else assert(not destination) end
        end
    end
    vocation=v; destination=nil
    for _,p in ipairs({Position(x+1,y,8),Position(x+1,y+1,8),Position(x,y+2,8),Position(x,y+1,9)}) do
        origin=p; assert(f(actor,item)==true and not destination)
    end
    origin=Position(x,y+1,8)
    occupied=true; assert(f(actor,item)==true and not destination); occupied=false
    blocked=true; assert(f(actor,item)==true and not destination); blocked=false
    fail=true; assert(f(actor,item)==true and not destination); fail=false
    missing=true; assert(f(actor,item)==true and not destination); missing=false
    instance=1; assert(f(actor,item)==false and not destination); instance=0
    gate.x=x+1; assert(f(actor,item)==false and not destination)
end
assert(effects==16)
print("OK: 72 casos vocación/lado y 40 guardas en cuatro puertas")

local root = arg[1] or "qa-rook-lot"
local actions = {}
function Action()
    local a = {ids = {}}
    function a:uid(x) self.ids[#self.ids + 1] = x end
    a.aid = a.uid
    function a:register()
        for _, x in ipairs(self.ids) do assert(not actions[x]); actions[x] = self end
    end
    return a
end
function Position(x,y,z) return {x=x,y=y,z=z} end
local function obj(id,uid,aid,pos)
    return {
        id=id, uid=uid, actionid=aid, pos=pos,
        getId=function(self) return self.id end,
        getPosition=function(self) return self.pos end,
        transform=function(self,new) self.id=new; return true end,
        remove=function(self) if self.cannotRemove then return false end self.id=nil; return true end,
    }
end
local occupied, blocker, cannotCreate, wall = false,false,false,nil
local tile = {
    getGround=function() return true end,
    getCreatureCount=function() return occupied and 1 or 0 end,
    hasProperty=function() return blocker end,
    getItemById=function(_,id) if wall and wall.id==id then return wall end end,
}
local lastDest
function Tile(p) lastDest=p; return tile end
Game = { createItem=function(id,n,p)
    assert(n==1); assert(p==lastDest)
    if cannotCreate then return nil end
    wall=obj(id,nil,nil,p); return wall
end }
local memo, full, award = {},true,0
local legacyClaim = -1
local player={instance=0, denied=0,messages=0}
function player:getInstanceId() return self.instance end
function player:getStorageValue(key) assert(key==22001); return legacyClaim end
function player:sendCancelMessage(_) self.denied=self.denied+1 end
function player:sendTextMessage(_,msg) self.messages=self.messages+1; self.lastMessage=msg end
function player:kv()
    return {scoped=function(_,k)
        assert(k=="angelion-rook")
        return {
            get=function(_,n) return memo[n] end,
            set=function(_,n,v) memo[n]=v end,
        }
    end}
end
function player:addItem(id,count,mayDrop)
    assert(id==2984 and count==1 and mayDrop==false)
    if full then return nil end
    award=award+1; return true
end
dofile(root.."/data/scripts/actions/angelion_rook_levers.lua")
dofile(root.."/data/scripts/actions/angelion_rook_honey_flower.lua")
local cases = {
    {4501,{32088,32148,9},{32088,32149,10},1282},
    {4502,{32090,32148,9},{32090,32149,10},1282},
    {4503,{32092,32148,9},{32092,32149,10},1282},
    {4504,{32094,32148,9},{32094,32149,10},1282},
    {4505,{32093,32174,8},{32095,32173,8},1271},
    {4507,{32148,32105,11},{32145,32101,11},1791},
    {60048,{32182,32145,11},{32177,32148,11},5107,5108},
}
for _,c in ipairs(cases) do
    local uid,src,dst,closed,open=table.unpack(c)
    local f=assert(actions[uid]).onUse
    local rest=open and 2773 or 2772
    local activated=open and 2772 or 2773
    local lever=obj(rest,uid,nil,Position(table.unpack(src)))
    wall=obj(closed)
    local initial=player.denied
    if not open then
        wall.cannotRemove=true
        assert(f(player,lever) and lever.id==rest and wall.id==closed)
        assert(player.denied==initial+1)
        wall.cannotRemove=false
    end
    assert(f(player,lever) and lever.id==activated and wall.id==open)
    assert(lastDest.x==dst[1] and lastDest.y==dst[2] and lastDest.z==dst[3])
    occupied=true
    assert(f(player,lever) and lever.id==activated and wall.id==open)
    occupied=false
    if not open then
        blocker=true
        assert(f(player,lever) and lever.id==activated and wall.id==nil)
        blocker=false
        cannotCreate=true
        assert(f(player,lever) and lever.id==activated and wall.id==nil)
        cannotCreate=false
    end
    assert(f(player,lever) and lever.id==rest and wall.id==closed)
    player.instance=1
    assert(f(player,lever)==false and wall.id==closed)
    player.instance=0
    lever.pos.x=lever.pos.x+1
    assert(f(player,lever)==false and wall.id==closed)
end
local flower=obj(9226,nil,1800,Position(32005,32139,3))
local f=assert(actions[1800]).onUse
full=false
for _,claim in ipairs({0,1}) do
    legacyClaim=claim
    assert(f(player,flower) and award==0 and next(memo)==nil and legacyClaim==claim)
    assert(player.lastMessage=="There are no more honey flowers.")
end
legacyClaim=-1
full=true
assert(f(player,flower) and award==0 and next(memo)==nil)
full=false
assert(f(player,flower) and award==1 and memo["honey-flower"]==true and legacyClaim==-1)
assert(f(player,flower) and award==1)
flower.pos.z=4
assert(f(player,flower)==false and award==1)
print("OK: 7 ciclos de palanca, fallos y guardas por palanca; flor legacy 0/1, capacidad, recogida, repetición y anclaje")

-- Simulated scheduler with a mixed ground layout. Real-engine smoke is separate.
local portal, rock, seal, walk = 1387, 1304, 9341, 5815
local clock, nextId, timers, cells = 0, 0, {}, {}
local failPlace, failSchedule, occupancy, occupants, spawned
function Position(x,y,z) return {x=x,y=y,z=z} end
local function key(p) return ("%d,%d,%d"):format(p.x,p.y,p.z) end
local function groundId(p) return 700+(p.x+p.y)%3 end
function Tile(p)
    local k=key(p)
    if not cells[k] then
        local c={items={},ground={id=groundId(p)}}
        function c.ground:getId() return self.id end
        function c.ground:transform(id) self.id=id return true end
        function c:getGround() return self.ground end
        function c:getCreatureCount() return occupancy[k] and 1 or 0 end
        function c:getItemById(id)
            if self.ground.id==id then return self.ground end
            return self.items[id]
        end
        cells[k]=c
    end
    return cells[k]
end
function addEvent(fn,ms,...)
    if failSchedule then return 0 end
    nextId=nextId+1
    timers[nextId]={fn=fn,at=clock+ms,args=table.pack(...)}
    return nextId
end
function stopEvent(id) timers[id]=nil end
local function advance(ms)
    local target=clock+ms
    while true do
        local nextK, nextEvent
        for k,t in pairs(timers) do
            if t.at<=target and (not nextEvent or t.at<nextEvent.at) then nextK,nextEvent=k,t end
        end
        if not nextEvent then break end
        timers[nextK]=nil
        clock=nextEvent.at
        nextEvent.fn(table.unpack(nextEvent.args,1,nextEvent.args.n))
    end
    clock=target
end
Game={}
function Game.createItem(id,_,p)
    if failPlace==id then return nil end
    local c=Tile(p)
    if id==walk then c.ground:transform(id) return c.ground end
    local o={id=id,aid=0}
    function o:remove() c.items[id]=nil return true end
    function o:setActionId(aid) self.aid=aid end
    function o:getActionId() return self.aid end
    function o:getId() return self.id end
    c.items[id]=o
    return o
end
function Game.getSpectators() return occupants end
function Game.createMonster()
    spawned=spawned+1
    return {remove=function() spawned=spawned-1 end}
end
function onUsePick() return 'native pick' end
Angelion18={client=function(id) return id end}
local trigger, entrance=Position(32551,31379,15),Position(32551,31376,15)
local safeFrom=Position(32551,31377,15)
local user={level=100,storage=-1,getLevel=function(self) return self.level end,
    getStorageValue=function(self) return self.storage end,
    teleportTo=function(self,pos) self.lastPos=pos; return true end}
local function item(p,id) return Tile(p):getItemById(id) end
local function setup()
    clock,nextId,timers,cells,occupancy,occupants,spawned=0,0,{},{},{},{},0
    failPlace,failSchedule=nil,false
    user.level,user.storage=100,-1
    Game.createItem(rock,1,trigger); Game.createItem(seal,1,trigger)
    return dofile(assert(arg[1]))
end
local function clean()
    assert(not item(entrance,portal) and item(trigger,rock) and item(trigger,seal))
    for x=32550,32551 do for y=31373,31379 do
        local p=Position(x,y,15)
        assert(not item(p,walk) and Tile(p):getGround():getId()==groundId(p))
    end end
end
local function pick(M) return M.pick(user,nil,nil,nil,trigger) end

local M=setup()
assert(M.pick(user,nil,nil,nil,Position(1,1,1))=='native pick')
user.level=99; assert(not pick(M)); user.level=100
user.storage=1; assert(not pick(M)); user.storage=-1
assert(pick(M) and item(entrance,portal):getActionId()==60126 and not pick(M))
advance(119999); assert(item(entrance,portal))
advance(1); clean(); assert(pick(M)) -- abandoned entrance opens again

M=setup()
assert(pick(M))
occupancy[key(entrance)]=true
advance(122000)
assert(item(entrance,portal) and item(entrance,walk) and not pick(M))
occupancy[key(entrance)]=nil
advance(1000); clean(); assert(pick(M))

M=setup()
assert(pick(M))
occupants={{isPlayer=function() return true end}}
assert(M.enter(user,item(entrance,portal),nil,safeFrom) and user.lastPos==safeFrom)
assert(item(entrance,portal) and spawned==0)
occupants={}
local stale=timers[1]
assert(M.enter(user,item(entrance,portal),nil,safeFrom) and spawned==1 and user.lastPos.y==31404)
clean()
assert(pick(M))
stale.fn(table.unpack(stale.args,1,stale.args.n))
assert(item(entrance,portal) and not pick(M)) -- stale callback never closes a newer entrance

M=setup()
failPlace=portal; assert(not pick(M)); clean()
failPlace=walk; assert(not pick(M)); clean()
failPlace=nil; failSchedule=true; assert(not pick(M)); clean()
failSchedule=false; assert(pick(M))
failPlace=rock; advance(120000); assert(not item(entrance,portal) and not pick(M))
failPlace=nil; advance(1000); clean(); assert(pick(M))
print('OK Pythius: abandoned and occupied entrance, retry, boss-room guard, stale timer, and partial failure')

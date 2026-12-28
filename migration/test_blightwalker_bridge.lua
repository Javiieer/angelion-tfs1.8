-- Regression for two-player bridge access; native map traversal is tested separately.
function Position(x,y,z) return tostring(x)..','..tostring(y)..','..tostring(z) end
local platePosition = Position(32854,32326,11)
local bridgePosition = Position(32851,32309,11)
Angelion18 = {client = function(id) return ({[598]=727,[5770]=5770})[id] end}
ITEM_ATTRIBUTE_UNIQUEID, ITEM_ATTRIBUTE_ACTIONID = 1, 2
local ground = {id=727}
function ground:getId() return self.id end
function ground:hasAttribute(key) return self.attribute==key end
function ground:transform(id) self.id=id end
local players,occupancy,queue = 0,0,{}
local plate = {getCreatures = function()
    local result={}
    for i=1,players do result[i]={isPlayer=function() return true end} end
    return result
end}
local bridge = {
    getCreatureCount = function() return occupancy end,
    getGround = function() return ground end,
}
function Tile(pos) return ({[platePosition]=plate,[bridgePosition]=bridge})[pos] end
function addEvent(fn,delay)
    assert(delay==500)
    queue[#queue+1]=fn
end
local function tick() table.remove(queue,1)() end

local M = dofile(assert(arg[1],"path to blightwalker_bridge.lua"))
players=1
assert(M.stepin() and ground.id==5770)
players=2
assert(M.stepin() and M.stepout() and ground.id==5770 and #queue==0)
players,occupancy=0,1
assert(M.stepout() and M.stepout() and #queue==1 and ground.id==5770)
tick()
assert(#queue==1 and ground.id==5770)
players,occupancy=1,0
M.stepin()
tick()
assert(#queue==0 and ground.id==5770)
players=0
M.stepout()
assert(ground.id==727 and #queue==0)
ground.id=5770 -- foreign bridge: never claim or close it
M.stepin(); M.stepout()
assert(ground.id==5770 and #queue==0)
ground.id,ground.attribute=727,ITEM_ATTRIBUTE_ACTIONID
M.stepin(); M.stepout()
assert(ground.id==727 and #queue==0)
ground.attribute=ITEM_ATTRIBUTE_UNIQUEID
M.stepin(); M.stepout()
assert(ground.id==727 and #queue==0)
print('OK 43200: multi-player hold, occupied retry, re-entry, restoration and refusal of foreign tiles')

local posMT = { __eq = function(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end }
function Position(x,y,z) return setmetatable({x=x,y=y,z=z},posMT) end
local gate, south = Position(32732,32264,15), Position(32732,32265,15)
local east, throne = Position(32733,32264,15), Position(32786,32308,15)
CONST_ME_NONE, MESSAGE_STATUS_CONSOLE_ORANGE = 0, 20
local event = {
    type=function(self,t) assert(t=="stepin") end,
    uid=function(self,id) assert(id==9900) end,
    register=function(self) assert(not self.active) self.active=true end,
}
function MoveEvent() return event end
dofile(arg[1])
assert(event.active)
local function exercise(state, origin, tile, playerPosition, hasPlayer, failed, routes, notify, result)
    local attempts, messages = 0, 0
    local player = {
        getPosition=function() return playerPosition end,
        getStorageValue=function(self,key) assert(key==356) return state end,
        teleportTo=function(self,dest,push,effect)
            attempts=attempts+1
            assert(dest==routes[attempts] and push and effect==CONST_ME_NONE)
            return not failed[attempts]
        end,
        sendTextMessage=function(self, kind, msg)
            assert(kind==20 and msg=="You do not have access to Pumin's Throne Room.")
            messages=messages+1
        end
    }
    local creature={ getPlayer=function() return hasPlayer and player or nil end }
    assert(event.onStepIn(creature, {}, tile, origin)==result)
    assert(attempts==#routes and messages==notify)
end
for _, state in ipairs({-1,0,1,3,999}) do
    exercise(state,east,gate,gate,true,{}, {east},1,true)
end
exercise(2,east,gate,gate,true,{}, {throne},0,true)
exercise(2,east,gate,gate,true,{[1]=true}, {throne},0,false)
exercise(-1,gate,gate,gate,true,{}, {south},1,true)
exercise(-1,Position(0,0,0),gate,gate,true,{}, {south},1,true)
exercise(-1,east,gate,gate,true,{[1]=true}, {east,south},1,true)
exercise(-1,south,gate,gate,true,{[1]=true}, {south},1,false)
exercise(-1,east,gate,gate,false,{}, {},0,true)
exercise(2,east,east,east,true,{}, {},0,true)
exercise(2,east,gate,throne,true,{}, {},0,true)
print("14 cases passed: legacy storage gate, rollback, and UID registration")

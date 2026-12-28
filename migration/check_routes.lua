-- Run registered movement, login and kill callbacks in the XML profile.
local handlers,index,player,creatures,object,at,key,tick,pending=...
local p=player(867)
local from=Position(1,2,7)
local oldTile,oldCreate=Tile,Game.createItem
CONST_PROP_BLOCKSOLID=CONST_PROP_BLOCKSOLID or 777
function Tile(pos)
    if pos==from then return {} end
    local tile=oldTile(pos)
    if not tile then return nil end
    local view={}
    for k,v in pairs(tile) do view[k]=v end
    function view:getGround() return not p.missingGround and true or nil end
    function view:hasProperty(prop) return prop==CONST_PROP_BLOCKSOLID and p.solid==true end
    return view
end
function p:getItemCount(id) assert(id==2836) return self.book or 0 end
function p:teleportTo(pos)
    if pos~=from and self.blocked then return false end
    self.pos=pos
    return true
end
local total=0
for n,route in pairs(questRoutes) do
    local fn=assert(handlers['stepin'..route.selector..n])
    for _,anchor in ipairs(index['StepIn'..n].anchors) do
        local start=at(anchor[1])
        local obj=object(anchor[2])
        obj[route.selector]=n
        local function run() return fn(p,obj,start,from) end
        p.pos,p.s[56123],p.book=start,route.minimum or -1,1
        if route.temporary then
            run()
            assert(p.pos==start and p.s[56123]==-1)
            obj:setCustomAttribute("angelion-inquisition",1)
        end
        obj.id=1
        run()
        assert(p.pos==start)
        obj.id=anchor[2]
        fn(p,obj,from,start)
        assert(p.pos==start)
        if route.book then
            p.book=0
            run()
            assert(p.pos==from)
            p.book=1
        end
        if route.minimum then
            assert(route.minimum==n-2000)
            p.pos,p.s[56123]=start,route.minimum-1
            run()
            assert(p.pos==from and p.s[56123]==route.minimum-1)
            p.s[56123]=route.minimum
        end
        p.pos,p.blocked=start,true
        run()
        assert(p.pos==from and p.s[56123]==(route.minimum or -1))
        p.pos,p.blocked,p.solid=start,false,true
        run()
        assert(p.pos==from and p.s[56123]==(route.minimum or -1))
        p.pos,p.solid,p.missingGround=start,false,true
        run()
        assert(p.pos==from and p.s[56123]==(route.minimum or -1))
        p.pos,p.missingGround=start,false
        run()
        assert(key(p.pos)==key(at(route.dest)) and p.book==1,n)
        assert(p.s[56123]==(route.grant or route.minimum or -1))
        if route.grant then
            assert(route.grant==(n==3000 and 1 or n-999))
            p.s[56123]=9
            run()
            assert(p.s[56123]==9)
        end
        total=total+1
    end
end
assert(total==60)
-- AID 1001 is also on unrelated map items. Even a matching portal type
-- with a token must be inert away from the boss tile.
local unrelated=object(8859,nil,70001,1001)
unrelated:setCustomAttribute("angelion-inquisition",1)
p.pos,p.s[56123]=from,nil
handlers.stepinaid1001(p,unrelated,Position(31950,31045,7),from)
assert(p.pos==from and not p.s[56123])
for _,n in ipairs({28821,28822,28826}) do
    assert(not handlers["stepinaid"..n] and not dofile("reserve/StepIn/aid-"..n..".lua")(p))
end

ITEM_ATTRIBUTE_NAME="name"
dofile("data/scripts/angelion/inquisition.lua")
function p:registerEvent(name) self.registered=name end
assert(creatures.AngelionInquisitionLogin.onLogin(p) and p.registered=="AngelionInquisition")
local kill=creatures[p.registered].onKill
local function monster(name,x,y,z)
    local pos=Position(x,y,z)
    function pos:getDistance(to) return math.max(math.abs(x-to.x),math.abs(y-to.y)) end
    return {getPosition=function() return pos end,getName=function() return name end,
        isMonster=function() return true end,getMaster=function(t) return t.master end,
        getHealth=function(t) return t.health or 1 end}
end
local spectators={}
function Game.getSpectators(pos,multi,players,l,r,u,d)
    assert(key(pos)=="33232,31728,11" and not multi and not players and l==8 and r==8 and u==6 and d==6)
    return spectators
end
local twins={monster("Golgordan",33236,31728,11),monster("Latrivan",33228,31728,11)}
local function run(n,boss)
    local start=at(index['StepIn'..n].anchors[1][1])
    local function portal() return Tile(start):getItemById(8859) end
    assert(not portal() and #pending==0)
    boss.master=p
    kill(p,boss)
    boss.master=nil
    kill(p,monster(boss:getName(),1,2,11))
    kill(p,monster(boss:getName(),start.x,start.y,10))
    assert(not portal() and #pending==0)
    Game.createItem=function() return nil end
    kill(p,boss)
    Game.createItem=oldCreate
    assert(#pending==0)
    kill(p,boss)
    local first=assert(portal())
    assert(first.aid==n and first.name=='magic forcefield')
    kill(p,boss)
    assert(#pending==1)
    p.s[56123]=-1
    handlers['stepinaid'..n](p,first,start,from)
    assert(p.s[56123]==n-999 and key(p.pos)==key(at(questRoutes[n].dest)))
    first:remove()
    kill(p,boss)
    local nextPortal=assert(portal())
    tick(120000)
    assert(portal()==nextPortal)
    tick(120000)
    assert(not portal())
end
for i,name in ipairs({"Ushuriel","Zugurosh","Madareth","twins","Annihilon","Hellgorak"}) do
    if i==4 then
        for j,boss in ipairs(twins) do
            spectators={twins[3-j]}
            kill(p,boss)
            assert(#pending==0)
            spectators={}
            run(1004,boss)
        end
    else
        run(1000+i,monster(name,table.unpack(testSpawns[name])))
    end
end
-- The in-room lever grants access to a distinct, map-backed quest door.
-- The chest lock (6076) must remain separate from the access key (6079).
local access=player(868)
local lever=object(2772,nil,6076)
local door=object(5104,nil,70001,6079)
local entry=Position(32320,32258,9)
local gates=dofile("data/angelion/quest_doors.lua")
function Tile() return {getHouse=function() end,hasFlag=function() return false end,
    getCreatureCount=function() return 0 end} end
function access:sendTextMessage() end
function access:sendCancelMessage() end
function entry:sendSingleSoundEffect() end
assert(gates.use(access,door,entry) and door.id==5104)
local use=handlers.useuid6076
use(access,lever,Position(33104,31724,10))
assert(not access.s[6079])
for i=1,2 do use(access,lever,Position(33104,31724,11)) end
assert(access.s[6079]==1 and not access.s[6076])
assert(gates.use(access,door,entry) and door.id==5105 and access.pos==entry)
Tile=oldTile
print("OK R7: 60 starts, Tible, floors, Inquisition thresholds, both twins, replay and old timers")

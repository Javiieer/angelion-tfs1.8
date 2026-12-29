-- Run against the generated event dispatcher and real baseline map contents.
local env = ...
local handlers,index,player,tiles,walls,puzzles,portals,creatures=table.unpack(env)
local cid=Angelion18.client
local pending,world,occupied={}, {}, {}
local function key(p) return p.x..','..p.y..','..p.z end
local function at(v) return Position(v[1],v[2],v[3]) end
local timerId = 0
function addEvent(fn,ms,...)
    timerId=timerId+1
    table.insert(pending,{fn,ms,{...},timerId})
    return timerId
end
function stopEvent(id)
    for i,event in ipairs(pending) do
        if event[4]==id then table.remove(pending,i) return true end
    end
    return false
end
local function tick(ms)
    local nextCall=table.remove(pending,1)
    assert(nextCall and nextCall[2]==ms,ms)
    nextCall[1](table.unpack(nextCall[3]))
end
local function object(id,p,uid,aid)
    local obj={id=id,uid=uid or 0,aid=aid or 0}
    function obj:getId() return self.id end
    function obj:getCount() return 1 end
    function obj:getPosition() return p and Position(p.x,p.y,p.z) or nil end
    function obj:getUniqueId() return self.uid end
    function obj:getActionId() return self.aid end
    function obj:setActionId(a) self.aid=a return true end
    function obj:setAttribute(k,v) self[k]=v return true end
    function obj:setCustomAttribute(k,v) self[k]=v return true end
    function obj:getCustomAttribute(k) return self[k] end
    function obj:transform(i) self.id=i return true end
    function obj:remove() assert(not self.gone) self.gone=true return true end
    function obj:setDestination(dest) self.dest=dest end
    function obj:getDestination() return self.dest end
    if p then table.insert(world[key(p)].items,obj) end
    return obj
end
function Tile(p)
    local k=key(p)
    if world[k] then return world[k] end
    local tile={items={}}
    world[k]=tile
    for _,id in ipairs(assert(tiles[k],k)) do object(id,p) end
    function tile:getTopDownItem()
        for i=#self.items,2,-1 do if not self.items[i].gone then return self.items[i] end end
    end
    function tile:getGround() return self.items[1] end
    function tile:getItems()
        local out={}
        for i=2,#self.items do if not self.items[i].gone then out[#out+1]=self.items[i] end end
        return out
    end
    function tile:getCreatureCount() return occupied[k] and 1 or 0 end
    function tile:getItemById(id)
        for _,v in ipairs(self.items) do if not v.gone and v.id==id then return v end end
    end
    return tile
end
function Game.createItem(id,_,p) if p then Tile(p) end return object(id,p) end
local function get(v,sid) return Tile(at(v)):getItemById(cid(sid or v[4])) end
local function put(v,sid) return Game.createItem(cid(sid or v[4]),1,at(v)) end
local tester=player(10)
local function trigger(kind,n)
    local row=assert(index[kind..n],kind..n)
    local v=row.anchors[1]
    local p=at(v[1])
    local obj=assert(Tile(p):getItemById(v[2]),n)
    obj[row.selector]=n
    local fn=assert(handlers[kind:lower()..row.selector..n])
    return function(who) return fn(who or tester,obj,p) end,obj
end
for _,n in ipairs({41191,41192,41193,41194,13309,56222,8889,6413,6462}) do
    local spec=walls[n]
    local moved=n==6413 or n==6462
    local run,item=trigger(moved and 'AddItem' or 'Use',n)
    local obj=moved and object(cid(n==6413 and 1774 or 6300))
    if moved then
        local junk=object(100)
        run(junk)
        assert(not junk.gone and #pending==0)
    end
    if n==6462 then
        run(obj)
        assert(not obj.gone and #pending==0)
        for _,v in ipairs(spec[2]) do assert(not get(v)) put(v) end
    elseif n==8889 then
        run()
        assert(#pending==0)
        obj=put({32594,32214,9,2166})
    end
    local first=spec[2][1]
    local other=put(first,2160)
    for _,v in ipairs(spec[2]) do assert(get(v),n) end
    run(moved and obj)
    assert(not obj or obj.gone)
    for _,v in ipairs(spec[2]) do assert(not get(v),n) end
    if n==41191 then run() end
    assert(#pending==1)
    local k=key(at(first))
    occupied[k]=true
    tick(spec[1]*1000)
    assert(not get(first))
    occupied[k]=nil
    tick(1000)
    for _,v in ipairs(spec[2]) do assert(get(v),n) end
    assert(not other.gone and #pending==0)
    if n==8889 then
        put({32594,32214,9,2166})
        run()
        run()
        local restored=get(first)
        assert(restored)
        tick(120000)
        assert(restored==get(first))
    end
end
for _,n in ipairs({12942,51061}) do
    local run=trigger('Use',n)
    local aid,offers=table.unpack(puzzles[n])
    local supplied={}
    for i,v in ipairs(offers) do
        if i==#offers then run() assert(not get(portals[aid],1387) and not supplied[1].gone) end
        supplied[i]=get(v) or put(v)
    end
    run()
    for _,v in ipairs(supplied) do assert(v.gone) end
    assert(get(portals[aid],1387):getActionId()==aid)
    trigger('StepIn',aid)()
    assert(not get(portals[aid],1387))
    assert(tester.pos.x==(aid==2222 and 32875 or 32920))
end
do
    local keyUse=trigger('Use',11001)
    local buyer=player(66)
    local create=Game.createItem
    Game.createItem=function() return nil end
    keyUse(buyer)
    assert(not buyer.s[10004])
    Game.createItem=create
    buyer.full=true
    keyUse(buyer)
    assert(not buyer.s[10004] and buyer.grants==0)
    buyer.full=false
    keyUse(buyer) keyUse(buyer)
    assert(buyer.s[10004]==1 and buyer.grants==1 and buyer.gift.aid==3899 and buyer.gift.id==cid(2089))
    local crank,lever=trigger('Use',11003)
    local dest={32479,31900,5}
    local change=lever.transform
    lever.transform=function() return false end
    crank(buyer)
    assert(not buyer.s[10008] and not get(dest,1739))
    lever.transform=change
    occupied[key(at(dest))]=true
    crank(buyer)
    assert(not buyer.s[10008] and not get(dest,1739))
    occupied[key(at(dest))]=nil
    crank(buyer)
    assert(get(dest,1739) and buyer.s[10008]==1 and lever.id==2773)
    get(dest,1739):remove()
    lever.id=2772
    crank(buyer)
    assert(not get(dest,1739))
end
local stair={32478,31904,5}
local box=put({32476,31900,5,1739})
trigger('AddItem',11004)(box)
assert(get(stair,1386))
box:remove()
trigger('RemoveItem',11004)(box)
assert(not get(stair,1386))
local foreign=put({32478,31904,5,1386})
trigger('RemoveItem',11004)(box)
assert(not foreign.gone)
foreign:remove()
do
    local press,pad=trigger('StepIn',51886)
    local release=trigger('StepOut',51886)
    local dest={32854,32321,11}
    local decoy=put({32854,32321,11,2160})
    local change=pad.transform
    pad.transform=function() return false end
    press()
    assert(pad.id==431 and not get(dest,5543))
    pad.transform=change
    local existing=put({32854,32321,11,5543})
    press() release()
    assert(not existing.gone and pad.id==431)
    existing:remove()
    press() press()
    assert(pad.id==430 and get(dest,5543))
    occupied['32906,32287,12']=true
    release()
    assert(pad.id==430 and get(dest,5543))
    occupied['32906,32287,12']=nil
    release() release()
    assert(pad.id==431 and not get(dest,5543) and not decoy.gone)
    local explode=trigger('StepIn',14551)
    local oldPosition,effects=Position,0
    function Position(x,y,z)
        local p=oldPosition(x,y,z)
        function p:sendMagicEffect(effect)
            effects=effects+1
            assert(x==32826 and y==32273+effects and z==12 and effect==4)
        end
        return p
    end
    explode() explode()
    Position=oldPosition
    assert(effects==6 and tester.s[45114]==1)
    for _,s in ipairs({{16772,32754,32365,15},{16773,32725,32381,15},{16774,32827,32241,12}}) do
        local run,obj=trigger('StepIn',s[1])
        local p=at(index['StepIn'..s[1]].anchors[1][1])
        local id,previous=obj.id,tester.pos
        obj.id=431
        run()
        assert(tester.pos==previous)
        obj.id=id
        local teleport=tester.teleportTo
        function tester:teleportTo(to,push)
            if not push then return false end
            self.pos=to
            return true
        end
        handlers['stepinaid'..s[1]](tester,obj,p,p)
        assert(tester.pos==p)
        tester.teleportTo=teleport
        run()
        assert(tester.pos.x==s[2] and tester.pos.y==s[3] and tester.pos.z==s[4])
    end
    print("OK R6: POI stairs, six effects, three portals, Paradox key, crate and ladder ownership")
end
assert(load(load_source("check_routes.lua"),"@check_routes.lua"))(handlers,index,player,creatures,object,at,key,tick,pending)
do
    local run,lever=trigger("Use",11002)
    local goal={32476,31904,6}
    run()
    assert(not get(goal,1386))
    for _,x in ipairs({32478,32479,32481}) do
        get({x,31900,6},1946):transform(cid(1945))
    end
    run()
    assert(get(goal,1386) and lever.id==2773)
    occupied[key(at(goal))]=true
    run()
    assert(get(goal,1386) and lever.id==2773)
    occupied[key(at(goal))]=nil
    run()
    assert(not get(goal,1386) and lever.id==2772)
    run()
    get(goal,1386):remove()
    local foreign=put(goal,1386)
    run()
    assert(not foreign.gone)
end
for _,spec in ipairs({
    {11004,{32478,31904,4},32476,31900,{2682,2676,2679,2674,2681,2678}},
    {11005,{32479,31904,3},32478,31903,{2628,2634}}
}) do
    local aid,goal,x,y,food=table.unpack(spec)
    local run,lever=trigger("Use",aid)
    local spots={}
    for i,sid in ipairs(food) do
        spots[i]={x+i-1,y,goal[3],sid}
        run()
        assert(not get(goal,1386) and lever.id==2772)
        put(spots[i])
    end
    local cover=put(spots[1],2160)
    run()
    assert(not cover.gone and not get(goal,1386))
    cover:remove()
    local last=get(spots[#food])
    last.aid=100
    run()
    assert(not get(goal,1386))
    last.aid=0
    local transform=lever.transform
    lever.transform=function() return false end
    run()
    assert(not get(goal,1386))
    lever.transform=transform
    local remove=last.remove
    last.remove=function() return false end
    run()
    assert(lever.id==2772 and not get(goal,1386))
    for _,spot in ipairs(spots) do assert(get(spot)) end
    last.remove=remove
    run()
    assert(get(goal,1386) and lever.id==2773)
    for _,spot in ipairs(spots) do assert(not get(spot)) end
    run()
    if aid==11005 then
        tick(45000) -- failed attempt must not remove the next cycle
        assert(get(goal,1386))
        occupied[key(at(goal))]=true
        tick(45000)
        assert(get(goal,1386))
        occupied[key(at(goal))]=nil
        tick(1000)
    end
    assert(lever.id==2772 and not get(goal,1386))
end
print("OK R7: Paradox switch pattern, both food levers, rollback, occupied and foreign ladders")
trigger('StepIn',13003)()
assert(get({32478,31902,7},1385))
tick(45000)
assert(get({32478,31902,7},1304))
trigger('Use',42880)()
assert(not get({32849,32282,10},1304))
trigger('StepIn',43119)()
assert(get({32849,32282,10},1304))
trigger('Use',39511)()
assert(get({32739,32393,14},6434))
trigger('Use',39512)()
assert(tester.pos.x==32712 and get({32739,32392,14},6434):getActionId()==39511)
print('OK walls, delays, busy tiles, decoys, DCQ portals, Paradox, POI, mirror')
-- Only the four source-backed shield gates are solid-to-solid transforms.
-- For these cases the real dispatcher needs native-like Position equality,
-- the exact physical handle and one untagged non-ground item per target.
local shieldWalls={[12965]=1050,[12966]=1049,[12967]=1050,[12968]=1049}
local oldPosition=Position
local positionMeta={__eq=function(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end}
local cases,shieldCases=0,0
for n,group in pairs(testGates) do
    local run,handle=trigger('Use',n)
    local decoy=put(group[1],2160)
    for _,cell in ipairs(group) do assert(get(cell),n) end
    if shieldWalls[n] then
        Position=function(x,y,z) return setmetatable(oldPosition(x,y,z),positionMeta) end
        local off,on=cid(1945),cid(1946)
        local originals={}
        for i,cell in ipairs(group) do
            originals[i]=get(cell)
            assert(Tile(at(cell)):getGround():getId()==429,n)
        end
        local hp=at(index['Use'..n].anchors[1][1])
        assert(Tile(hp):getGround():getId()==7350,n)
        local function state(closed)
            assert(handle:getId()==(closed and on or off),n)
            for i,cell in ipairs(group) do
                local obj=get(cell,closed and shieldWalls[n] or cell[4])
                assert(obj==originals[i] and not obj.gone,n)
                assert(#Tile(at(cell)):getItems()==1,n)
            end
        end
        -- Foreign item must keep the whole group unchanged, not be deleted.
        run()
        assert(handle.id==off and not decoy.gone,n)
        for i,cell in ipairs(group) do assert(get(cell)==originals[i],n) end
        decoy:remove()
        state(false)
        -- A target tile occupied by a creature: reject complete group.
        local k=key(at(group[1]))
        occupied[k]=true
        run()
        occupied[k]=nil
        state(false)
        -- A tagged/out-of-sync item: reject complete group, preserve original.
        originals[1].aid=9999
        run()
        assert(originals[1].aid==9999,n)
        originals[1].aid=0
        state(false)
        local change=originals[#originals].transform
        originals[#originals].transform=function() return false end
        run()
        originals[#originals].transform=change
        state(false)
        run()
        state(true)
        occupied[k]=true
        run()
        occupied[k]=nil
        state(true)
        run()
        state(false)
        Position=oldPosition
        shieldCases=shieldCases+1
    else
        run()
        assert(handle:getId()==cid(1946),n)
        for _,cell in ipairs(group) do assert(not get(cell),n) end
        if n~=56267 and n~=13310 then
            local k=key(at(group[1]))
            occupied[k]=true
            run()
            assert(handle:getId()==cid(1946),n)
            occupied[k]=nil
            run()
            assert(handle:getId()==cid(1945),n)
            for _,cell in ipairs(group) do assert(get(cell),n) end
        end
        assert(not decoy.gone)
    end
    cases=cases+1
end
assert(shieldCases==4)
print('OK four Inquisition shield selectors, exact originals, guards and rollback')
print('OK',cases,'additional gate selectors')
for n,spec in pairs(testBridges) do
    local run,lever=trigger('Use',n)
    if n==8933 then
        run()
        assert(lever.id==cid(1945))
        put({32800,32339,11,2016})
    end
    for _,cell in ipairs(spec[3]) do assert(get(cell,spec[1]),n) end
    run()
    for _,cell in ipairs(spec[3]) do assert(get(cell,spec[2]),n) end
    run()
    for _,cell in ipairs(spec[3]) do assert(get(cell,n==8933 and spec[2] or spec[1]),n) end
    for _,decor in ipairs(spec[4]) do assert(get(decor),n) end
end
print('OK bridges and floor switches')
local pick=Angelion18.pythius.pick
local rock={32551,31379,15}
function tester:getLevel() return 99 end
assert(not pick(tester,nil,nil,nil,at(rock)))
function tester:getLevel() return 100 end
function Game.getSpectators() return {} end
function Game.createMonster() return {remove=function() end} end
assert(pick(tester,nil,nil,nil,at(rock)))
assert(not pick(tester,nil,nil,nil,at(rock)))
local enter=trigger('StepIn',60126)
assert(enter())
assert(tester.pos.x==32560 and tester.pos.y==31404)
assert(get(rock,1304) and get(rock,9341) and not get({32551,31376,15},1387))
for x=32550,32551 do
    for y=31373,31379 do assert(not get({x,y,15},5815)) end
end
print("OK Pythius pick, entry, duplicate prevention and restoration")

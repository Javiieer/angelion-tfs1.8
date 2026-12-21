-- AID 60126 only exists after an eligible pick use. Keep the map's mixed lava floor.
local M={}
local cid=Angelion18.client
local path,session={}
for x=32550,32551 do
    for y=31373,31379 do path[#path+1]={x,y,15} end
end
local function tile(p) return Tile(Position(p[1],p[2],p[3])) end
local function locate(p,sid) return tile(p):getItemById(cid(sid)) end
local function place(p,sid) return Game.createItem(cid(sid),1,Position(p[1],p[2],p[3])) end
local trigger,entrance={32551,31379,15},{32551,31376,15}
-- Recovery window for an opened entrance without a successful entry.
local openWindowMs, retryMs = 120000, 1000
local nextSessionId = 0
local restore

local function defer(current, delay)
    if current.pending then return true end
    local event = addEvent(restore, delay, current.id)
    if not event or event == 0 then return false end
    current.pending = event
    return true
end

restore = function(id)
    local current = session
    if not current or current.id ~= id then return end
    current.pending = nil
    for _,p in ipairs(path) do
        if tile(p):getCreatureCount()>0 then defer(current,retryMs) return end
    end
    current.restoring = true
    local gate = current.gate and locate(entrance,1387)
    if gate and gate:getActionId() == 60126 then
        if not gate:remove() then defer(current,retryMs) return end
    end
    current.gate = false
    for i,p in ipairs(path) do
        local t = tile(p)
        local ground = t:getGround()
        if ground and ground:getId()==cid(5815) then
            ground:transform(current.ground[i])
            local restored = t:getGround()
            if not restored or restored:getId()~=current.ground[i] then
                defer(current,retryMs)
                return
            end
        else
            local plate=locate(p,5815)
            if plate and not plate:remove() then defer(current,retryMs) return end
        end
    end
    for _,sid in ipairs({1304,9341}) do
        if not locate(trigger,sid) and not place(trigger,sid) then defer(current,retryMs) return end
    end
    session = nil
end

local function closeNow(current)
    if current.pending then
        stopEvent(current.pending)
        current.pending = nil
    end
    restore(current.id)
end
function M.pick(player,item,from,target,p,hotkey)
    if p.x~=32551 or p.y~=31379 or p.z~=15 then
        return onUsePick(player,item,from,target,p,hotkey)
    end
    if session or player:getLevel()<100 or player:getStorageValue(13101)>=1 then return false end
    if not tile(trigger) or not tile(entrance) then return false end
    local rock,seal=locate(trigger,1304),locate(trigger,9341)
    if not rock or not seal or locate(entrance,1387) then return false end
    local original={}
    for i,point in ipairs(path) do
        local t=tile(point)
        if not t or not t:getGround() or t:getCreatureCount()>0 or locate(point,5815) then return false end
        original[i]=t:getGround():getId()
    end
    nextSessionId = nextSessionId+1
    local current = {id=nextSessionId,ground=original}
    session=current
    rock:remove()
    seal:remove()
    for _,point in ipairs(path) do
        if not place(point,5815) then closeNow(current) return false end
    end
    local gate=place(entrance,1387)
    if not gate then closeNow(current) return false end
    gate:setActionId(60126)
    current.gate = true
    if not defer(current,openWindowMs) then closeNow(current) return false end
    return true
end
function M.enter(player,item,_,from)
    if not session or session.restoring or player:getLevel()<100 or player:getStorageValue(13101)>=1 then
        player:teleportTo(from,true)
        return true
    end
    local center=Position(32566,31406,15)
    local living
    for _,other in ipairs(Game.getSpectators(center,false,false,6,6,7,7)) do
        if other:isPlayer() then player:teleportTo(from,true) return true end
        if other:getName():lower()=="pythius the rotten" then living=other end
    end
    local boss=living or Game.createMonster("Pythius The Rotten",Position(32572,31405,15),true)
    if not boss or not player:teleportTo(Position(32560,31404,15)) then
        if boss and not living then boss:remove() end
        player:teleportTo(from,true)
        return true
    end
    session.restoring = true
    closeNow(session)
    return true
end
function M.drop(moved)
    if session and not session.restoring and moved:getType():isMovable() then moved:moveTo(Position(32560,31404,15)) end
    return true
end
return M

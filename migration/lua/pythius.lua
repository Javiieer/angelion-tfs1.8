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
local function restore()
    if not session then return end
    for _,p in ipairs(path) do
        if tile(p):getCreatureCount()>0 then addEvent(restore,1000) return end
    end
    for i,p in ipairs(path) do
        local ground=tile(p):getGround()
        if ground and ground:getId()==cid(5815) then
            ground:transform(session[i])
        else
            local plate=locate(p,5815)
            if plate then plate:remove() end
        end
    end
    for _,sid in ipairs({1304,9341}) do if not locate(trigger,sid) then place(trigger,sid) end end
    session=nil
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
    session=original
    rock:remove()
    seal:remove()
    for _,point in ipairs(path) do
        if not place(point,5815) then restore() return false end
    end
    local gate=place(entrance,1387)
    if not gate then restore() return false end
    gate:setActionId(60126)
    return true
end
function M.enter(player,item,_,from)
    if not session or player:getLevel()<100 or player:getStorageValue(13101)>=1 then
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
    item:remove()
    restore()
    return true
end
function M.drop(moved)
    if session and moved:getType():isMovable() then moved:moveTo(Position(32560,31404,15)) end
    return true
end
return M

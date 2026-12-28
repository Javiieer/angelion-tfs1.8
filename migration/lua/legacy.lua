-- Compatibility for the old data/lib modules. Each script has its own environment.
-- Never overwrite the engine's global Storage, string or table libraries.
local M = {}

function M.createClass(parent)
    local class = setmetatable({}, {__index=parent})
    function class:new(instance)
        return setmetatable(instance or {}, {__index=class})
    end
    function class:getSelf() return class end
    function class:getParent() return parent end
    function class:isa(expected)
        local base=class
        while base do
            if base==expected then return true end
            base=base:getParent()
        end
        return false
    end
    function class:setAttributes(values)
        for k,v in pairs(values) do class[k]=v end
    end
    return class
end

M.wait=coroutine.yield
function M.runThread(thread)
    if coroutine.status(thread)~="suspended" then return false end
    local ok, delay=coroutine.resume(thread)
    if not ok then error(delay,0) end
    if coroutine.status(thread)=="dead" then return true end
    assert(type(delay)=="number" and delay>=0, "wait requires a delay in milliseconds")
    return addEvent(function() M.runThread(thread) end, delay)
end
function M.createThread(fn)
    -- Only script functions may be scheduled. No evaluation of command text.
    if type(fn)~="function" then return false end
    return M.runThread(coroutine.create(fn))
end

for name,base in pairs({isSorcerer=1,isDruid=2,isPaladin=3,isKnight=4,isRookie=0}) do
    M[name]=function(cid)
        local player=Player(cid)
        if not player then return false end
        local id=player:getVocation():getId()
        return id==base or (base>0 and id==base+4)
    end
end

function M.isInRange(pos,first,last)
    return Position(pos):isInRange(first,last)
end
function M.getDistanceBetween(a,b)
    return math.max(math.abs(a.x-b.x),math.abs(a.y-b.y))+(a.z==b.z and 0 or 15)
end
function M.getDirectionTo(a,b)
    if a.x>b.x then
        return a.y>b.y and DIRECTION_NORTHWEST or a.y<b.y and DIRECTION_SOUTHWEST or DIRECTION_WEST
    elseif a.x<b.x then
        return a.y>b.y and DIRECTION_NORTHEAST or a.y<b.y and DIRECTION_SOUTHEAST or DIRECTION_EAST
    end
    return a.y<b.y and DIRECTION_SOUTH or DIRECTION_NORTH
end
function M.getPositionByDirection(pos,direction,steps)
    local nextPos=Position(pos):getNextPosition(direction,steps)
    pos.x,pos.y=nextPos.x,nextPos.y
    return pos
end
function M.getCreatureLookPosition(cid)
    local creature=Creature(cid)
    if not creature then return false end
    return M.getPositionByDirection(creature:getPosition(),creature:getDirection())
end
function M.doComparePositions(a,b)
    return a.x==b.x and a.y==b.y and a.z==b.z
end
function M.getArea(pos,x,y)
    local area={}
    for i=pos.x-x,pos.x+x do
        for j=pos.y-y,pos.y+y do area[#area+1]={x=i,y=j,z=pos.z} end
    end
    return area
end

local exhaustion={}
function exhaustion.get(cid,key)
    local player=Player(cid)
    if not player or player:hasFlag(PlayerFlag_HasNoExhaustion) then return false end
    local remaining=player:getStorageValue(key)-os.time()
    return remaining>=0 and remaining or false
end
function exhaustion.check(cid,key) return exhaustion.get(cid,key)~=false end
function exhaustion.set(cid,key,duration)
    local player=Player(cid)
    if not player or duration<0 then return false end
    if not player:hasFlag(PlayerFlag_HasNoExhaustion) then
        player:setStorageValue(key,os.time()+duration)
    end
    return true
end
function exhaustion.make(cid,key,duration)
    return not exhaustion.check(cid,key) and exhaustion.set(cid,key,duration)
end
M.exhaustion=exhaustion

local strings={}
function strings.trim(text)
    return text:match("^%s*(.-)%s*$")
end
function strings.split(text)
    if text:find("[^%w%s]") then return {} end
    local words={}
    for word in text:gmatch("%w+") do words[#words+1]=word end
    return words
end
function strings.explode(text,sep,limit)
    if type(sep)~="string" or sep=="" or text=="" then return {} end
    local parts,offset={},1
    while not limit or limit<=0 or #parts<limit do
        local a,b=text:find(sep,offset)
        if not a or b<a then break end
        parts[#parts+1]=strings.trim(text:sub(offset,a-1))
        offset=b+1
    end
    parts[#parts+1]=strings.trim(text:sub(offset))
    return parts
end
function strings.timediff(seconds)
    local result={}
    for _,unit in ipairs({{"week",604800},{"day",86400},{"hour",3600},{"minute",60},{"second",1}}) do
        local count=math.floor(seconds/unit[2])
        seconds=seconds%unit[2]
        if count>0 then
            local prefix=#result==0 and "" or unit[2]==1 and " and " or ", "
            result[#result+1]=prefix..count.." "..unit[1]..(count==1 and "" or "s")
        end
    end
    return result
end

local tables={}
function tables.find(values,expected)
    for k,v in pairs(values) do if v==expected then return k end end
end
function tables.count(values,expected)
    local n=0
    for _,v in pairs(values) do if v==expected then n=n+1 end end
    return n
end
tables.countElements=tables.count
function tables.contains(text,words)
    if type(text)=="table" then return tables.find(text,words)~=nil end
    for _,word in ipairs(words) do
        if text:find("%f[%w]"..word.."%f[%W]") then return true end
    end
    return false
end
tables.isStrIn=tables.contains
function tables.getCombinations(values,size)
    local result,indices={},{}
    if size<1 or size>#values or size%1~=0 then return result end
    for i=1,size do indices[i]=i end
    while true do
        local row={}
        for i=1,size do row[i]=values[indices[i]] end
        result[#result+1]=row
        local last=size
        while last>0 and indices[last]==#values-size+last do last=last-1 end
        if last==0 then return result end
        indices[last]=indices[last]+1
        for i=last+1,size do indices[i]=indices[i-1]+1 end
    end
end

local bindData=dofile("data/angelion/legacy_data.lua")
function M.scope(api)
    local env=setmetatable({}, {__index=api})
    bindData(env,M.createClass)
    env.Storage=setmetatable({DemonOak={Done=1010,Progress=1013,Squares=1014,
        AxeBlowsBird=8288,AxeBlowsLeft=8289,AxeBlowsRight=8290,AxeBlowsFace=8291}},
        {__index=Storage or {}})
    env.WARINFO_GUILD,env.WARINFO_ENEMY,env.WARINFO_LIMIT=0,1,2
    env.table=setmetatable({}, {__index=function(_,key) return tables[key] or table[key] end})
    env.string=setmetatable({}, {__index=function(_,key) return strings[key] or string[key] end})
    env.string.expand=function(text)
        return (text:gsub("%$(%w+)",function(key)
            local v=env[key]
            if type(v)=="string" or type(v)=="number" then return v end
        end))
    end
    return env
end
return M

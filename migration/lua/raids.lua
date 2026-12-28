-- Legacy intervals for these two events were seconds. TFS expects milliseconds.
local function spawn(name,p,limit)
    if not Tile(p) or not MonsterType(name) then return false end
    if limit then
        for _,current in ipairs(Game.getSpectators(p,false,false,limit,limit,limit,limit)) do
            if current:isMonster() and current:getName():lower()==name:lower() then return false end
        end
    end
    return Game.createMonster(name,p,false,false)~=nil
end
local encounter=GlobalEvent("AngelionRoamingBoss")
function encounter.onThink()
    local entry=raidTable[math.random(#raidTable)]
    spawn(entry.boss,Position(entry.pos),2)
    return true
end
encounter:interval(1200*1000)
assert(encounter:register())
local gateId=Angelion18.client(9485)
local function stage(event)
    if event.message then
        Game.broadcastMessage(event.message,MESSAGE_EVENT_ADVANCE)
    elseif event.name then
        spawn(event.name,Position(event.x,event.y,event.z),10)
    else
        for _,entry in ipairs(event.monsters) do
            for i=1,entry[2] do
                for trial=1,10 do
                    local p=Position(math.random(event.fromx,event.tox),math.random(event.fromy,event.toy),
                        math.random(math.min(event.fromz,event.toz),math.max(event.fromz,event.toz)))
                    if spawn(entry[1],p) then break end
                end
            end
        end
    end
end
local function restore()
    for _,p in ipairs(gatePosTable) do
        local t=Tile(Position(p))
        if not t or t:getCreatureCount()>0 then addEvent(restore,2000) return end
    end
    for _,p in ipairs(gatePosTable) do
        local t=Tile(Position(p))
        if not t:getItemById(gateId) then Game.createItem(gateId,1,Position(p)) end
    end
end
local zzaion=GlobalEvent("AngelionZzaion")
function zzaion.onThink()
    local gates={}
    for _,p in ipairs(gatePosTable) do
        local t=Tile(Position(p))
        if not t then return true end
        local gate=t:getItemById(gateId)
        if not gate then restore() return true end
        table.insert(gates,gate)
    end
    for _,gate in ipairs(gates) do gate:remove() end
    for _,ev in ipairs(stages) do addEvent(stage,ev.delay,ev) end
    return true
end
zzaion:interval(28800*1000)
assert(zzaion:register())

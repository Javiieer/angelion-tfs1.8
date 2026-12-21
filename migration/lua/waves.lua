local M, busy = {}, {}
local function launch(name,duration)
    local participants={ids={}}
    busy[name]=participants
    for _,stage in ipairs(waves[name]) do
        addEvent(function()
            for _,spec in ipairs(stage[2]) do
                local mob=spec[1]
                if mob:match("^Azerus") then
                    local prior=participants.boss and Monster(participants.boss)
                    if prior then prior:remove() end
                end
                local spawn=Game.createMonster(mob,Position(spec[2],spec[3],spec[4]),true)
                if spawn then
                    table.insert(participants.ids,spawn:getId())
                    if mob:match("^Azerus") then participants.boss=spawn:getId() end
                else print("[Angelion] Cannot spawn "..mob.." in "..name) end
            end
        end,stage[1]*1000)
    end
    addEvent(function()
        if name~="arena" then
            for _,id in ipairs(participants.ids) do
                local mob=Monster(id)
                if mob then mob:remove() end
            end
        end
        if name=="children" then
            for id in pairs(participants.players) do
                local player=Player(id)
                if player then
                    local p=player:getPosition()
                    if p.z==7 and math.abs(p.x-33272)<=50 and math.abs(p.y-31116)<=50
                        and player:teleportTo(Position(33349,31412,8)) then player:setStorageValue(8823,1) end
                end
            end
        end
        busy[name]=nil
    end,duration*1000)
    return participants
end
function M.children(player)
    local group=busy.children
    if not group then
        group=launch("children",120)
        group.players={}
    end
    group.players[player:getId()]=true
    return true
end
function M.arena(player)
    if busy.arena or #Game.getSpectators(Position(33063,31035,3),false,false,10,10,9,9)>0 then return true end
    local team={}
    for i=1,2 do
        local tile=Tile(Position(33079+i,31014,2))
        local p=tile and tile:getTopCreature()
        if not p or not p:isPlayer() or p:getLevel()<80 or p:getStorageValue(4767)>=1 then return true end
        team[i]=p
    end
    if team[1]:teleportTo(Position(33059,31032,3)) then
        if team[2]:teleportTo(Position(33057,31034,3)) then launch("arena",226)
        else team[1]:teleportTo(Position(33080,31014,2)) end
    end
    return true
end
function M.azerus(player)
    if busy.azerus then player:sendCancelMessage("The globe needs to recharge.") return true end
    local gates={{32784,31177,9,9105},{32783,31175,10,9106}}
    local portals={}
    local id=Angelion18.client(1387)
    for i,p in ipairs(gates) do
        local t=Tile(Position(p[1],p[2],p[3]))
        portals[i]=t and t:getItemById(id)
        if not portals[i] or portals[i]:getActionId()~=p[4] then return true end
    end
    for _,gate in ipairs(portals) do gate:remove() end
    launch("azerus",400)
    addEvent(function()
        for _,p in ipairs(gates) do
            local position=Position(p[1],p[2],p[3])
            if not Tile(position):getItemById(id) then
                local gate=Game.createItem(id,1,position)
                if gate then gate:setActionId(p[4]) end
            end
        end
    end,300000)
    return true
end
return M

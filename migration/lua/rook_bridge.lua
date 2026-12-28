-- The shipped levers have no AID. Reuse the native transform action only at these two positions.
local function plain(obj)
    return obj and obj:getActionId()==0 and obj:getUniqueId()>65535
end

local function switch(item, p)
    if p.z~=8 or p.y~=32204 or (p.x~=32098 and p.x~=32104) then return nil end
    local id=item:getId()
    if id~=2772 and id~=2773 then return nil end
    local other=Tile(Position(64202-p.x,p.y,8))
    local peer=other and other:getItemById(id)
    if not plain(item) or not plain(peer) then return false end
    local opening=id==2772
    local ground, water, positions={}, {}, {}
    local base={4611,351,351}
    local edges={[2]=4634,[3]=4636}
    for i=1,3 do
        local pos=Position(32098+i,32205,8)
        positions[i]=pos
        local tile=Tile(pos)
        if not tile or tile:getHouse() or tile:getCreatureCount()>0 then return false end
        local floor=tile:getGround()
        if not plain(floor) or floor:getId()~=(opening and base[i] or 5770) then return false end
        ground[i]=floor
        local edge=opening and edges[i]
        if tile:getItemCount()~=(edge and 1 or 0) then return false end
        if edge then
            water[i]=tile:getItemById(edge)
            if not plain(water[i]) then return false end
        end
    end
    -- Record only completed changes. Never relocate players or remove unrelated objects.
    local undo={}
    local function change(obj, to)
        local old=obj:getId()
        if not obj:transform(to) or obj:getId()~=to then return false end
        undo[#undo+1]=function() obj:transform(old) end
        return true
    end
    local function rollback()
        for i=#undo,1,-1 do undo[i]() end
        return false
    end
    for i=1,3 do
        local edge, pos=edges[i],positions[i]
        if edge and opening then
            if not water[i]:remove() then return rollback() end
            undo[#undo+1]=function() Game.createItem(edge,1,pos) end
        end
        if not change(ground[i],opening and 5770 or base[i]) then return rollback() end
        if edge and not opening then
            local obj=Game.createItem(edge,1,pos)
            if not obj then return rollback() end
            undo[#undo+1]=function() obj:remove() end
        end
    end
    local nextId=opening and 2773 or 2772
    if not change(peer,nextId) or not change(item,nextId) then return rollback() end
    return true
end
return switch

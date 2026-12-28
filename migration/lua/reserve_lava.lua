-- This two-lever variant is incompatible with the single Infernatil lever on the current map.
return function(player,item,pos)
    if not item or item:getUniqueId()~=spec.id or item:getActionId()~=0 then return false end
    local id=item:getId()
    if id~=2772 and id~=2773 then return false end
    local old,new=727,410
    if id==2773 then old,new=new,old end
    local objects={}
    local found=false
    for _,p in ipairs(spec.levers) do
        local tile=Tile(Position(table.unpack(p)))
        local lever=tile and tile:getItemById(id)
        if not lever or lever:getActionId()~=0 then return false end
        local uid=lever:getUniqueId()
        if uid~=56330 and uid~=56331 then return false end
        if uid==spec.id and pos.x==p[1] and pos.y==p[2] and pos.z==p[3] then found=true end
        objects[#objects+1]={lever,id,id==2772 and 2773 or 2772}
    end
    if not found or objects[1][1]:getUniqueId()==objects[2][1]:getUniqueId() then return false end
    for _,p in ipairs(spec.floors) do
        local tile=Tile(Position(table.unpack(p)))
        if not tile or tile:getHouse() or tile:getCreatureCount()>0 or tile:getItemCount()>0 then return false end
        local floor=tile:getGround()
        if not floor or floor:getId()~=old or floor:getActionId()~=0 or floor:getUniqueId()<=65535 then return false end
        objects[#objects+1]={floor,old,new}
    end
    for i,v in ipairs(objects) do
        if not v[1]:transform(v[3]) or v[1]:getId()~=v[3] then
            for j=i-1,1,-1 do objects[j][1]:transform(objects[j][2]) end
            return false
        end
    end
    return true
end

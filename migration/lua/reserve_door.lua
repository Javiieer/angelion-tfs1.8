-- Use the same seven KV flags as the merged POI throne package.
local function completed(player)
    local flags=player:kv():scoped("angelion-poi"):scoped("thrones")
    for _,name in ipairs({"verminor","infernatil","tafariel","apocalypse","pumin","ashfalor","bazir"}) do
        if flags:get(name)~=true then return false end
    end
    return true
end
return function(player,item,p)
    if not player:isPlayer() then return false end
    if spec.finish then
        if completed(player) then player:setStorageValue(83422,1) end
        return true
    end
    if not item or not p or p.x==CONTAINER_POSITION then return false end
    if spec.uid then
        if item:getUniqueId()~=5999 or item:getId()~=Angelion18.client(1223) then return false end
    elseif item:getActionId()~=spec.id then return false end
    if spec.poi and not completed(player) then return true end
    if spec.id==58266 and player:getStorageValue(102500)<1 then return true end
    local here=player:getPosition()
    if here.z~=p.z or math.abs(here.x-p.x)>1 or math.abs(here.y-p.y)>1 then return true end
    if not spec.uid and (here.y~=p.y or math.abs(here.x-p.x)~=1) then return true end
    local tile=Tile(p)
    if not tile or tile:getHouse() or tile:getCreatureCount()>0 then return true end
    if tile:hasFlag(TILESTATE_PROTECTIONZONE) and player:isPzLocked() then return true end
    local closed=item:getId()
    local open=spec.uid and Angelion18.client(1224)
    for _,group in ipairs({QuestDoorTable,CustomDoorTable}) do
        for _,pair in ipairs(group) do
            if pair.closedDoor==closed then open=pair.openDoor end
        end
    end
    if not open or not item:transform(open) then return true end
    if not spec.uid and not player:teleportTo(p,true) then
        if item:getId()==open then item:transform(closed) end
    end
    return true
end

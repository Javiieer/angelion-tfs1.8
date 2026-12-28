-- Registered mechanical rod only. Water and ordered loot use client IDs.
local c=Angelion18.client
local function salvage(player,target,p)
    local owner=target:getAttribute(ITEM_ATTRIBUTE_CORPSEOWNER)
    if owner and owner~=0 and owner~=player:getId() then return true end
    if target:getActionId()~=0 or target:getUniqueId()<=65535 or
        (target:isContainer() and target:getSize()>0) then return true end
    local prize
    if math.random(100)>40 then
        for i,id in ipairs(loot) do
            if math.random(100)<30 or i==#loot then prize=id break end
        end
    end
    local pool=c(2016)
    if not target:transform(pool) or target:getId()~=pool then return true end
    target:decay()
    if prize then player:addItem(prize,1,true) end
    p:sendMagicEffect(1)
    return true
end

return function(player,rod,_,target,p)
    if rod:getId()~=c(10223) or rod:getTopParent()~=player or not target or not target:isItem()
        or not p or p.x==CONTAINER_POSITION then return false end
    local id=target:getId()
    if id==c(10499) then return salvage(player,target,p) end
    if not waters[id] then return false end
    local tile=player:getTile()
    if tile and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and id~=c(493) then
        local skill=player:getSkillLevel(SKILL_FISHING)
        if math.random(1,100+skill//10)<skill and player:exchangeItemsExact(c(8309),1,c(10224),1) then
            player:addSkillTries(SKILL_FISHING,1)
        end
    end
    p:sendMagicEffect(CONST_ME_LOSEENERGY)
    return true
end

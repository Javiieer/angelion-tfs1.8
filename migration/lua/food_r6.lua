local function angelionEat(player,item,from)
    local id=item:getId()
    if id==6279 then
        if not item:transform(6278) or item:getId()~=6278 then return false end
        player:say(player:getName().." blew out the candle.",TALKTYPE_MONSTER_SAY)
        local p=from.x==CONTAINER_POSITION and player:getPosition() or from
        p:sendMagicEffect(CONST_ME_POFF)
        return true
    end
    local food=angelionFoods[id]
    if not food then return false end
    local condition=player:getCondition(CONDITION_REGENERATION,CONDITIONID_DEFAULT)
    local seconds=condition and math.floor(condition:getTicks()/1000) or 0
    if seconds+food[1]>1200 then
        player:sendCancelMessage("You are full.")
        return true
    end
    if not player:getVocation() or not item:remove(1) then return false end
    player:feed(food[1])
    player:say(food[2],TALKTYPE_MONSTER_SAY)
    return true
end

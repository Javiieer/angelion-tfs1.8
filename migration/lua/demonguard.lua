-- Giorox Demonguard, speech-triggered fire condition.
function onCreatureSay(creature)
    if not creature:isPlayer() then return end
    local here = Npc():getPosition()
    local pos = creature:getPosition()
    if pos.z ~= here.z or here:getDistance(pos) > 3 then return end
    local fire = Condition(CONDITION_FIRE)
    fire:addDamage(10, 2000, -10)
    creature:addCondition(fire)
    selfSay('Die, intruder!')
    here:sendMagicEffect(CONST_ME_YELLOW_RINGS)
    pos:sendMagicEffect(CONST_ME_FIREAREA)
end

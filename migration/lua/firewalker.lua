local flames=MoveEvent()
flames:type("stepin")
function flames.onStepIn(creature,item,p)
    local boots=creature:isPlayer() and creature:getSlotItem(CONST_SLOT_FEET)
    local protected=boots and boots:getId()==Angelion18.client(9932)
    if creature:isPlayer() and creature:getGroup():hasFlag(PlayerFlag_CannotBeAttacked) then return true end
    local strong=item:getId()==2118 or item:getId()==2123
    local damage=strong and (protected and 2 or 20) or (protected and 1 or 10)
    local burn=Condition(CONDITION_FIRE)
    burn:addDamage(1,0,-damage)
    burn:addDamage(protected and 2 or 7,9000,protected and -1 or -10)
    creature:removeCondition(CONDITION_FIRE)
    creature:addCondition(burn)
    return true
end
flames:id(2118,2119,2123,2124)
assert(flames:register())

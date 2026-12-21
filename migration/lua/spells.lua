-- The target has an HMM rune but no matching 3174 at level 15.
local missile=Combat()
missile:setParameter(COMBAT_PARAM_TYPE,COMBAT_ENERGYDAMAGE)
missile:setParameter(COMBAT_PARAM_EFFECT,CONST_ME_ENERGYHIT)
missile:setParameter(COMBAT_PARAM_DISTANCEEFFECT,CONST_ANI_ENERGY)
missile:setParameter(COMBAT_PARAM_TARGETCASTERORTOPMOST,true)
missile:setFormula(COMBAT_FORMULA_LEVELMAGIC,-1,0,-1,-10)
local light=Spell("rune")
function light.onCastSpell(player,variant) return missile:execute(player,variant) end
light:group("attack")
light:id(3174)
light:runeId(3174)
light:name("Light Magic Missile")
light:level(15)
light:needTarget(true)
light:cooldown(1000)
light:groupCooldown(1000)
light:needLearn(false)
light:allowFarUse(true)
light:magicLevel(0)
light:charges(10)
light:isBlocking(true)
assert(light:register())

local area=Combat()
area:setArea(createCombatArea(AREA_CIRCLE3X3))
area:setParameter(COMBAT_PARAM_AGGRESSIVE,false)
local legion=Spell("instant")
function legion.onCastSpell(player,variant)
    if player:getSkull()==SKULL_BLACK then return false end
    local raised=false
    for _,position in ipairs(area:getPositions(player,variant)) do
        local tile=Tile(position)
        local corpse=tile and tile:getTopDownItem()
        if corpse and corpse:getType():isCorpse() and corpse:getType():isMovable() then
            local monster=Game.createMonster("Skeleton",position,false,false,CONST_ME_TELEPORT,player:getInstanceId())
            if monster then
                corpse:remove()
                player:addSummon(monster)
                position:sendMagicEffect(CONST_ME_MAGIC_BLUE)
                raised=true
            end
        end
    end
    return raised
end
legion:group("support")
legion:name("Undead Legion")
legion:words("exana mas mort")
legion:level(30)
legion:mana(500)
legion:isPremium(true)
legion:isSelfTarget(true)
legion:isAggressive(false)
legion:cooldown(500)
legion:vocation("druid;true","elder druid;true")
assert(legion:register())

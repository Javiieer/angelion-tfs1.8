-- Original Angelion's custom training dummy appearance and sparring stats.
-- The room-only port is not a loot or XP source.
local mType = Game.createMonsterType("Alvo")
local monster = {}
monster.description = "a training dummy"
monster.race = "blood"
monster.outfit = {lookTypeEx = 5787}
monster.health = 999999
monster.maxHealth = 999999
monster.speed = 0
monster.experience = 0
monster.corpse = 0
monster.changeTarget = {interval = 5000, chance = 8}
monster.flags = {
    summonable = false, attackable = true, hostile = true,
    illusionable = false, convinceable = false, pushable = false,
    canPushItems = false, canPushCreatures = false,
    targetDistance = 1, staticAttackChance = 90,
}
monster.attacks = {
    {name = "melee", interval = 2000, chance = 100, minDamage = -1, maxDamage = -1}
}
monster.defenses = {
    armor = 20, defense = 22,
    {name = "combat", type = COMBAT_HEALING, chance = 20, interval = 1000,
     minDamage = 999999, maxDamage = 999999, effect = CONST_ME_MAGIC_BLUE}
}
monster.elements = {
    {type = COMBAT_HOLYDAMAGE, percent = 50},
    {type = COMBAT_DEATHDAMAGE, percent = 50},
    {type = COMBAT_PHYSICALDAMAGE, percent = -15}
}
monster.immunities = {{type = "invisible", condition = true}}
monster.loot = {}
mType:register(monster)

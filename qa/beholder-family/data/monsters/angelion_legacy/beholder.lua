-- Port del datapack Angelion original a TFS 1.8/8.60.
local monsterType = Game.createMonsterType("Beholder")
local monster = {}

monster.name = "Beholder"
monster.description = "a beholder"
monster.experience = 170
monster.health = 260
monster.maxHealth = 260
monster.race = "venom"
monster.manaCost = 0
monster.speed = 75
monster.corpse = 5992
monster.outfit = { lookType = 17 }
monster.changeTarget = { interval = 5000, chance = 8 }
monster.flags = {
    summonable = false,
    attackable = true,
    hostile = true,
    illusionable = true,
    convinceable = false,
    pushable = false,
    canPushItems = true,
    canPushCreatures = false,
    targetDistance = 4,
    staticAttackChance = 90,
    runHealth = 0,
    canWalkOnPoison = true,
}
monster.defenses = { armor = 5, defense = 10 }
monster.attacks = {
    { name = "melee", interval = 2000, attack = 5, skill = 10 },
    { name = "combat", interval = 2000, chance = 20, range = 7, target = true, type = COMBAT_FIREDAMAGE, minDamage = -20, maxDamage = -45, shootEffect = CONST_ANI_FIRE },
    { name = "combat", interval = 2000, chance = 20, range = 7, target = true, type = COMBAT_ENERGYDAMAGE, minDamage = -15, maxDamage = -45, shootEffect = CONST_ANI_ENERGY },
    { name = "combat", interval = 2000, chance = 20, range = 7, target = true, type = COMBAT_EARTHDAMAGE, minDamage = -15, maxDamage = -45, shootEffect = CONST_ANI_POISON },
    { name = "combat", interval = 2000, chance = 10, range = 7, target = true, type = COMBAT_PHYSICALDAMAGE, minDamage = -25, maxDamage = -50, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_MORTAREA },
    { name = "combat", interval = 2000, chance = 15, range = 7, target = true, type = COMBAT_LIFEDRAIN, minDamage = -15, maxDamage = -45, effect = CONST_ME_MAGIC_RED },
    { name = "combat", interval = 2000, chance = 15, range = 7, target = true, type = COMBAT_MANADRAIN, minDamage = -10, maxDamage = -35, effect = CONST_ME_MAGIC_RED },
}
monster.elements = {
    { type = COMBAT_EARTHDAMAGE, percent = 100 },
    { type = COMBAT_FIREDAMAGE, percent = -10 },
    { type = COMBAT_ICEDAMAGE, percent = 20 },
}
monster.immunities = { { type = "invisible", condition = true } }
monster.summon = { maxSummons = 6, summons = {
    { name = "Skeleton", chance = 20, interval = 2000, count = 6 },
} }
monster.voices = { interval = 5000, chance = 10,
    { text = "Eye for eye!", yell = false },
    { text = "Here's looking at you!", yell = false },
    { text = "Let me take a look at you!", yell = false },
    { text = "You've got the look!", yell = false },
}
monster.loot = {
    { id = 3031, chance = 99400, maxCount = 48 },
    { id = 3265, chance = 3950 },
    { id = 3282, chance = 7020 },
    { id = 3285, chance = 9060 },
    { id = 3409, chance = 3980 },
    { id = 3059, chance = 4990 },
    { id = 2853, chance = 100000, child = { { id = 11512, chance = 5060 }, { id = 3065, chance = 510 }, { id = 5898, chance = 1010 }, { id = 268, chance = 300 }, { id = 3418, chance = 110 } } },
}

monsterType:register(monster)

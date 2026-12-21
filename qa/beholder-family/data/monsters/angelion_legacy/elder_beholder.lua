-- Port del datapack Angelion original a TFS 1.8/8.60.
local monsterType = Game.createMonsterType("Elder Beholder")
local monster = {}

monster.name = "Elder Beholder"
monster.description = "a elder beholder"
monster.experience = 280
monster.health = 500
monster.maxHealth = 500
monster.race = "blood"
monster.manaCost = 0
monster.speed = 85
monster.corpse = 6037
monster.outfit = { lookType = 108 }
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
monster.defenses = { armor = 13, defense = 26 }
monster.attacks = {
    { name = "melee", interval = 2000, attack = 55, skill = 10 },
    { name = "combat", interval = 2000, chance = 15, range = 7, target = true, type = COMBAT_LIFEDRAIN, minDamage = -40, maxDamage = -85, effect = CONST_ME_MAGIC_RED },
    { name = "combat", interval = 2000, chance = 15, range = 7, target = true, type = COMBAT_MANADRAIN, minDamage = -15, maxDamage = -40, effect = CONST_ME_MAGIC_RED },
    { name = "speed", interval = 2000, chance = 20, range = 7, target = true, speedChange = -600, duration = 20000, effect = CONST_ME_MAGIC_RED },
    { name = "combat", interval = 2000, chance = 20, range = 7, target = true, type = COMBAT_FIREDAMAGE, minDamage = -40, maxDamage = -80, shootEffect = CONST_ANI_FIRE },
    { name = "combat", interval = 2000, chance = 20, range = 7, target = true, type = COMBAT_ENERGYDAMAGE, minDamage = -20, maxDamage = -60, shootEffect = CONST_ANI_ENERGY },
    { name = "combat", interval = 2000, chance = 10, range = 7, target = true, type = COMBAT_PHYSICALDAMAGE, minDamage = -30, maxDamage = -90, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_MORTAREA },
    { name = "combat", interval = 2000, chance = 20, range = 7, target = true, type = COMBAT_EARTHDAMAGE, minDamage = -10, maxDamage = -70, shootEffect = CONST_ANI_POISON },
}
monster.elements = {
    { type = COMBAT_DEATHDAMAGE, percent = 30 },
    { type = COMBAT_EARTHDAMAGE, percent = 100 },
    { type = COMBAT_ENERGYDAMAGE, percent = 20 },
    { type = COMBAT_FIREDAMAGE, percent = -10 },
    { type = COMBAT_ICEDAMAGE, percent = 30 },
    { type = COMBAT_LIFEDRAIN, percent = 100 },
}
monster.immunities = { { type = "invisible", condition = true } }
monster.summon = { maxSummons = 6, summons = {
    { name = "Gazer", chance = 20, interval = 2000, count = 6 },
    { name = "Crypt Shambler", chance = 20, interval = 2000, count = 6 },
} }
monster.voices = { interval = 5000, chance = 10,
    { text = "Let me take a look at you!", yell = false },
    { text = "Inferior creatures, bow before my power!", yell = false },
    { text = "659978 54764!", yell = false },
    { text = "652768764!", yell = false },
}
monster.loot = {
    { id = 3031, chance = 99290, maxCount = 90 },
    { id = 3409, chance = 2040 },
    { id = 7364, chance = 8780, maxCount = 4 },
    { id = 10276, chance = 20050 },
    { id = 11512, chance = 9720 },
    { id = 3059, chance = 1030 },
    { id = 3265, chance = 2980 },
    { id = 2853, chance = 100000, child = { { id = 10280, chance = 460 }, { id = 5898, chance = 1930 }, { id = 237, chance = 830 }, { id = 3408, chance = 90 }, { id = 3418, chance = 90 } } },
}

monsterType:register(monster)

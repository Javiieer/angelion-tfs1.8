-- Angelion / Giorox, data/monster/Animals/hand.xml. IDs are ClientIDs.
local mType = Game.createMonsterType("Hand")
mType:register({
    name = "Hand", description = "a hand", race = "blood",
    experience = 1000000, health = 5, maxHealth = 5,
    speed = 67, -- luaMonsterTypeBaseSpeed doubles this to 134.
    manaCost = 200, corpse = 5964, outfit = { lookType = 21 },
    changeTarget = { interval = 2000, chance = 0 },
    strategiesTarget = { nearest = 100 },
    flags = {
        summonable = true, attackable = true, hostile = true, illusionable = true,
        convinceable = true, pushable = true, canPushItems = false, canPushCreatures = false,
        targetDistance = 1, staticAttackChance = 90, runHealth = 5,
    },
    attacks = { { name = "melee", interval = 2000, chance = 100, skill = 6, attack = 10 } },
    defenses = { armor = 1, defense = 2 },
    elements = {
        { type = COMBAT_EARTHDAMAGE, percent = 25 }, { type = COMBAT_HOLYDAMAGE, percent = 10 },
        { type = COMBAT_ICEDAMAGE, percent = -10 }, { type = COMBAT_DEATHDAMAGE, percent = -10 },
    },
    voices = { interval = 5000, chance = 10, { text = "Meep!", yell = false } },
    loot = {
        { id = 3043, chance = 40725, maxCount = 1 },
        { id = 3043, chance = 44400, maxCount = 100 },
    },
})

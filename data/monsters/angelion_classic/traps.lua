-- Angelion / Giorox, data/monster/Traps. Do not use the unrelated fire caster Lavahole.
local function registerTrap(name, look, attackable, attacks, summons, loot)
    local mType = Game.createMonsterType(name)
    mType:register({
        name = name, description = "a " .. name, race = "undead",
        experience = 0, health = 9950, maxHealth = 9950,
        speed = 0, manaCost = 0, corpse = 0, outfit = { lookTypeEx = look },
        changeTarget = { interval = attackable and 5000 or 2000, chance = attackable and 20 or 0 },
        strategiesTarget = { nearest = 100 },
        flags = {
            summonable = false, attackable = attackable, hostile = true, illusionable = false,
            convinceable = false, pushable = false, canPushItems = false, canPushCreatures = true,
            targetDistance = 1, staticAttackChance = attackable and 90 or 100, runHealth = 100,
            healthHidden = true,
        },
        attacks = attacks, summon = summons, loot = loot,
        defenses = { armor = 1, defense = 1 },
        elements = {
            { type = COMBAT_PHYSICALDAMAGE, percent = 100 }, { type = COMBAT_ENERGYDAMAGE, percent = 100 },
            { type = COMBAT_FIREDAMAGE, percent = 100 }, { type = COMBAT_EARTHDAMAGE, percent = 100 },
            { type = COMBAT_ICEDAMAGE, percent = 100 }, { type = COMBAT_HOLYDAMAGE, percent = 100 },
            { type = COMBAT_DEATHDAMAGE, percent = 100 }, { type = COMBAT_LIFEDRAIN, percent = 100 },
            { type = COMBAT_MANADRAIN, percent = 100 },
        },
        immunities = {
            { type = "paralyze", condition = true }, { type = "drunk", condition = true },
            { type = "outfit", condition = true }, { type = "invisible", condition = true },
        },
    })
end

registerTrap("lava hole", 391, true, {}, {
    maxSummons = 2, summons = { { name = "Deathspawn", interval = 1500, chance = 10, count = 1 } },
}, { { id = 3031, maxCount = 20, chance = 100000 } })

registerTrap("paralyzethrower", 2190, false, {
    { name = "combat", type = COMBAT_MANADRAIN, interval = 2000, chance = 100,
      radius = 4, target = false, minDamage = -60, maxDamage = -230, effect = CONST_ME_POFF },
    -- The original Paralyze rune uses a -0.9 speed formula for 20 seconds.
    { name = "speed", interval = 2000, chance = 40, speedChange = -900,
      duration = 20000, target = true, effect = CONST_ME_MAGIC_RED },
}, nil, {})

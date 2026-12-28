# Equipo y campos de Angelion en TFS 1.8

Cada fila representa un evento de movements.xml. Los dos identificadores corresponden al servidor original y al catálogo 8.60. El cotejo es estático. Véanse los [alcances y pendientes](CAMBIOS-R3.md).

| Evento | ServerID | ClientID | Objeto | Ranura original | Estado | Detalle | Referencia |
|---|---:|---:|---|---|---|---|---|
| Equip | 10309 | 9392 | claw of 'The Noxious Spawn' | ring | Equipo nativo | Ranura ring, nivel 100 | data/items/items.xml |
| DeEquip | 10309 | 9392 | claw of 'The Noxious Spawn' | ring | Equipo nativo | Ranura ring, nivel 100 | data/items/items.xml |
| DeEquip | 10310 | 9393 | claw of 'The Noxious Spawn' | ring | Tras transformación | Se desequipa la forma 9392. La forma 9393 tiene onEquip propio. | data/items/items.xml |
| Equip | 10311 | 9394 | claw of 'The Noxious Spawn' | ammo | Conflicto nativo | Ranura del motor ring | Pendiente |
| DeEquip | 10311 | 9394 | claw of 'The Noxious Spawn' | ammo | Conflicto nativo | Ranura del motor ring | Pendiente |
| StepIn | 1423 | 1998 | campfire |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1423 | 1998 | campfire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1424 | 1999 | campfire |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1424 | 1999 | campfire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1425 | 2000 | campfire |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1425 | 2000 | campfire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1489 | 2120 | fire field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1489 | 2120 | fire field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1490 | 105 | poison field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1490 | 105 | poison field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1491 | 2122 | energy field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1491 | 2122 | energy field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1494 | 2125 | fire field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1494 | 2125 | fire field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1495 | 2126 | energy field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1495 | 2126 | energy field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1496 | 2121 | poison field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1496 | 2121 | poison field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1497 | 2128 | magic wall |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1497 | 2128 | magic wall |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1498 | 2129 | magic wall |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1498 | 2129 | magic wall |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1499 | 2130 | rush wood |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1499 | 2130 | rush wood |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1500 | 2131 | fire field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1500 | 2131 | fire field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1501 | 2132 | fire field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1501 | 2132 | fire field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1502 | 2133 | fire field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1502 | 2133 | fire field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1503 | 2134 | poison gas |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1503 | 2134 | poison gas |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1504 | 2135 | energy field |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1504 | 2135 | energy field |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1505 | 2136 | smoke |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1505 | 2136 | smoke |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1506 | 2137 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1506 | 2137 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1507 | 2138 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 1507 | 2138 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 1508 | 2140 | ashes |  | Campo enlazado | StepInField. Los muros sin daño conservan sus atributos nativos. | scripts/angelion/fields.lua |
| AddItem | 1508 | 2140 | ashes |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 7359 | 7359 | flame of life |  | Conflicto nativo | El catálogo no declara un campo mágico | Pendiente |
| AddItem | 7359 | 7359 | flame of life |  | Conflicto nativo | El catálogo no declara un campo mágico | Pendiente |
| StepIn | 7360 | 7360 | flame of life |  | Conflicto nativo | El catálogo no declara un campo mágico | Pendiente |
| AddItem | 7360 | 7360 | flame of life |  | Conflicto nativo | El catálogo no declara un campo mágico | Pendiente |
| StepIn | 7465 | 7465 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7466 | 7466 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7467 | 7467 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7468 | 7468 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7469 | 7469 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7470 | 7470 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7471 | 7471 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7472 | 7472 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| StepIn | 7473 | 7473 | searing fire |  | Campo nativo | StepInField | data/items/items.xml |
| AddItem | 7465 | 7465 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7466 | 7466 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7467 | 7467 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7468 | 7468 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7469 | 7469 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7470 | 7470 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7471 | 7471 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7472 | 7472 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| AddItem | 7473 | 7473 | searing fire |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 11095 | 10181 | magic wall |  | Campo enlazado | StepInField. Los muros sin daño conservan sus atributos nativos. | scripts/angelion/fields.lua |
| AddItem | 11095 | 10181 | magic wall |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| StepIn | 11096 | 10182 | rush wood |  | Campo enlazado | StepInField. Los muros sin daño conservan sus atributos nativos. | scripts/angelion/fields.lua |
| AddItem | 11096 | 10182 | rush wood |  | Creación por combate | Solo al crearlo por combate. Falta cotejar creaciones por otras vías. | src/combat.cpp |
| Equip | 2195 | 3079 | boots of haste | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| DeEquip | 2195 | 3079 | boots of haste | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| Equip | 2640 | 3549 | pair of soft boots | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| DeEquip | 2640 | 3549 | pair of soft boots | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| Equip | 6132 | 6529 | pair of soft boots | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| DeEquip | 6132 | 6529 | pair of soft boots | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| Equip | 7457 | 7457 | fur boots | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| DeEquip | 7457 | 7457 | fur boots | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| Equip | 7886 | 813 | terra boots | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| DeEquip | 7886 | 813 | terra boots | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| Equip | 7892 | 819 | glacier shoes | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| DeEquip | 7892 | 819 | glacier shoes | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| Equip | 7891 | 818 | magma boots | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| DeEquip | 7891 | 818 | magma boots | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| Equip | 7893 | 820 | lightning boots | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| DeEquip | 7893 | 820 | lightning boots | feet | Equipo nativo | Ranura feet, nivel 35 | data/items/items.xml |
| Equip | 9932 | 9018 | firewalker boots | feet | Equipo nativo | Ranura feet, nivel 130 | data/items/items.xml |
| DeEquip | 9932 | 9018 | firewalker boots | feet | Equipo nativo | Ranura feet, nivel 130 | data/items/items.xml |
| Equip | 9933 | 9019 | firewalker boots | feet | Equipo nativo | Ranura feet, nivel 130 | data/items/items.xml |
| DeEquip | 9933 | 9019 | firewalker boots | feet | Equipo nativo | Ranura feet, nivel 130 | data/items/items.xml |
| Equip | 11114 | 10201 | dragon scale boots | feet | Equipo nativo | Ranura feet, nivel 70 | data/items/items.xml |
| DeEquip | 11114 | 10201 | dragon scale boots | feet | Equipo nativo | Ranura feet, nivel 70 | data/items/items.xml |
| Equip | 11234 | 10323 | guardian boots | feet | Equipo nativo | Ranura feet, nivel 70 | data/items/items.xml |
| DeEquip | 11234 | 10323 | guardian boots | feet | Equipo nativo | Ranura feet, nivel 70 | data/items/items.xml |
| Equip | 11297 | 10386 | Zaoan shoes | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| DeEquip | 11297 | 10386 | Zaoan shoes | feet | Equipo nativo | Ranura feet, nivel 0 | data/items/items.xml |
| Equip | 2161 | 3045 | strange talisman | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2161 | 3045 | strange talisman | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2170 | 3054 | silver amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2170 | 3054 | silver amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2172 | 3056 | bronze amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2172 | 3056 | bronze amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2197 | 3081 | stone skin amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2197 | 3081 | stone skin amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2198 | 3082 | elven amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2198 | 3082 | elven amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2199 | 3083 | garlic necklace | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2199 | 3083 | garlic necklace | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2200 | 3084 | protection amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2200 | 3084 | protection amulet | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2201 | 3085 | dragon necklace | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2201 | 3085 | dragon necklace | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2173 | 3057 | amulet of loss | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 2173 | 3057 | amulet of loss | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 7887 | 814 | terra amulet | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| DeEquip | 7887 | 814 | terra amulet | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| Equip | 7888 | 815 | glacier amulet | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| DeEquip | 7888 | 815 | glacier amulet | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| Equip | 7889 | 816 | lightning pendant | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| DeEquip | 7889 | 816 | lightning pendant | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| Equip | 7890 | 817 | magma amulet | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| DeEquip | 7890 | 817 | magma amulet | necklace | Equipo nativo | Ranura necklace, nivel 60 | data/items/items.xml |
| Equip | 10218 | 9301 | bonfire amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| Equip | 10219 | 9302 | sacred tree amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| Equip | 10220 | 9303 | leviathan's amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| Equip | 10221 | 9304 | shockwave amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| DeEquip | 10218 | 9301 | bonfire amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| DeEquip | 10219 | 9302 | sacred tree amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| DeEquip | 10220 | 9303 | leviathan's amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| DeEquip | 10221 | 9304 | shockwave amulet | necklace | Equipo nativo | Ranura necklace, nivel 80 | data/items/items.xml |
| Equip | 11368 | 10457 | beetle necklace | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| DeEquip | 11368 | 10457 | beetle necklace | necklace | Equipo nativo | Ranura necklace, nivel 0 | data/items/items.xml |
| Equip | 2164 | 3048 | might ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2164 | 3048 | might ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2165 | 3049 | stealth ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2202 | 3086 | stealth ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2202 | 3086 | stealth ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2166 | 3050 | power ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2203 | 3087 | power ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2203 | 3087 | power ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2167 | 3051 | energy ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2204 | 3088 | energy ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2204 | 3088 | energy ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2168 | 3052 | life ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2205 | 3089 | life ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2205 | 3089 | life ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2169 | 3053 | time ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2206 | 3090 | time ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2206 | 3090 | time ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2207 | 3091 | sword ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2210 | 3094 | sword ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2210 | 3094 | sword ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2208 | 3092 | axe ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2211 | 3095 | axe ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2211 | 3095 | axe ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2209 | 3093 | club ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2212 | 3096 | club ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2212 | 3096 | club ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2213 | 3097 | dwarven ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2215 | 3099 | dwarven ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2215 | 3099 | dwarven ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2214 | 3098 | ring of healing | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2216 | 3100 | ring of healing | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 2216 | 3100 | ring of healing | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 6300 | 6299 | death ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 6301 | 6300 | death ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| DeEquip | 6301 | 6300 | death ring | ring | Equipo nativo | Ranura ring, nivel 0 | data/items/items.xml |
| Equip | 2323 | 3210 | hat of the mad | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 2323 | 3210 | hat of the mad | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 2343 | 3230 | full helmet of the ancients | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 2343 | 3230 | full helmet of the ancients | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 2474 | 3368 | winged helmet | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 2474 | 3368 | winged helmet | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 2502 | 3396 | dwarven helmet | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 2502 | 3396 | dwarven helmet | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 5461 | 5460 | helmet of the deep | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 5461 | 5460 | helmet of the deep | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 7459 | 7459 | pair of earmuffs | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 7459 | 7459 | pair of earmuffs | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 7900 | 827 | magma monocle | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 7900 | 827 | magma monocle | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 7901 | 828 | lightning headband | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 7901 | 828 | lightning headband | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 7902 | 829 | glacier mask | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 7902 | 829 | glacier mask | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 7903 | 830 | terra hood | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 7903 | 830 | terra hood | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 8820 | 7992 | mage hat | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 8820 | 7992 | mage hat | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 9778 | 8864 | yalahari mask | head | Equipo nativo | Ranura head, nivel 80 | data/items/items.xml |
| DeEquip | 9778 | 8864 | yalahari mask | head | Equipo nativo | Ranura head, nivel 80 | data/items/items.xml |
| Equip | 10016 | 9103 | batwing hat | head | Equipo nativo | Ranura head, nivel 50 | data/items/items.xml |
| DeEquip | 10016 | 9103 | batwing hat | head | Equipo nativo | Ranura head, nivel 50 | data/items/items.xml |
| Equip | 10569 | 9653 | witch hat | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 10569 | 9653 | witch hat | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 11296 | 10385 | Zaoan helmet | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 11296 | 10385 | Zaoan helmet | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 11362 | 10451 | jade hat | head | Equipo nativo | Ranura head, nivel 60 | data/items/items.xml |
| DeEquip | 11362 | 10451 | jade hat | head | Equipo nativo | Ranura head, nivel 60 | data/items/items.xml |
| Equip | 2472 | 3366 | magic plate armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2472 | 3366 | magic plate armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 2487 | 3381 | crown armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2487 | 3381 | crown armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 2492 | 3386 | dragon scale mail | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2492 | 3386 | dragon scale mail | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 2466 | 3360 | golden armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2466 | 3360 | golden armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 2476 | 3370 | knight armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2476 | 3370 | knight armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 2500 | 3394 | amazon armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 2500 | 3394 | amazon armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 2503 | 3397 | dwarven armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2503 | 3397 | dwarven armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 2660 | 3571 | ranger's cloak | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 2660 | 3571 | ranger's cloak | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 7884 | 811 | terra mantle | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| DeEquip | 7884 | 811 | terra mantle | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| Equip | 7897 | 824 | glacier robe | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| DeEquip | 7897 | 824 | glacier robe | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| Equip | 7898 | 825 | lightning robe | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| DeEquip | 7898 | 825 | lightning robe | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| Equip | 7899 | 826 | magma coat | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| DeEquip | 7899 | 826 | magma coat | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| Equip | 8819 | 7991 | magician's robe | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 8819 | 7991 | magician's robe | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 8821 | 7993 | witchhunter's coat | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| DeEquip | 8821 | 7993 | witchhunter's coat | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| Equip | 8865 | 8037 | dark lord's cape | armor | Equipo nativo | Ranura armor, nivel 65 | data/items/items.xml |
| DeEquip | 8865 | 8037 | dark lord's cape | armor | Equipo nativo | Ranura armor, nivel 65 | data/items/items.xml |
| Equip | 8866 | 8038 | robe of the ice queen | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8866 | 8038 | robe of the ice queen | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8867 | 8039 | dragon robe | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8867 | 8039 | dragon robe | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8868 | 8040 | velvet mantle | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8868 | 8040 | velvet mantle | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8869 | 8041 | greenwood coat | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8869 | 8041 | greenwood coat | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8870 | 8042 | spirit cloak | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 8870 | 8042 | spirit cloak | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 8871 | 8043 | focus cape | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 8871 | 8043 | focus cape | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 8872 | 8044 | belted cape | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 8872 | 8044 | belted cape | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 8877 | 8049 | lavos armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 8877 | 8049 | lavos armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 8878 | 8050 | crystalline armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 8878 | 8050 | crystalline armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 8879 | 8051 | voltage armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 8879 | 8051 | voltage armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 8880 | 8052 | swamplair armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 8880 | 8052 | swamplair armor | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 8881 | 8053 | fireborn giant armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 8881 | 8053 | fireborn giant armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 8882 | 8054 | earthborn titan armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 8882 | 8054 | earthborn titan armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 8883 | 8055 | windborn colossus armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 8883 | 8055 | windborn colossus armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 8884 | 8056 | oceanborn leviathan armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 8884 | 8056 | oceanborn leviathan armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 8885 | 8057 | divine plate | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8885 | 8057 | divine plate | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8886 | 8058 | molten plate | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8886 | 8058 | molten plate | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8887 | 8059 | frozen plate | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| DeEquip | 8887 | 8059 | frozen plate | armor | Equipo nativo | Ranura armor, nivel 75 | data/items/items.xml |
| Equip | 8888 | 8060 | master archer's armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 8888 | 8060 | master archer's armor | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 8889 | 8061 | skullcracker armor | armor | Equipo nativo | Ranura armor, nivel 85 | data/items/items.xml |
| DeEquip | 8889 | 8061 | skullcracker armor | armor | Equipo nativo | Ranura armor, nivel 85 | data/items/items.xml |
| Equip | 8890 | 8062 | robe of the underworld | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 8890 | 8062 | robe of the underworld | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 8891 | 8063 | paladin armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 8891 | 8063 | paladin armor | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 8892 | 8064 | ethno coat | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| DeEquip | 8892 | 8064 | ethno coat | armor | Equipo nativo | Ranura armor, nivel 0 | data/items/items.xml |
| Equip | 9776 | 8862 | yalahari armor | armor | Equipo nativo | Ranura armor, nivel 80 | data/items/items.xml |
| DeEquip | 9776 | 8862 | yalahari armor | armor | Equipo nativo | Ranura armor, nivel 80 | data/items/items.xml |
| Equip | 11295 | 10384 | Zaoan armor | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| DeEquip | 11295 | 10384 | Zaoan armor | armor | Equipo nativo | Ranura armor, nivel 50 | data/items/items.xml |
| Equip | 11349 | 10438 | spellweaver's robe | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 11349 | 10438 | spellweaver's robe | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 11350 | 10439 | Zaoan robe | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| DeEquip | 11350 | 10439 | Zaoan robe | armor | Equipo nativo | Ranura armor, nivel 60 | data/items/items.xml |
| Equip | 2477 | 3371 | knight legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| DeEquip | 2477 | 3371 | knight legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| Equip | 2488 | 3382 | crown legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| DeEquip | 2488 | 3382 | crown legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| Equip | 2470 | 3364 | golden legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| DeEquip | 2470 | 3364 | golden legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| Equip | 2504 | 3398 | dwarven legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| DeEquip | 2504 | 3398 | dwarven legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| Equip | 7885 | 812 | terra legs | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| DeEquip | 7885 | 812 | terra legs | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| Equip | 7894 | 821 | magma legs | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| DeEquip | 7894 | 821 | magma legs | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| Equip | 7895 | 822 | lightning legs | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| DeEquip | 7895 | 822 | lightning legs | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| Equip | 7896 | 823 | glacier kilt | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| DeEquip | 7896 | 823 | glacier kilt | legs | Equipo nativo | Ranura legs, nivel 40 | data/items/items.xml |
| Equip | 9777 | 8863 | yalahari leg piece | legs | Equipo nativo | Ranura legs, nivel 80 | data/items/items.xml |
| DeEquip | 9777 | 8863 | yalahari leg piece | legs | Equipo nativo | Ranura legs, nivel 80 | data/items/items.xml |
| Equip | 11298 | 10387 | Zaoan legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| DeEquip | 11298 | 10387 | Zaoan legs | legs | Equipo nativo | Ranura legs, nivel 0 | data/items/items.xml |
| Equip | 8905 | 8077 | rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| Equip | 8906 | 8078 | fiery rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| Equip | 8907 | 8079 | icy rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| Equip | 8908 | 8080 | sparking rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| Equip | 8909 | 8081 | terran rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| DeEquip | 8905 | 8077 | rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| DeEquip | 8906 | 8078 | fiery rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| DeEquip | 8907 | 8079 | icy rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| DeEquip | 8908 | 8080 | sparking rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| DeEquip | 8909 | 8081 | terran rainbow shield | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| Equip | 8900 | 8072 | spellbook of enlightenment | shield | Equipo nativo | Ranura shield, nivel 30 | data/items/items.xml |
| DeEquip | 8900 | 8072 | spellbook of enlightenment | shield | Equipo nativo | Ranura shield, nivel 30 | data/items/items.xml |
| Equip | 8901 | 8073 | spellbook of warding | shield | Equipo nativo | Ranura shield, nivel 40 | data/items/items.xml |
| DeEquip | 8901 | 8073 | spellbook of warding | shield | Equipo nativo | Ranura shield, nivel 40 | data/items/items.xml |
| Equip | 8902 | 8074 | spellbook of mind control | shield | Equipo nativo | Ranura shield, nivel 50 | data/items/items.xml |
| DeEquip | 8902 | 8074 | spellbook of mind control | shield | Equipo nativo | Ranura shield, nivel 50 | data/items/items.xml |
| Equip | 8903 | 8075 | spellbook of lost souls | shield | Equipo nativo | Ranura shield, nivel 60 | data/items/items.xml |
| DeEquip | 8903 | 8075 | spellbook of lost souls | shield | Equipo nativo | Ranura shield, nivel 60 | data/items/items.xml |
| Equip | 8904 | 8076 | spellscroll of prophecies | shield | Equipo nativo | Ranura shield, nivel 70 | data/items/items.xml |
| DeEquip | 8904 | 8076 | spellscroll of prophecies | shield | Equipo nativo | Ranura shield, nivel 70 | data/items/items.xml |
| Equip | 8918 | 8090 | spellbook of dark mysteries | shield | Equipo nativo | Ranura shield, nivel 80 | data/items/items.xml |
| DeEquip | 8918 | 8090 | spellbook of dark mysteries | shield | Equipo nativo | Ranura shield, nivel 80 | data/items/items.xml |
| Equip | 9956 | 9042 | magical torch | pickupable | Conflicto nativo | Sin evento nativo para esta ranura | Pendiente |
| DeEquip | 9956 | 9042 | magical torch | pickupable | Conflicto nativo | Sin evento nativo para esta ranura | Pendiente |
| Equip | 12591 | 11674 | cobra crown | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| DeEquip | 12591 | 11674 | cobra crown | head | Equipo nativo | Ranura head, nivel 0 | data/items/items.xml |
| Equip | 12606 | 11689 | elite draken helmet | head | Equipo nativo | Ranura head, nivel 100 | data/items/items.xml |
| DeEquip | 12606 | 11689 | elite draken helmet | head | Equipo nativo | Ranura head, nivel 100 | data/items/items.xml |
| Equip | 12604 | 11687 | royal scale robe | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 12604 | 11687 | royal scale robe | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 12603 | 11686 | royal draken mail | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 12603 | 11686 | royal draken mail | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 12608 | 11691 | snake god's wristguard | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| DeEquip | 12608 | 11691 | snake god's wristguard | shield | Equipo nativo | Ranura shield, nivel 100 | data/items/items.xml |
| Equip | 12605 | 11688 | shield of corruption | shield | Equipo nativo | Ranura shield, nivel 80 | data/items/items.xml |
| DeEquip | 12605 | 11688 | shield of corruption | shield | Equipo nativo | Ranura shield, nivel 80 | data/items/items.xml |
| Equip | 12568 | 11651 | elite draken mail | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| DeEquip | 12568 | 11651 | elite draken mail | armor | Equipo nativo | Ranura armor, nivel 100 | data/items/items.xml |
| Equip | 12621 | 11705 | closed door | feet | Conflicto nativo | Sin evento nativo para esta ranura | Pendiente |
| DeEquip | 12621 | 11705 | closed door | feet | Conflicto nativo | Sin evento nativo para esta ranura | Pendiente |

-- QA-only native RevScript port for the pinned Angelion 8.60 map.
-- Derived from Giorox/AngelionOT-Repo (GPL v3); see repository attribution.
-- Do not place in data/scripts unless the converted map and native registry were verified.
-- One full inventory grant or no grant; no ground-drop fallback.
local function reward(uid, cid, x, y, z, storage, prize, count, success, empty)
    local evt = Action()
    function evt.onUse(player, item, fromPosition, target, toPosition, isHotkey)
        if not item or item:getUniqueId() ~= uid or item:getId() ~= cid then
            return false
        end
        local here = item:getPosition()
        if here.x ~= x or here.y ~= y or here.z ~= z then
            return false
        end
        if player:getStorageValue(storage) ~= -1 then
            player:sendTextMessage(MESSAGE_INFO_DESCR, empty)
            return true
        end
        if not player:addItemExact(prize, count) then
            player:sendCancelMessage("You do not have enough room or capacity.")
            return true
        end
        player:setStorageValue(storage, 1)
        player:sendTextMessage(MESSAGE_INFO_DESCR, success)
        return true
    end
    evt:uid(uid)
    assert(evt:register(), "Angelion stage: duplicate or invalid UID " .. uid)
end

-- other/ghostship.lua 6181840864af1b508a5f769d74d7932d3ec50ba9b94e60181eb0fb363d8702ab
reward(1555, 2474, 33282, 32214, 7, 1554, 3357, 1, "You have found a plate armor.", "The wooden coffin is empty.")
-- quests/doublet.lua d0685c93e1254731e914686df89ef36fae22f98ce01902d2511db5f76f47b6d6
reward(4506, 467, 32084, 32181, 8, 2001, 3379, 1, "You have found a doublet.", "The board is empty.")
-- quests/SmallAxe_SkeletonRook.lua c3b60ba3a097790039fd3dac1873a0c7546cf786715c44a06782d493115f4c62
reward(13200, 2474, 31984, 32246, 10, 13200, 3462, 1, "You have found a small axe.", "The coffin is empty.")
-- quests/fire_axe.lua bbf1aa79d96880a1e41427b64baa9ac29441513c8dd99a1cc126ec74d8b16160
reward(14260, 4024, 33084, 31651, 12, 14260, 3320, 1, "You have found a fire axe.", "The pile of bones is empty.")
-- Island of Destiny/knight/brassarmor.lua 0a44ee4a8c1a02ffb4726efea3ba12e9fb983263f3dc80304f0f115a2cd288c7
reward(61900, 2472, 32078, 31976, 8, 61900, 3359, 1, "You have found a brass armor.", "The chest is empty.")
-- Island of Destiny/knight/brasslegs.lua e8184b6f64e8e8aecd612c8b2e64a6f62a891a1fbaa047e1b03ef03c31507ccf
reward(61901, 2472, 32079, 31976, 8, 61901, 3372, 1, "You have found a brass legs.", "The chest is empty.")
-- Island of Destiny/knight/steelshield.lua 39775d4d991ec3ae4a9f1ec4466b4a6619e253e438390442d298f2ca012a3723
reward(61902, 2472, 32091, 31976, 8, 61902, 3409, 1, "You have found a steel shield.", "The chest is empty.")
-- Island of Destiny/knight/soldierhelmet.lua 17c92813af60f4504c1c9aa592f1f055efb21a1f1e86884ebb4c34e4f0bb4e8b
reward(61903, 2472, 32092, 31976, 8, 61903, 3375, 1, "You have found a soldier helmet.", "The chest is empty.")
-- Island of Destiny/paladin/rangercloak.lua 9e186bfe03627c1ace2cc4ac23e348df963cc57ea375e1232c68f7db67c39a5b
reward(61907, 2472, 32110, 31976, 8, 61907, 3571, 1, "You have found a ranger's cloak.", "The chest is empty.")
-- Island of Destiny/paladin/rangerlegs.lua d9e638b7bf9ad1896969e3fd460d823f2e12266ab1f23d728108512aa91304fe
reward(61908, 2472, 32112, 31976, 8, 61908, 8095, 1, "You have found a ranger legs.", "The chest is empty.")
-- Island of Destiny/paladin/weapon.lua c089951c40f57328cbfc0866535126685db59bf469a1e08b68149af58f0b496b
reward(61909, 2472, 32111, 31977, 8, 61909, 3350, 1, "You have found a Bow.", "The chest is empty.")
-- Island of Destiny/paladin/arrow.lua 6abefaf827fbc355b038731535529e766aa6d7178ea74662b2ad410fe2ae0cb1
reward(61910, 2481, 32105, 31978, 8, 61910, 3447, 100, "You have found a Arrow.", "The chest is empty.")
-- Island of Destiny/sorcerer/magehat.lua 11b5af25c48c058d76b15e9d013bf6dbb62666c89bf3ed5de4d9462bdeb5c680
reward(61911, 2472, 32083, 32012, 8, 61911, 7992, 1, "You have found a Mage Hat.", "The chest is empty.")
-- Island of Destiny/sorcerer/magicianrobe.lua febd8e9a50a1359e5bb34670f06218bcb72a8394f5b957b38c393cfc056ff454
reward(61912, 2472, 32087, 32012, 8, 61912, 7991, 1, "You have found a magician's robe.", "The chest is empty.")
-- Island of Destiny/sorcerer/spellbook.lua bc9289baa6bb1c3e20a620a1d059ac266ebf0ebbd57d4ae1e7e81e7d77fe2715
reward(61913, 2472, 32081, 32007, 8, 61913, 648, 1, "You have found a spell book.", "The chest is empty.")
-- Island of Destiny/sorcerer/weapon.lua a1580b5e369ffec4ef3c67ea0c3209749be36222f732f2062f6093180eb277c2
reward(61914, 2472, 32089, 32007, 8, 61914, 3074, 1, "You have found a wand of vortex.", "The chest is empty.")
-- Island of Destiny/druid/magehat.lua 390aa111e0a8c5dc2a6c4cea2a1be7e3064fa0dd3e66d3a7cc6a9fde4ec12e34
reward(61915, 2472, 32114, 32008, 8, 61915, 7992, 1, "You have found a Mage Hat.", "The chest is empty.")
-- Island of Destiny/druid/magicianrobe.lua 4fee1bc7640697f240fbac20cc7d04a4a711fcec500af3c3ab9dae9f9e73986d
reward(61916, 2472, 32117, 32008, 8, 61916, 7991, 1, "You have found a magician's robe.", "The chest is empty.")
-- Island of Destiny/druid/spellbook.lua fd05632451c0a285b189c48840e53ed33721a728640d41c33e141ecb94c0fabf
reward(61917, 2482, 32119, 32011, 8, 61917, 648, 1, "You have found a spell book.", "The chest is empty.")
-- Island of Destiny/druid/weapon.lua 410fd707f8d8893b2ae7a6aefd92232bec72b337140ff665f4e2440806ff748c
reward(61918, 2472, 32108, 32007, 8, 61918, 3066, 1, "You have found a snakebit rod.", "The chest is empty.")
-- quests/BananaPalm.lua b67fa3cd1ccf872fd1ba4bdeb0a8b2f1a3023b9b73825e336b2deaff5254b4f8
reward(64114, 2449, 32172, 32169, 7, 61000, 3587, 1, "You have found a banana.", "The Bananapalm is empty.")
-- quests/blood_herb.lua 4cb48bfb99fbcf8d1bf72298bf0b10642f10d9c1c0b5efec3eb015a4a67e3426
reward(65535, 3634, 32769, 31968, 7, 59659, 3734, 1, "You have found a blood herb.", "The dead tree is empty.")

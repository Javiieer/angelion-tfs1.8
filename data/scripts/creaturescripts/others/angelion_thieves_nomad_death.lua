-- The Thieves Guild: Bridge Robbery, Nomad death checkpoint (mission 4, 3 -> 4).
-- Source behavior: opentibiabr/canary 42a9b1adf2202c8a25fa303106edea2004b7f452,
-- data-otservbr-global/scripts/quests/thieves_guild/creaturescripts_nomad_kill.lua
-- and data/libs/functions/party.lua. Use native TFS shared-XP eligibility.
local event = CreatureEvent("AngelionThievesNomadDeath")
function event.onDeath(creature, corpse, lastHitKiller, mostDamageKiller)
    local quest = Storage and Storage.Quest and Storage.Quest.U8_2 and Storage.Quest.U8_2.TheThievesGuildQuest
    if not quest or not creature or not creature:isMonster() or creature:getMaster() or not mostDamageKiller or not mostDamageKiller:isPlayer() then
        return true
    end
    local name = creature:getName():lower()
    if name ~= "nomad" and name ~= "nomad blue" and name ~= "nomad female" then
        return true
    end
    local function grant(player)
        if player and player:isPlayer() and player:getStorageValue(quest.Questline) == 4 and player:getStorageValue(quest.Mission04) == 3 then
            player:setStorageValue(quest.Mission04, 4)
        end
    end
    grant(mostDamageKiller)
    local party = mostDamageKiller:getParty()
    if party and party:isSharedExperienceActive() and party:isSharedExperienceEnabled() then
        grant(party:getLeader())
        for _, member in ipairs(party:getMembers()) do
            grant(member)
        end
    end
    return true
end
event:register()

-- Thieves Guild dwarf disguise kit, item 7865.
-- Source: opentibiabr/canary 42a9b1adf2202c8a25fa303106edea2004b7f452,
-- data-otservbr-global/scripts/quests/the_thieves_guild_quest/actions_dwarf_disguise_kit.lua.
local disguise = Action()
function disguise.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= 7865 or item:getTopParent() ~= player then
        return false
    end
    local condition = Condition(CONDITION_OUTFIT)
    condition:setTicks(5 * 60 * 1000)
    condition:setOutfit({ lookType = 66 })
    -- Only consume the owned kit when the native condition is accepted.
    if player:addCondition(condition) then
        if not item:remove(1) then
            player:removeCondition(CONDITION_OUTFIT)
        end
    end
    return true
end
disguise:id(7865)
disguise:register()

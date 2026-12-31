-- The original donor's fluid-belt look pair is sex-specific: male 133,
-- female 138. Both historical dialogue aliases award that same addon bit,
-- but their original receipt keys remain independent.
local function grantFluidBelt(cid, receipt, success)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() or not player:isPremium() then return false end
    local look = player:getSex() == 1 and 133 or 138
    if player:getStorageValue(receipt) ~= -1 or player:hasOutfit(133, 1) or player:hasOutfit(138, 1) then
        npcHandler:say(already, cid)
        return false
    end
    if not player:canWearOutfit(look, 0) then return false end
    local before = player:getItemCount(5958)
    if before < 1 then npcHandler:say(noitems, cid); return false end
    if not player:removeItem(5958, 1) or player:getItemCount(5958) ~= before - 1 then
        local deficit = before - player:getItemCount(5958)
        if deficit > 0 then assert(player:addItemExact(5958, deficit), 'Sandra fluid belt: ticket refund failed') end
        return false
    end
    player:addOutfitAddon(look, 1)
    if not player:hasOutfit(look, 1) then
        assert(player:addItemExact(5958, 1), 'Sandra fluid belt: ticket refund failed')
        return false
    end
    player:setStorageValue(receipt, 1)
    npcHandler:say(success, cid)
    doSendMagicEffect(getCreaturePosition(cid), 13)
    return true
end

function MageFirst(cid, message, keywords, parameters, node)
    return grantFluidBelt(cid, fmage, 'Ah, right! The mage fluid belt! Here you go.')
end

function SummonerFirst(cid, message, keywords, parameters, node)
    return grantFluidBelt(cid, fsummoner, 'Ah, right! The summoner fluid belt! Here you go.')
end

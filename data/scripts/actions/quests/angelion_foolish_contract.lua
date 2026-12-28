-- What a Foolish Quest, mission 9. Gameplay reference: OpenTibiaBR Canary
-- action_contract.lua, 337610965a5b3466dd99f3bb1507b9ad04731607 (GPL-2.0).
-- Use the existing Crystal quest storage and 8.60 ClientID-keyed item catalog.
local signContract = Action()

function signContract.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not target or not target:isItem() or target:getId() ~= 129 then
        return false
    end
    if item:getTopParent() ~= player or target:getTopParent() ~= player then
        return false
    end

    local quest = Storage and Storage.Quest and Storage.Quest.U8_1 and Storage.Quest.U8_1.WhatAFoolishQuest
    if not quest or player:getStorageValue(quest.Questline) ~= 29 or player:getStorageValue(quest.Contract) ~= 1 then
        return false
    end
    if player:getItemCount(128) > 0 then
        return false
    end

    -- Transform in place: the ticket has the same weight, no new slot is needed.
    target:transform(128)
    if target:getId() ~= 128 then
        return false
    end
    if not item:remove(1) then
        target:transform(129)
        return false
    end

    player:say("You sign the contract.", TALKTYPE_MONSTER_SAY)
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
    return true
end

signContract:id(127)
signContract:register()

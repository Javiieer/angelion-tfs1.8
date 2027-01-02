-- Thieves Guild M4 referral only, no item/payment or other quests.
local function thievesReferral(cid, type, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    local player = Player(cid)
    if not player then return false end
    local word = string.lower(msg):match("^%s*(.-)%s*$")
    if word ~= "documents" then return false end
    if player:getStorageValue(1279985507) == 4 and player:getStorageValue(1492493521) == 1 then
        player:setStorageValue(1492493521, 2)
        if player:getStorageValue(1492493521) == 2 then
            npcHandler:say("Funny thing that everyone thinks we have forgers for fake documents here. But no, we don't. The best forger is old Ahmet in Ankrahmun.", cid)
        end
    end
    return true
end
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, thievesReferral)

-- Thieves Guild M4 referral only, no item/payment or other quests.
local function thievesReferral(cid, type, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    local player = Player(cid)
    if not player then return false end
    local word = string.lower(msg):match("^%s*(.-)%s*$")
    if word ~= "documents" then return false end
    local q, m4 = player:getStorageValue(1279985507), player:getStorageValue(1492493521)
    if q ~= 4 or m4 < 1 or m4 > 3 then return false end
    if m4 == 2 then
        player:setStorageValue(1492493521, 3)
        if player:getStorageValue(1492493521) == 3 then
            npcHandler:say({
                "You need some forged documents? But I will only forge something for a friend. ...",
                "The nomads at the northern oasis killed someone dear to me. Go and kill at least one of them, then we talk about your document.",
            }, cid)
        end
    end
    return true
end
-- Exact quest keyword takes priority over the legacy XML shop alias.
-- All other conversation (including singular document) remains native.
npcHandler:setCallback(CALLBACK_CREATURE_SAY, function(cid, type, msg)
    if thievesReferral(cid, type, msg) then
        keywordHandler:reset(cid)
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    return true
end)

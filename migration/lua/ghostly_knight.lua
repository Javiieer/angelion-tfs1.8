local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local knowledge, grapeOffer = {}, {}
local storage = 8300
local grape = Angelion18.client(2681)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local function clear(cid)
    knowledge[cid], grapeOffer[cid] = nil, nil
    return true
end

local function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local stage = player:getStorageValue(storage)
    local word = msg:lower():match("^%s*(.-)%s*$")

    -- Knowledge and grape offers cannot share a topic. The original "failed"
    -- topic never authorizes a transfer, and every step checks current stage.
    if stage == -1 and msgcontains(msg, "failed") then
        clear(cid)
        selfSay("The pits. We have sealed the pits. We have {concealed} the way.", cid)
        knowledge[cid] = 1
    elseif stage == -1 and knowledge[cid] == 1 and msgcontains(msg, "concealed") then
        selfSay("I cannot... tell you. I died... long ago... But I still remember my {duties}", cid)
        knowledge[cid] = 2
    elseif stage == -1 and knowledge[cid] == 2 and msgcontains(msg, "duties") then
        selfSay("My duties are the only thing death had left me. I have no remembrance of my mortal days... perhaps with one {exception}", cid)
        knowledge[cid] = 3
    elseif stage == -1 and knowledge[cid] == 3 and msgcontains(msg, "exception") then
        clear(cid)
        selfSay("I remember there used to be something I liked. {Grapes}! Delicious juicy grapes! What a joy it is to even remember.", cid)
        player:setStorageValue(storage, 1)
    elseif stage == 1 and msgcontains(msg, "grapes") then
        clear(cid)
        selfSay("You would not have some grapes for me, would you?", cid)
        grapeOffer[cid] = true
    elseif stage == 1 and grapeOffer[cid] and word == "yes" then
        clear(cid)
        local before = player:getItemCount(grape)
        if before < 1 then
            selfSay("No, you don't have any with you. That is a shame... ", cid)
            return true
        end
        local removed = player:removeItem(grape, 1)
        local function rollback()
            local missing = before - player:getItemCount(grape)
            if missing > 0 then player:addItemExact(grape, missing) end
            assert(player:getItemCount(grape) == before, "Ghostly Knight: exact grape rollback failed")
        end
        if not removed or player:getItemCount(grape) ~= before - 1 then
            rollback()
            selfSay("No, you don't have any with you. That is a shame... ", cid)
            return true
        end
        player:setStorageValue(storage, 2)
        if player:getStorageValue(storage) ~= 2 then
            rollback()
            return true
        end
        selfSay("Oh, thank you! Thank you! Why, to know such delight! It is almost as if I could taste them again ... almost ...", cid)
        selfSay("Listen, mortal. There is so much I forgot, but I remember that the passage is hidden. It can only be revealed through luck or careful exploration ... ", cid)
        selfSay("One of you must stay here and watch while the others explore every spot of the caverns ahead ... ", cid)
        selfSay("There are so many ... hidden switches. I can't remember where. But ... they will open the path. ", cid)
    elseif stage == 1 and grapeOffer[cid] and word == "no" then
        clear(cid)
        selfSay("It does not matter. It is only a faint memory anyway.", cid)
    else
        -- Unrelated speech, refusal, stale yes or completed stage is not consent.
        clear(cid)
    end
    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR, clear)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

-- Guild start and first mission only. Crystal-compatible numeric storages;
-- no dependency on Crystal's backend or dynamic Storage table.
local questline, mission01 = 1279985507, 1492493518
local tusk = 3044
local pending = {}

local function clear(cid)
    pending[cid] = nil
    return true
end

local function deliver(player)
    local before = player:getItemCount(tusk)
    if before < 10 then return false end
    local function rollback()
        player:setStorageValue(questline, 1)
        player:setStorageValue(mission01, 1)
        local missing = before - player:getItemCount(tusk)
        if missing > 0 then player:addItemExact(tusk, missing) end
        assert(player:getStorageValue(questline) == 1 and player:getStorageValue(mission01) == 1
            and player:getItemCount(tusk) == before, "Dorian: exact rollback failed")
    end
    if not player:removeItem(tusk, 10) or player:getItemCount(tusk) ~= before - 10 then
        rollback()
        return false
    end
    player:setStorageValue(mission01, 2)
    if player:getStorageValue(mission01) ~= 2 then
        rollback()
        return false
    end
    player:setStorageValue(questline, 2)
    if player:getStorageValue(questline) ~= 2 then
        rollback()
        return false
    end
    return true
end

local function callback(cid, type, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then
        clear(cid)
        return false
    end
    local player = Player(cid)
    if not player then clear(cid) return false end
    local word = string.lower(msg):match("^%s*(.-)%s*$")
    local q, m1 = player:getStorageValue(questline), player:getStorageValue(mission01)
    local topic = pending[cid]
    clear(cid)
    if word == "join" or word == "thieves" then
        if q < 1 and m1 < 1 then
            npcHandler:say("Hm. Well, we could use some fresh blood. Ahum. Do you want to join the thieves guild, " .. player:getName() .. "?", cid)
            pending[cid] = {kind = 1, q = q, m1 = m1}
        end
    elseif word == "mission" then
        if q == 1 and m1 < 1 then
            player:setStorageValue(mission01, 1)
            if player:getStorageValue(mission01) == 1 then
                npcHandler:say({
                    "Your first job is quite easy. The Thaian officials are unwilling to share the wealth they've accumulated in their new town Port Hope. ...",
                    "They insist that most resources belong to the crown. This is quite sad, especially ivory is in high demand. Collect 10 elephant tusks and bring them to me.",
                }, cid)
            end
        elseif q == 1 and m1 == 1 then
            npcHandler:say("Have you finished your mission?", cid)
            pending[cid] = {kind = 2, q = q, m1 = m1}
        end
    elseif word == "yes" and topic and topic.q == q and topic.m1 == m1 then
        if topic.kind == 1 and q < 1 and m1 < 1 then
            player:setStorageValue(questline, 1)
            if player:getStorageValue(questline) == 1 then
                npcHandler:say({
                    "Excellent. You'll learn this trade from scratch. Our operations cover many fields of work. Some aren't even illegal. ...",
                    "Well, as long as you don't get caught at least. Ask me for a mission whenever you're ready.",
                }, cid)
            end
        elseif topic.kind == 2 and q == 1 and m1 == 1 and deliver(player) then
            npcHandler:say("What a fine material. That will be worth a coin or two. So far, so good. Ask me for another mission if you're ready for it.", cid)
        end
    end
    return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|! Why do you disturb me?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye, |PLAYERNAME|!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, callback)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)

npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

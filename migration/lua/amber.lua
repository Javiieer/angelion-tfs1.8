local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

-- Preserve the original donor ClientIDs, quantities and repeatable barter.
local notebook, sword = Angelion18.client(2325), Angelion18.client(2406)
local pending = {}
local missing = "Come back when you have my notebook."

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, message) npcHandler:onCreatureSay(cid, kind, message) end
function onThink() npcHandler:onThink() end

local function clear(cid)
    pending[cid] = nil
    return true
end

local function predispatch(cid, _, message)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then
        return clear(cid)
    end
    if not pending[cid] then return true end
    clear(cid)
    local player = Player(cid)
    if not player or not player:isPlayer() then return true end

    local answer = message:lower():match('^%s*(.-)%s*$')
    if answer == 'yes' then
        if player:getItemCount(notebook) < 1 then
            npcHandler:say(missing, cid)
        elseif not player:exchangeItemsExact(notebook, 1, sword, 1) then
            npcHandler:say("Make room for the short sword first. Keep my notebook for now.", cid)
        else
            npcHandler:say("Excellent. Here, take this short sword as a reward.", cid)
        end
    elseif answer == 'no' then
        npcHandler:say(missing, cid)
    else
        -- XML adventure/raft lore still dispatches, but expires the old offer.
        return true
    end
    npcHandler.talkStart[cid] = os.time()
    return false
end

local function creatureSayCallback(cid, _, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    -- FocusModule.onGreet may return nil after scheduling the XML greeting
    -- and adding focus. The keyword handler then invokes this fallback;
    -- never schedule another reply that cancels that original greeting.
    local text = msg:lower()
    if FocusModule.messageMatcher(FOCUS_GREETWORDS, text)
        or FocusModule.messageMatcher(FOCUS_FAREWELLWORDS, text) then
        return true
    end
    if msgcontains(msg, 'book') or msgcontains(msg, 'notebook') then
        pending[cid] = true
        keywordHandler:reset(cid)
        npcHandler:say("Do you bring me my notebook?", cid)
    else
        npcHandler:say(missing, cid)
    end
    return true
end

npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_FAREWELL, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

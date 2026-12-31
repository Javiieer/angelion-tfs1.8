local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local skull_id = 11073
local reward = 11111
local quest_storage = 17935
local conversations = {}
local sequence = 0

-- A conversation is bound to a single NPC instance, focus and player identity.
-- Delayed callbacks never rely on the native NPC script environment.
local function invalidate(cid)
    local npc = Npc()
    local sessions = npc and conversations[npc:getId()]
    if sessions then sessions[cid] = nil end
    return true
end

local function begin(cid, player, npc, stage, turn)
    local npcId = npc:getId()
    local sessions = conversations[npcId]
    if not sessions then sessions = {}; conversations[npcId] = sessions end
    sequence = sequence + 1
    local session = {token=sequence, guid=player:getGuid(), stage=stage,
        turn=turn or 0, focuses=npcHandler:getNpcState().focuses}
    sessions[cid] = session
    return session
end

local function current(npcId, cid, guid, token, stage)
    local sessions = conversations[npcId]
    local session = sessions and sessions[cid]
    if not session or session.token ~= token or session.guid ~= guid or session.stage ~= stage then return end
    local npc, player = Npc(npcId), Player(cid)
    if not npc or not player or player:getGuid() ~= guid or player:getStorageValue(quest_storage) ~= stage then return end
    local focused = false
    for _, id in pairs(session.focuses) do
        if id == cid then focused = true; break end
    end
    if not focused then return end
    local a, b = npc:getPosition(), player:getPosition()
    if a.z ~= b.z or math.abs(a.x-b.x) > 4 or math.abs(a.y-b.y) > 4 then return end
    return session, npc, player
end

local function deliver(npcId, cid, guid, token, stage, message, nextTurn, nextStage)
    local session, npc, player = current(npcId, cid, guid, token, stage)
    if not session then return end
    if not npc:say(message, TALKTYPE_PRIVATE_NP, false, player, npc:getPosition()) then return end
    if nextTurn > 0 then session.turn = nextTurn end
    if nextStage > 0 then
        player:setStorageValue(quest_storage, nextStage)
        session.stage = nextStage
    end
end

local function schedule(delay, cid, player, npc, session, message, nextTurn, nextStage)
    addEvent(deliver, delay, npc:getId(), cid, player:getGuid(), session.token,
        session.stage, message, nextTurn or 0, nextStage or 0)
end

local function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then return false end
    local player, npc = Player(cid), Npc()
    if not player or not npc then return false end
    local stage = player:getStorageValue(quest_storage)
    local npcId = npc:getId()

    if msgcontains(msg, 'help') then
        invalidate(cid)
        if stage <= 0 then
            selfSay("You mean you want help us?", cid)
            begin(cid, player, npc, stage, 1)
        end
    elseif msgcontains(msg, 'mission') then
        invalidate(cid)
        if stage == 1 then
            local session = begin(cid, player, npc, stage)
            selfSay('Big problem we have! Skull of first leader gone. He ancestor of whole tribe but died long ago in war. We have keep his skull on our sacred place. ...', cid)
            schedule(3500, cid, player, npc, session, 'Then one night, green men came with wolves... and one of wolves took skull and ran off chewing on it! We need back - many wisdom and power is in skull. Maybe they took to north fortress. But can be hard getting in. You try get our holy skull back?', 2)
        elseif stage == 3 then
            selfSay('Oh! You found holy skull? In bone pile you found?! Thank Pandor you brought! Me can have it back?', cid)
            begin(cid, player, npc, stage, 3)
        elseif stage == 4 then
            local session = begin(cid, player, npc, stage)
            selfSay('You brought back skull of first leader. Hero of tribe! But we more missions to do. ...', cid)
            schedule(3500, cid, player, npc, session, 'Me and Ulala talk about land outside. We wanting to see more of land! Land over big water! But us no can leave tribe. No can cross water. Only way is skull of first leader. ...')
            schedule(7000, cid, player, npc, session, 'What holy skull sees, tribe sees. That we believe. Can you bring holy skull over big water and show places?', 4)
        elseif stage == 6 then
            selfSay("You say you was to where sun is hot and burning? And where trees grow as high as mountain? And where Fasuon cries white tears? Me can't wait to see!! Can have holy skull back?", cid)
            begin(cid, player, npc, stage, 5)
        elseif stage == 7 then
            selfSay('We been weak for too long! We prepare for great hunt. But still need many doings! You can help us?', cid)
            begin(cid, player, npc, stage, 6)
        elseif stage == 17 then
            local session = begin(cid, player, npc, stage)
            selfSay('You well did! Great hunt is under best signs now. We prepare weapons and paint faces and then go! ...', cid)
            schedule(4000, cid, player, npc, session, 'No no, you no need to help us. But can prepare afterparty! Little men sent us stuff some time ago. Was strange water in there. Brown and stinky! But when we tried all tribe became veeeeeeery happy. ...')
            schedule(8000, cid, player, npc, session, 'Now brown water is gone and we sad! Can you bring POT of brown water for party after great hunt? Just bring to me and me trade for shiny treasure.', 0, 18)
        elseif stage == 18 then
            selfSay('You bring us big pot of strange water from little men?', cid)
            begin(cid, player, npc, stage, 7)
        end
    elseif msgcontains(msg, 'no') or msgcontains(msg, 'cancel') then
        invalidate(cid)
    elseif msgcontains(msg, 'yes') then
        local sessions = conversations[npcId]
        local pending = sessions and sessions[cid]
        if not pending then return true end
        local session = current(npcId, cid, player:getGuid(), pending.token, stage)
        if not session then invalidate(cid); return true end
        local turn = session.turn
        -- The final item hand-in accepts a whole yes only, not e.g. yesterday.
        -- Earlier stage conversations keep their original donor keyword behavior.
        if turn == 7 and stage == 18 and msg:lower():match("^%s*yes%s*$") == nil then
            invalidate(cid)
            return true
        end
        -- A premature yes cannot accept a prompt that has not yet been delivered.
        if turn == 0 then return true end
        -- Consume exactly one confirmation, including refusal or missing-item paths.
        invalidate(cid)
        if turn == 1 and stage <= 0 then
            selfSay("Me have many small task, but also big mission. You say what want.", cid)
            player:setStorageValue(quest_storage, 1)
        elseif turn == 2 and stage == 1 then
            selfSay("You hero of our tribe if bring back holy skull!", cid)
            player:setStorageValue(quest_storage, 2)
        elseif turn == 3 and stage == 3 then
            selfSay("Me thank you much! All wisdom safe again now.", cid)
            if doPlayerRemoveItem(cid, skull_id, 1) then player:setStorageValue(quest_storage, 4) end
        elseif turn == 4 and stage == 4 then
            selfSay("Here take holy skull. You bring where you think is good. See as much as possible! See where other people live!", cid)
            local skull = Game.createItem(Angelion18.client(skull_id), 1)
            if not skull then return true end
            skull:setActionId(24151)
            if player:addItemEx(skull, false) ~= RETURNVALUE_NOERROR then
                skull:remove()
                return true
            end
            player:setStorageValue(quest_storage, 5)
        elseif turn == 5 and stage == 6 then
            if doPlayerRemoveItem(cid, skull_id, 1) then
                selfSay("We make big ritual soon and learn much about world outside. Me thank you many times for teaching us world. Very wise and adventurous you are!", cid)
                player:setStorageValue(quest_storage, 7)
            else
                selfSay("What?? where is the skull?", cid)
            end
        elseif turn == 6 and stage == 7 then
            selfSay("We need to calm and make happy gods. Best go to Ulala. She is priest of us and can tell what needs doing.", cid)
            player:setStorageValue(quest_storage, 8)
        elseif turn == 7 and stage == 18 then
            local pot = Angelion18.client(2562)
            local crest = Angelion18.client(reward)
            if player:getItemCount(pot, FLUID_BEER) < 1 then
                selfSay("Please bring the brown water.", cid)
            elseif not player:exchangeItemsExact(pot, 1, crest, 1, FLUID_BEER) then
                selfSay("You need room to carry old treasure of tribe.", cid)
            else
                player:setStorageValue(quest_storage, 19)
                selfSay("Me thank you much! Party will be great again! Here you have old treasure of tribe for trade. Found in caves. Me hope you can use one day.", cid)
            end
        end
    end
    return true
end
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_ONADDFOCUS, invalidate)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, invalidate)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

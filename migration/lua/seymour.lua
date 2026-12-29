-- Seymour trades a present box for a legion helmet; state belongs to each player.
local keywords = KeywordHandler:new()
local handler = NpcHandler:new(keywords)
NpcSystem.parseParameters(handler)

local pending = {}
local box = Angelion18.client(1990)
local helmet = Angelion18.client(2480)

local function clear(cid)
    pending[cid] = nil
    return true
end

function onCreatureAppear(creature) handler:onCreatureAppear(creature) end
function onCreatureDisappear(creature)
    clear(creature:getId())
    handler:onCreatureDisappear(creature)
end
function onCreatureSay(creature, kind, message) handler:onCreatureSay(creature, kind, message) end
function onThink() handler:onThink() end

local function predispatch(cid, _, message)
    if not handler:isFocused(cid) or not handler:isInRange(cid) then
        clear(cid)
        return true
    end
    if not pending[cid] then return true end
    clear(cid)
    local player = Player(cid)
    if not player or not player:isPlayer() then return true end
    local msg = message:lower():match('^%s*(.-)%s*$')
    if msg == 'no' then
        handler:say('Then come back when you have one.', cid)
    elseif msg == 'yes' then
        if player:getItemCount(box) < 1 then
            handler:say("HEY! You don't have one!", cid)
        elseif not player:exchangeItemsExact(box, 1, helmet, 1) then
            handler:say('Make room for the helmet and try again.', cid)
        else
            handler:say('THANK YOU! Here is a helmet that will serve you well.', cid)
        end
    else
        -- Clear the barter before normal XML lore or the dead-rat shop dispatch.
        return true
    end
    handler.talkStart[cid] = os.time()
    return false
end

local function talk(cid, _, message)
    if not handler:isFocused(cid) or not handler:isInRange(cid) then return false end
    local msg = message:lower():match('^%s*(.-)%s*$')
    if msg ~= 'present box' then return false end
    pending[cid] = true
    keywords:reset(cid)
    handler:say('Do you have a suitable present box for me?', cid)
    return true
end

handler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
handler:setCallback(CALLBACK_GREET, clear)
handler:setCallback(CALLBACK_FAREWELL, clear)
handler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
handler:setCallback(CALLBACK_MESSAGE_DEFAULT, talk)
handler:addModule(FocusModule:new())

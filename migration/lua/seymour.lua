-- Seymour trades a present box for a legion helmet; state belongs to each player.
local handler = NpcHandler:new(KeywordHandler:new())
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

local function talk(cid, _, message)
    if not handler:isFocused(cid) then return false end
    local msg = message:lower():match('^%s*(.-)%s*$')
    if msg == 'present box' then
        pending[cid] = true
        handler:say('Do you have a suitable present box for me?', cid)
    elseif msg == 'no' and pending[cid] then
        clear(cid)
        handler:say('Then come back when you have one.', cid)
    elseif msg == 'yes' and pending[cid] then
        local player = Player(cid)
        if not player then clear(cid) return false end
        if player:getItemCount(box) < 1 then
            clear(cid)
            handler:say("HEY! You don't have one!", cid)
        elseif not player:exchangeItemsExact(box, 1, helmet, 1) then
            handler:say('Make room for the helmet and try again.', cid)
        else
            clear(cid)
            handler:say('THANK YOU! Here is a helmet that will serve you well.', cid)
        end
    else
        return false
    end
    return true
end

handler:setCallback(CALLBACK_GREET, clear)
handler:setCallback(CALLBACK_FAREWELL, clear)
handler:setCallback(CALLBACK_MESSAGE_DEFAULT, talk)
handler:addModule(FocusModule:new())

local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, msg) npcHandler:onCreatureSay(cid, kind, msg) end
function onThink() npcHandler:onThink() end

-- Preserve the four donor exchanges; the fighting-spirit reward is the
-- verified native spirit container rather than an unrelated legacy alias.
local offers = {
    {key="warrior's sweat", give=Angelion18.client(2475), count=4, reward=Angelion18.client(5885),
        prompt='Did you bring me 4 warrior helmets?',
        missing="I need {4 warrior helmet's}, to give you the warrior's sweat. Come back when you have them."},
    {key='magic sulphur', give=Angelion18.client(2392), count=3, reward=Angelion18.client(5904),
        prompt='Did you bring me 3 fire swords?',
        missing="I need {3 fire sword's}, to give you the magic sulpher. Come back when you have them."},
    {key='enchanted chicken wing', give=Angelion18.client(2195), count=1, reward=Angelion18.client(5891),
        prompt='Did you bring me boots of haste?',
        missing='I need {boots of haste}, to give you the enchanted chicken wing. Come back when you have them.'},
    {key='fighting spirit', give=Angelion18.client(2498), count=2, reward=5884,
        prompt='Did you bring me the 2 Royal Helmets?',
        missing="I need a {2 Royal Helmet's}, to give you the Fighting Spirit. Come back when you have them."},
}
local pending = {}
local function clear(cid)
    pending[cid] = nil
    return true
end

local function creatureSayCallback(cid, kind, msg)
    if not npcHandler:isFocused(cid) then
        clear(cid)
        return false
    end
    local player = Player(cid)
    if not player or not player:isPlayer() then clear(cid); return false end
    local offer = pending[cid]
    if offer then
        local answer = msg:lower():match("^%s*(.-)%s*$")
        clear(cid)
        if answer == 'yes' then
            if player:getItemCount(offer.give) < offer.count then
                selfSay('You do not have the required items.', cid)
            elseif not player:exchangeItemsExact(offer.give, offer.count, offer.reward, 1) then
                selfSay("You do not have enough room or capacity.", cid)
            else
                selfSay('Here you are.', cid)
            end
            return true
        elseif answer == 'no' then
            selfSay('So Leave, LEAVE ME NOW!', cid)
            return true
        elseif msgcontains(msg, 'yes') or msgcontains(msg, 'no') then
            -- Never accept a stale or ambiguous response to a different offer.
            return true
        end
    end
    if msgcontains(msg, 'offer') then
        selfSay('You can here change some items for {warrior sweat}, {magic sulphur}, {enchanted chicken wing}, {fighting spirit}.', cid)
        return true
    end
    for _, entry in ipairs(offers) do
        if msgcontains(msg, entry.key) then
            if player:getItemCount(entry.give) >= entry.count then
                pending[cid] = entry
                selfSay(entry.prompt, cid)
            else
                selfSay(entry.missing, cid)
            end
            return true
        end
    end
    return true
end

npcHandler:setCallback(CALLBACK_GREET, clear)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())

_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

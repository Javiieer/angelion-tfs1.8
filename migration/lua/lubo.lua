local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local talkState = {}
local addonStatus = 12000 -- Storage key where addon status will be stored.
local items = {
	-- [index (Don't even need this, but w/e)] = {id, count},
	[1] = {5878, 100}
}
local wait = {
	storage = 12001, -- Storage key where time status will be stored.
	_time = 2 * 3600 -- Time to wait to get your addon.
}
local outfit = {
	types = {128, 136},
	addon = 1
}

function onCreatureAppear(cid)				npcHandler:onCreatureAppear(cid)				end
function onCreatureDisappear(cid)			npcHandler:onCreatureDisappear(cid)				end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()							npcHandler:onThink()							end

local function reset(cid)
    talkState[cid] = nil
    return true
end

function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local stage = player:getStorageValue(addonStatus)
    local answer = msg:lower():match("^%s*(.-)%s*$")

    if msgcontains(msg, 'addon') and stage <= 0 then
        selfSay('Sorry, the backpack I wear is not for sale. It\'s handmade from rare minotaur leather.', cid)
        talkState[cid] = 1
    elseif msgcontains(msg, 'minotaur leather') and talkState[cid] == 1 and stage <= 0 then
        selfSay('Well, if you really like this backpack, I could make one for you, but minotaur leather is hard to come by these days. Are you willing to put some work into this?', cid)
        talkState[cid] = 2
    elseif (answer == 'backpack' or answer == 'backpack addon' or answer == 'my backpack' or answer == 'the backpack') and stage == 1 then
        selfSay('Ah, right, almost forgot about the backpack! Have you brought me 100 pieces of minotaur leather as requested?', cid)
        talkState[cid] = 3
    elseif msgcontains(msg, 'addon') and stage == 2 then
        reset(cid)
        if not exhaustion.get(cid, wait.storage) then
            -- Preserve the donor's two original Citizen looks and award.
            for _, look in ipairs(outfit.types) do
                doPlayerAddOutfit(cid, look, outfit.addon)
            end
            doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
            player:setStorageValue(addonStatus, 3)
            selfSay('Just in time! Your backpack is finished. Here you go, I hope you like it.', cid)
        else
            selfSay('Come back later, please.', cid)
        end
    else
        local topic = talkState[cid]
        reset(cid)
        if answer ~= 'yes' then return true end
        if topic == 2 and stage <= 0 then
            player:setStorageValue(addonStatus, 1)
            selfSay('Alright then, if you bring me 100 pieces of fine minotaur leather I will see what I can do for you. You probably have to kill really many minotaurs though... so good luck!', cid)
        elseif topic == 3 and stage == 1 then
            local id,count = Angelion18.client(items[1][1]),items[1][2]
            local before = player:getItemCount(id)
            if before < count then
                selfSay('You don\'t have required items.', cid)
                return true
            end
            if not player:removeItem(id, count) or player:getItemCount(id) ~= before-count then
                local deficit=before-player:getItemCount(id)
                assert(deficit >= 0, 'Lubo: unexpected leather gain')
                if deficit > 0 then assert(player:addItemExact(id, deficit), 'Lubo: leather rollback failed') end
                assert(player:getItemCount(id)==before, 'Lubo: leather count rollback failed')
                selfSay('You don\'t have required items.', cid)
                return true
            end
            -- Native removal is verified before the original two-hour timer.
            assert(exhaustion.set(cid, wait.storage, wait._time))
            player:setStorageValue(addonStatus, 2)
            selfSay('Great! Alright, I need a while to finish this backpack for you. Come ask me later, okay?', cid)
        end
    end
    return true
end

-- The XML shop owns a bare item alias before default callback. At the
-- active quest stage the donor's bare 'backpack' is the material prompt.
-- Explicit buy/sell and trade remain entirely owned by the original shop.
local function resetShopOwner(cid)
    keywordHandler:reset(cid)
    if shop_npcuid[cid] == getNpcCid() then shop_npcuid[cid] = 0 end
end
local function predispatch(cid, kind, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return reset(cid) end
    local player = Player(cid)
    if not player or not player:isPlayer() then return reset(cid) end
    local stage = player:getStorageValue(addonStatus)
    local answer = msg:lower():match("^%s*(.-)%s*$")
    local topic = talkState[cid]
    -- Quest hand-in and original initial prompt supersede this actor's old
    -- shop offer only. Other actors and every other merchant are untouched.
    if (stage == 1 and (answer == 'backpack' or answer == 'backpack addon' or answer == 'my backpack' or answer == 'the backpack')) or
       (stage <= 0 and answer == 'addon') then
        resetShopOwner(cid)
        creatureSayCallback(cid, kind, msg)
        npcHandler.talkStart[cid] = os.time()
        return false
    end
    if topic == 2 or topic == 3 then
        if answer == 'yes' or answer == 'no' then
            creatureSayCallback(cid, kind, msg)
            npcHandler.talkStart[cid] = os.time()
            return false
        end
        reset(cid)
    elseif topic == 1 and not msgcontains(msg, 'minotaur leather') then
        reset(cid)
    end
    return true
end
npcHandler:setCallback(CALLBACK_CREATURE_SAY, predispatch)
npcHandler:setCallback(CALLBACK_ONADDFOCUS, reset)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())

_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

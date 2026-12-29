local _ENV = Angelion18.environment()
local npcHandler = NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npcHandler)
local pending = {}
local claimed = 21314 -- exact donor's persisted key; 22013 was never written
local orchids = Angelion18.client(5922)
local function reset(cid)
    pending[cid] = nil
    return true
end
function onCreatureAppear(creature) npcHandler:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npcHandler:onCreatureDisappear(creature) end
function onCreatureSay(creature, kind, message) npcHandler:onCreatureSay(creature, kind, message) end
function onThink() npcHandler:onThink() end
local function onMessage(cid, _, message)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player or not player:isPlayer() then return false end
    local answer = message:lower():match("^%s*(.-)%s*$")
    if msgcontains(message, 'skull shoulder pad') or msgcontains(message, 'wings') or msgcontains(message, 'addon') then
        pending[cid] = true
        local label = msgcontains(message, 'skull shoulder pad') and 'wizard skull shoulder pad' or 'wizard wings'
        npcHandler:say('To get ' .. label .. ' you need give me 50 holy orchids. Do you have them with you?', cid)
        return true
    end
    if not pending[cid] then return false end
    pending[cid] = nil -- all replies consume the pending offer, never material
    if answer == 'no' then
        npcHandler:say('Alright then. Come back when you got all neccessary items.', cid)
        return true
    end
    if answer ~= 'yes' then return true end
    if not player:isPremium() then
        npcHandler:say('You need a premium account for this addon.', cid)
        return true
    end
    local look = player:getSex() == 1 and 145 or 149
    if player:getStorageValue(claimed) >= 1 or player:hasOutfit(145, 1) or player:hasOutfit(149, 1) then
        npcHandler:say("It seems you already have this addon, don't you try to mock me son!", cid)
        return true
    end
    if not player:canWearOutfit(look, 0) or player:getItemCount(orchids) < 50 then
        npcHandler:say('You do not have all the required items or you do not have the outfit, which by the way, is a requirement for this addon.', cid)
        return true
    end
    if not player:removeItem(orchids, 50) then
        npcHandler:say('You do not have all the required items.', cid)
        return true
    end
    -- Native addOutfit ORs the addon bit; verify the actual bit before commit.
    -- With the exact stock outfit present this is synchronous and cannot fail
    -- normally. Compensate using the same inventory-only API if it does.
    player:addOutfitAddon(look, 1)
    if not player:hasOutfit(look, 1) then
        assert(player:addItemExact(orchids, 50), 'Banshee Queen: orchid rollback failed')
        npcHandler:say('The addon could not be granted. Your orchids were returned.', cid)
        return true
    end
    player:setStorageValue(claimed, 1)
    npcHandler:say('Ah, right! The wizard skull shoulder pad or wizard wings! Here you go.', cid)
    player:getPosition():sendMagicEffect(13)
    return true
end
npcHandler:setCallback(CALLBACK_GREET, reset)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, reset)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onMessage)
npcHandler:addModule(FocusModule:new())
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

-- One original first wand/rod receipt shared by every stock magic vendor.
local starterPending = {}
local starterItems = {[1] = Angelion18.client(2190), [2] = Angelion18.client(2182),
                      [5] = Angelion18.client(2190), [6] = Angelion18.client(2182)}
local function clearStarter(cid) starterPending[cid] = nil; return true end
local function starterItem(player)
    if not player or not player:isPlayer() or not (player:isSorcerer() or player:isDruid()) then return nil end
    return starterItems[player:getVocation():getId()]
end
local function starterLabel(item)
    return ItemType(item):getName()
end
local function grantStarter(player, cid, requested)
    local item = starterItem(player)
    if item ~= requested or not item then return end
    if player:getStorageValue(30002) ~= -1 then
        selfSay('What? I have already gave you one {' .. starterLabel(item) .. '}!', cid)
        return
    end
    local before = player:getItemCount(item)
    local reward = Game.createItem(item, 1)
    -- No-position Game.createItem is temporary; unsuccessful inventory-only
    -- additions stay in VirtualCylinder and ScriptEnvironment releases them.
    if not reward or player:addItemEx(reward, false) ~= RETURNVALUE_NOERROR then
        assert(player:getItemCount(item) == before, 'Starter magic: unexpected failed-add count')
        npcHandler:say('Make room for your first wand or rod first.', cid)
        return
    end
    local function revoke()
        assert(reward:remove() and player:getItemCount(item) == before, 'Starter magic: exact reward rollback failed')
    end
    if player:getItemCount(item) ~= before + 1 then revoke(); return end
    if not player:setStorageValue(30002, 1) or player:getStorageValue(30002) ~= 1 then
        -- Restore the original absent key, never a different NPC's claim.
        if player:getStorageValue(30002) ~= -1 then player:setStorageValue(30002, nil) end
        revoke()
        assert(player:getStorageValue(30002) == -1, 'Starter magic: claim rollback failed')
        return
    end
    selfSay('Here you are young adept, take care yourself.', cid)
end
local function starterBeforeDispatch(cid, _, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then
        clearStarter(cid)
        return true
    end
    local requested = starterPending[cid]
    if not requested then return true end
    clearStarter(cid)
    local answer = msg:lower():match('^%s*(.-)%s*$')
    if answer == 'yes' then
        grantStarter(Player(cid), cid, requested)
    elseif answer == 'no' then
        selfSay('Ok then.', cid)
    else
        -- Ordinary XML/native shop and lore use their original handlers.
        return true
    end
    npcHandler.talkStart[cid] = os.time()
    return false
end
local function creatureSayCallback(cid, _, msg)
    if not npcHandler:isFocused(cid) or not npcHandler:isInRange(cid) then return false end
    if not (msgcontains(msg, 'first rod') or msgcontains(msg, 'first wand')) then return true end
    local player = Player(cid)
    local item = starterItem(player)
    if not item then
        selfSay('Sorry, you aren\'t a druid either a sorcerer.', cid)
    elseif player:getStorageValue(30002) ~= -1 then
        selfSay('What? I have already gave you one {' .. starterLabel(item) .. '}!', cid)
    else
        starterPending[cid] = item
        keywordHandler:reset(cid)
        selfSay('So you ask me for a {' .. starterLabel(item) .. '} to begin your advanture?', cid)
    end
    return true
end
npcHandler:setCallback(CALLBACK_CREATURE_SAY, starterBeforeDispatch)
npcHandler:setCallback(CALLBACK_GREET, clearStarter)
npcHandler:setCallback(CALLBACK_FAREWELL, clearStarter)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clearStarter)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())

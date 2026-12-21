-- Angelion / Giorox GPL-3.0. Local scope per source, also for multiple NPC instances.
local ids = dofile('data/angelion/items.lua')
local original = {}
for sid, cid in pairs(ids) do
    if not original[cid] or sid < original[cid] then original[cid] = sid end
end

local function client(sid)
    return assert(ids[sid], 'Angelion: unmapped ServerID ' .. tostring(sid))
end

local function legacy(thing)
    if thing and thing.itemid and thing.itemid > 1 then
        thing.itemid = original[thing.itemid] or -1
    end
    return thing
end

local function openOffers(handler, cid, offers)
    -- Capture the unlocked list for this player only. Do not share shopItems between customers.
    local items = {}
    for _, offer in ipairs(offers) do
        items[#items+1] = {name=offer.name, id=offer.id, subType=offer.subType or 1,
            buy=offer.buy or -1, sell=offer.sell or -1}
    end
    local shop = ShopModule:new()
    shop.npcHandler = setmetatable({shopItems=items}, {__index=handler})
    local function perform(method, customer, id, subtype, count, ...)
        if customer ~= cid or not handler:isFocused(cid) or count < 1 then return false end
        local entry = shop:getShopItem(id, subtype)
        if not entry or entry[method] < 1 then return false end
        local fn = method == 'buy' and shop.callbackOnBuy or shop.callbackOnSell
        return fn(shop, cid, id, subtype, count, ...)
    end
    openShopWindow(cid, items, function(...) return perform('buy', ...) end,
        function(...) return perform('sell', ...) end)
end

local api = {
    openAngelionShop = openOffers,
    doSendAnimatedText = function(pos, amount, color)
        for _, player in ipairs(Game.getSpectators(Position(pos), false, true)) do
            player:sendTextMessage(MESSAGE_DAMAGE_OTHERS, tostring(amount), pos, amount, color)
        end
    end,
    doPlayerSetStorageValue = setPlayerStorageValue,
    getPlayerStandageValue = getPlayerStorageValue,
    getThingPosition = getThingPos,
    getPlayerPosition = getCreaturePosition,
    getItemNameById = function(id) return ItemType(client(id)):getName() end,
    doCreateTeleport = function(id, ...) return doCreateTeleport(client(id), ...) end,
    doCreateItem = function(id, ...) return doCreateItem(client(id), ...) end,
    doCreateItemEx = function(id, ...) return doCreateItemEx(client(id), ...) end,
    getTileItemById = function(pos, id, ...) return legacy(getTileItemById(pos, client(id), ...)) end,
    getPlayerItemById = function(cid, deep, id, ...)
        return legacy(getPlayerItemById(cid, deep, client(id), ...))
    end,
    getPlayerSlotItem = function(...) return legacy(getPlayerSlotItem(...)) end,
    getThingfromPos = function(pos) return legacy(getThingfromPos(pos)) end,
    getThing = function(uid) return legacy(getThing(uid)) end,
    doAddContainerItem = function(uid, id, count)
        local bag = Container(uid)
        local item = bag and bag:addItem(client(id), count or 1)
        return item and item:getUniqueId() or false
    end,
    doTeleportThing = function(uid, dest, push)
        return doTeleportThing(uid, dest, push == true, CONST_ME_NONE)
    end,
    doPlayerSendTextMessage = function(cid, kind, text, ...)
        if kind == 25 or kind == 22 then kind = MESSAGE_INFO_DESCR end
        return Player(cid):sendTextMessage(kind, text, ...)
    end
}
api.getThingFromPos = api.getThingfromPos
for _, name in ipairs({'doPlayerAddItem', 'doPlayerRemoveItem', 'getPlayerItemCount', 'doTransformItem'}) do
    local fn = assert(_G[name], name)
    api[name] = function(uid, id, ...) return fn(uid, client(id), ...) end
end
for _, name in ipairs({'isKnight','isPaladin','isSorcerer','isDruid'}) do
    api[name] = function(cid)
        local player = Player(cid)
        return player and player[name](player)
    end
end
setmetatable(api, {__index = _G})
Angelion18 = {
    client = client,
    environment = function() return setmetatable({}, {__index = api}) end,
    thing = function(obj) return legacy(pushThing(obj)) end,
    tasks = dofile('data/angelion/tasks.lua')
}

-- Angelion / Giorox GPL-3.0. Local scope per source, also for multiple NPC instances.
local ids = dofile('data/angelion/items.lua')
local original = {}
for sid, cid in pairs(ids) do
    if not original[cid] or sid < original[cid] then original[cid] = sid end
end

local function client(sid)
    assert(ids[sid], 'Angelion: unmapped ServerID ' .. tostring(sid))
    return ids[sid]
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
        -- Native TFS 1.8 onPlayerTrade passes Player userdata; legacy
        -- dialogue focus and offer ownership use the numeric runtime ID.
        -- Normalize the native representation, never the account/GUID, and
        -- retain exact owner, focus, count and offer checks.
        local customerId = customer
        if type(customer) == "userdata" then
            local ok, id = pcall(function()
                if customer:isPlayer() then return customer:getId() end
            end)
            if not ok or type(id) ~= "number" then return false end
            customerId = id
        end
        if type(customerId) ~= "number" or customerId ~= cid or
            not handler:isFocused(cid) or type(count) ~= "number" or
            count < 1 or count > 10000 or count % 1 ~= 0 then return false end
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
        Game.sendAnimatedText(tostring(amount),Position(pos),color)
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
local legacyLib = dofile('data/angelion/legacy.lua')
for name,fn in pairs(legacyLib) do
    if name~="scope" then api[name]=fn end
end
dofile('data/angelion/compat_r4.lua')(api,client)
dofile('data/angelion/patterns.lua')(api)
setmetatable(api, {__index = _G})
Angelion18 = {
    client = client,
    environment = function() return legacyLib.scope(api) end,
    thing = function(obj) return legacy(pushThing(obj)) end,
    tasks = dofile('data/angelion/tasks.lua')
}

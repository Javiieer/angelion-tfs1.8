local _ENV = Angelion18.environment()
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
local pending = {}
local rice, balls = Angelion18.client(11239), Angelion18.client(11240)
local function clear(cid) pending[cid] = nil; return true end

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, kind, msg) npcHandler:onCreatureSay(cid, kind, msg) end
function onThink() npcHandler:onThink() end

local function creatureSayCallback(cid, _, msg)
    if not npcHandler:isInRange(cid) then clear(cid); return false end
    if (msgcontains(msg, "hello") or msgcontains(msg, "hi")) and not npcHandler:isFocused(cid) then
        clear(cid)
        npcHandler:say("Hello, ".. getCreatureName(cid) ..".", cid, TRUE)
        npcHandler:addFocus(cid)
        return true
    elseif not npcHandler:isFocused(cid) then
        clear(cid)
        return false
    end

    local player = Player(cid)
    if not player or not player:isPlayer() then clear(cid); return false end
    local answer = msg:lower():match('^%s*(.-)%s*$')
    local offered = pending[cid]
    clear(cid)
    if msgcontains(msg, "bye") or msgcontains(msg, "farewell") then
        npcHandler:say("Bye.", cid, TRUE)
        npcHandler:releaseFocus(cid)
    elseif msgcontains(msg, "rice") and player:getStorageValue(85300) >= 4 then
        npcHandler:say("Aaargh! Cael and his strange thoughts! He bugged me so long about the lizard culture that I eventually agreed to prepare that rice for you if you need it. I need one ripe rice plant to prepare ten rice balls. OK?", cid)
        pending[cid] = true
    elseif offered and answer == "yes" then
        if player:getStorageValue(85300) >= 4 and player:getItemCount(rice) >= 1 then
            if player:exchangeItemsExact(rice, 1, balls, 10) then
                npcHandler:say("Here you go. 10 rice balls. Hope you buy a beer with them at least. ", cid)
            else
                npcHandler:say("Make room for the rice balls first. Keep your ripe rice for now.", cid)
            end
        end
	elseif msgcontains(msg, "trade") then
		local items = {
			{name="bread", id=3600, buy=4},
			{name="cheese", id=3607, buy=6},
			{name="ham", id=3582, buy=8},
			{name="meat", id=3577, buy=5},
			{name="mug of water", id=2880, buy=1, subType = 1},
			{name="mug of beer", id=2880, buy=3, subType = 3}
		}
		openAngelionShop(npcHandler, cid, items)
		npcHandler:say("Of course, just browse through my wares.", cid) -- buy fix 7gp
	end
	return TRUE
end

npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye.") -- buy fix
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, clear)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
_G.onCreatureAppear = onCreatureAppear
_G.onCreatureDisappear = onCreatureDisappear
_G.onCreatureSay = onCreatureSay
_G.onThink = onThink

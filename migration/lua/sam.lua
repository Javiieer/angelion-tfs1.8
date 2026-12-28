-- The XML keeps the shop, greeting, and keywords; only the mission callback changes.
local npc = NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npc)
function onCreatureAppear(c) npc:onCreatureAppear(c) end
function onCreatureDisappear(c) npc:onCreatureDisappear(c) end
function onCreatureSay(c,kind,text) npc:onCreatureSay(c,kind,text) end
function onThink() npc:onThink() end

local function talk(cid, _, message)
    if not npc:isFocused(cid) then return false end
    if not msgcontains(message:lower(), "old backpack") then return false end
    local player = Player(cid)
    if not player then return false end
    if player:getStorageValue(18256) >= 1 or player:getStorageValue(42535) >= 1 then
        npc:say("I already wrote to Kroox in Kazordoon about you.",cid)
        return true
    end
    local pack = player:getItemById(Angelion18.client(3960), true)
    if not pack then
        npc:say("You don't have my backpack.",cid)
    elseif not pack:isContainer() or pack:getSize() ~= 0 then
        npc:say("Please empty the backpack first.",cid)
    elseif pack:remove(1) then
        player:setStorageValue(18256,1)
        npc:say("Thank you! Ask Kroox in Kazordoon about the dwarven armor. Tell him 'Sam send me'.",cid)
    end
    return true
end
npc:setCallback(CALLBACK_MESSAGE_DEFAULT,talk)
npc:addModule(FocusModule:new())

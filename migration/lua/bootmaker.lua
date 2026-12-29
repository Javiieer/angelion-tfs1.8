-- Worn leather boots (3123) are not worn soft boots (6530).
local keywords=KeywordHandler:new()
local npc=NpcHandler:new(keywords)
NpcSystem.parseParameters(npc)
function onCreatureAppear(c) npc:onCreatureAppear(c) end
function onCreatureDisappear(c) npc:onCreatureDisappear(c) end
function onCreatureSay(c,kind,text) npc:onCreatureSay(c,kind,text) end
function onThink() npc:onThink() end

local pending={}
local function clear(cid) pending[cid]=nil return true end
local function repair(player,cid)
    local boots=player:getItemById(worn,true)
    local exhausted=boots~=nil and boots~=false
    if not exhausted then boots=player:getItemById(repaired,true) end
    if not boots then
        npc:say("You don't have any soft boots to repair.",cid)
        return true
    end
    if not exhausted and (not boots:hasAttribute(ITEM_ATTRIBUTE_DURATION)
            or boots:getAttribute(ITEM_ATTRIBUTE_DURATION)>=duration) then
        npc:say("Your soft boots are already fully charged.",cid)
        return true
    end
    if not player:removeMoney(10000) then
        npc:say("Sorry, you don't have enough gold.",cid)
        return true
    end
    local ok=not exhausted or (boots:transform(repaired) and boots:getId()==repaired)
    if ok then ok=boots:setAttribute(ITEM_ATTRIBUTE_DURATION,duration) end
    if not ok then
        if exhausted and boots:getId()==repaired then boots:transform(worn) end
        player:addMoney(10000)
        npc:say("The repair failed. Your gold was returned.",cid)
        return true
    end
    npc:say("Here you are.",cid)
    return true
end
local function predispatch(cid,_,text)
    if not npc:isFocused(cid) or not npc:isInRange(cid) then
        clear(cid)
        return true
    end
    if not pending[cid] then return true end
    clear(cid)
    local player=Player(cid)
    if not player or not player:isPlayer() then return true end
    local answer=text:lower():match('^%s*(.-)%s*$')
    if answer=="yes" then
        repair(player,cid)
    elseif answer=="no" then
        npc:say("Ok then.",cid)
    else
        -- Ordinary XML commerce/lore remains routed through native keywords.
        return true
    end
    npc.talkStart[cid]=os.time()
    return false
end
local function talk(cid,_,text)
    if not npc:isFocused(cid) or not npc:isInRange(cid) then return false end
    local player=Player(cid)
    if not player or not player:isPlayer() then return false end
    text=text:lower()
    if msgcontains(text,"boots") or msgcontains(text,"soft") then
        pending[cid]=true
        keywords:reset(cid)
        npc:say("Do you want to repair your soft boots for 10000 gold coins?",cid)
        return true
    end
    return false
end
npc:setCallback(CALLBACK_CREATURE_SAY,predispatch)
npc:setCallback(CALLBACK_GREET,clear)
npc:setCallback(CALLBACK_FAREWELL,clear)
npc:setCallback(CALLBACK_ONRELEASEFOCUS,clear)
npc:setCallback(CALLBACK_MESSAGE_DEFAULT,talk)
npc:addModule(FocusModule:new())

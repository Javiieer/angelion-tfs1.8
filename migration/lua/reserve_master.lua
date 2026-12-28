-- Alternative outfits only. The shipped NPC XML references bone.lua and dream.lua instead.
local npc=NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npc)
function onCreatureAppear(cid) npc:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npc:onCreatureDisappear(cid) end
function onCreatureSay(cid,t,text) npc:onCreatureSay(cid,t,text) end
function onThink() npc:onThink() end
local pending={}
local function clear(cid) pending[cid]=nil return true end
local function talk(cid,_,text)
    if not npc:isFocused(cid) then return false end
    local player=Player(cid)
    if not player then return false end
    text=text:lower()
    local choice=msgcontains(text,"first") and 1 or msgcontains(text,"second") and 2
    if choice then
        pending[cid]=choice
        npc:say("Trade "..(choice*500).." demonic essences for this addon?",cid)
        return true
    end
    if msgcontains(text,"no") then return clear(cid) end
    local stage=pending[cid]
    if not stage or not msgcontains(text,"yes") then return false end
    clear(cid)
    local look=spec.male+(player:getSex()==PLAYERSEX_FEMALE and 1 or 0)
    if not player:isPremium() or player:getStorageValue(spec.first+stage-1)>0 or
            player:hasOutfit(look,stage) or (stage==2 and player:getStorageValue(spec.first)~=1) then
        npc:say("You cannot receive this addon.",cid)
        return true
    end
    local price=stage*500
    if player:getItemCount(spec.essence)<price then
        npc:say("You need more demonic essences.",cid)
        return true
    end
    -- Reserve space before collecting payment. The shield is not stackable.
    local gift
    if stage==2 then
        gift=Game.createItem(spec.shield,1)
        if not gift then return true end
        if player:addItemEx(gift,false)~=RETURNVALUE_NOERROR then
            gift:remove()
            npc:say("Make room for your shield.",cid)
            return true
        end
    end
    if not player:removeItem(spec.essence,price) then
        if gift then gift:remove() end
        return true
    end
    if not player:addOutfitAddon(look,stage) then
        if gift then gift:remove() end
        player:addItemExact(spec.essence,price)
        return true
    end
    player:setStorageValue(spec.first+stage-1,1)
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
    npc:say("Here is your addon.",cid)
    return true
end
npc:setCallback(CALLBACK_ONRELEASEFOCUS,clear)
npc:setCallback(CALLBACK_MESSAGE_DEFAULT,talk)
npc:addModule(FocusModule:new())

-- Only the two scripts bound by the original NPC XML use this dialogue.
local orders=dofile("data/angelion/orders.lua")
local config=orders.factions[key]
local name=key=="bone" and "Brotherhood of Bones" or "Nightmare Knights"
local npc=NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npc)
function onCreatureAppear(creature) npc:onCreatureAppear(creature) end
function onCreatureDisappear(creature) npc:onCreatureDisappear(creature) end
function onCreatureSay(creature,kind,text) npc:onCreatureSay(creature,kind,text) end
function onThink() npc:onThink() end

local function talk(cid,_,text)
    if not npc:isFocused(cid) then return false end
    local player=Player(cid)
    if not player then return false end
    local function reply(message)
        npc:say(message,cid)
        return true
    end
    -- NpcHandler clears topic on release and initializes it on every greeting.
    local pending=npc.topic[cid] or 0
    npc.topic[cid]=0
    local current,rank=orders.status(player)
    if rank<0 then return reply("I cannot verify your rank.") end
    if text:lower():match("^%s*yes[%s%.!]*$") then
        if pending==1 and rank==0 then
            npc.topic[cid]=2
            return reply("This choice is irrevocable. You cannot join the opposing order. Do you still want to join?")
        elseif pending==2 and orders.join(player,key) then
            return reply("Welcome to the "..name.."! Ask me about your {rank} or {advancement}.")
        elseif pending>=11 and pending<=13 and current==key and rank==pending-10 then
            if not orders.advance(player,key,rank) then
                return reply("Check your demonic essences and your carrying capacity.")
            end
            local extra=rank==2 and " Take this shield as a symbol of your new status." or
                        rank==3 and " You may now enter the room and create documents." or ""
            return reply("I grant you the rank of "..config.steps[rank][2].."."..extra)
        end
        return true
    elseif text:lower():match("^%s*no[%s%.!]*$") then
        if pending>0 then return reply("As you wish.") end
        return true
    elseif msgcontains(text,"join") then
        if rank>0 then return reply("You already belong to an order.") end
        npc.topic[cid]=1
        return reply(player:getName()..", do you wish to join the "..name.."?")
    elseif msgcontains(text,"advancement") then
        if current~=key then return reply("You are not a member of our order.") end
        if rank==4 then return reply("You are already a master of our order.") end
        local step=config.steps[rank]
        npc.topic[cid]=10+rank
        return reply("To advance to "..step[2]..", bring me "..step[1].." demonic essences. Do you have them?")
    elseif msgcontains(text,"rank") then
        if current~=key then return reply("You are not a member of our order.") end
        return reply("Your rank is "..(rank==1 and config.base or config.steps[rank-1][2])..".")
    end
    return false
end
npc:setCallback(CALLBACK_MESSAGE_DEFAULT,talk)
npc:addModule(FocusModule:new())

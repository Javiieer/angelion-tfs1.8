-- XML NPC only. Source IDs are translated once and dialogues are per player.
local npc=NpcHandler:new(KeywordHandler:new())
NpcSystem.parseParameters(npc)
local c=Angelion18.client
local order,smith,gears=3212,52180,52186
local parts={{c(8262),1},{c(8263),1},{c(8264),1},{c(8265),1},{c(2152),50}}
local trades={
    ["uth'kean"]={c(2487),c(5887),1,"Me can make royal steel from shiny armour. Trade?"},
    ["uth'lokr"]={c(2516),c(5889),1,"Me can make fiery steel from shield. Trade?"},
    ["za'ralator"]={c(2462),c(5888),1,"Me can make hell steel from evil helmet. Trade?"},
    ["uth'prta"]={c(2393),c(5892),1,"Me can make good iron from weapon. Trade?"},
    ["soul orb"]={c(5944),c(6529),6,"Me can make six nasty lil' bolts from one soul orb. Trade?"}
}
local pending={}
local function clear(cid) pending[cid]=nil return true end
function onCreatureAppear(creature) npc:onCreatureAppear(creature) end
function onCreatureDisappear(creature)
    clear(creature:getId())
    npc:onCreatureDisappear(creature)
end
function onCreatureSay(creature,kind,text) npc:onCreatureSay(creature,kind,text) end
function onThink() npc:onThink() end

local function placeOrder(player)
    if player:getStorageValue(order)~=-1 then return false end
    for _,part in ipairs(parts) do
        if player:getItemCount(part[1])<part[2] then return false end
    end
    -- Charge the stack last. Only single fragments can require restitution.
    for i,part in ipairs(parts) do
        if not player:removeItem(part[1],part[2]) then
            for j=i-1,1,-1 do
                if not player:addItemExact(parts[j][1],1) then
                    local inbox=player:getInbox()
                    if not inbox or not inbox:addItem(parts[j][1],1,INDEX_WHEREEVER,FLAG_NOLIMIT) then
                        error("Koshei: could not return fragment "..parts[j][1])
                    end
                end
            end
            return false
        end
    end
    player:setStorageValue(order,os.time()+86400)
    return true
end

local function talk(cid,_,message)
    local player=Player(cid)
    if not player or not npc:isFocused(cid) then return false end
    local function say(text,nextStep)
        pending[cid]=nextStep
        npc:say(text,cid)
        return true
    end
    local msg=message:lower():match("^%s*(.-)%s*$")
    local step=pending[cid]
    clear(cid)
    local stage=player:getStorageValue(smith)
    if stage~=-1 and stage~=1 then return false end
    if msg=="no" then return say("What lil' one want?") end
    if msg=="yes" then
        if step=="order" then
            if not placeOrder(player) then return say("Me need four pieces and fifty platinum coins.") end
            return say("Big Ben makes lil' amulet unbroken. Come back in 24 hours and ask for amulet.")
        elseif stage==-1 then
            if step=="favour" then return say("Me work no cheap is. Do favour for me first, yes?","gift") end
            if step=="gift" then return say("Bring three bast skirts for me, okay?","skirts") end
            if step=="give" then
                if not player:removeItem(c(3983),3) then return say("You do not have the gifts of my girlfriend.","skirts") end
                player:setStorageValue(smith,1)
                return say("Good good! Woman happy will be. Now me happy too and help you.")
            end
        elseif step=="gear" then
            local n=player:getStorageValue(gears)
            if n<1 or n>=4 then return false end
            if not player:exchangeItemsExact(c(5880),1,c(9690),1) then return say("Check your iron ore and room.") end
            player:setStorageValue(gears,n+1)
            return say("Here's your Gear Wheel")
        elseif trades[step] then
            local spec=trades[step]
            if player:exchangeItemsExact(spec[1],1,spec[2],spec[3]) then return say("Cling clang!") end
            return say("Lil' one check items and room.")
        end
        return false
    end
    if msgcontains(msg,"broken") or msgcontains(msg,"amulet") then
        local due=player:getStorageValue(order)
        if due==-1 then return say("Big Ben want four pieces and 5000 gold in platinum coins. Yes or no?","order") end
        if due<=0 then return say("Big Ben no has it more!") end
        if os.time()<due then return say("Lil' one come back later.") end
        if not player:addItemExact(c(8266),1) then return say("Make room for your amulet.") end
        player:setStorageValue(order,-2)
        return say("Ahh, lil' one wants amulet. Here! Have it!")
    end
    if stage==-1 and step=="skirts" and msgcontains(msg,"bast skirt") then
        return say("Lil' one bring three bast skirts?","give")
    end
    if msgcontains(msg,"iron ore") or msgcontains(msg,"gear wheel") or msgcontains(msg,"gear wheels") then
        if stage~=1 then return say("Bring the gifts for my girlfriend first.") end
        local n=player:getStorageValue(gears)
        if n<1 then return say("Go to talk with Xorlosh") end
        if n>=4 then return say("You've traded 3 Iron Ores with me") end
        return say("Want to trade iron ore by gear wheel?","gear")
    end
    for word,spec in pairs(trades) do
        if msgcontains(msg,word) then
            if stage==1 then return say(spec[4],word) end
            if word=="uth'lokr" then return say(spec[4],"favour") end
            return say("I need 3 bast skirts so I can help you.")
        end
    end
    return false
end
npc:setCallback(CALLBACK_MESSAGE_DEFAULT,talk)
npc:setCallback(CALLBACK_GREET,clear)
npc:setCallback(CALLBACK_FAREWELL,clear)
npc:addModule(FocusModule:new())

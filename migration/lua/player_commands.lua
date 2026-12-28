-- Player commands. Keep staff commands in their existing access groups.
local amulet=TalkAction("!aol")
function amulet.onSay(player)
    if not player:removeMoney(50000) then
        player:sendCancelMessage("You need 50000 gold.")
    elseif not player:addItemExact(Angelion18.client(2173),1) then
        player:addMoney(50000)
        player:sendCancelMessage("Not enough capacity or space.")
    end
    return false
end
assert(amulet:register())
local change=TalkAction("!changender")
function change.onSay(player)
    local old=player:getSex()
    if old~=0 and old~=1 then return false end
    local days=player:getPremiumDays()
    if days<3 then player:sendCancelMessage("You need 3 premium days.") return false end
    if days<65535 and not player:removePremiumDays(3) then return false end
    if not player:setSex(1-old) then
        if days<65535 then player:addPremiumDays(3) end
        return false
    end
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
    return false
end
assert(change:register())
local addon=TalkAction("!addon")
function addon.onSay(player,_,param)
    local pair=looks[param:lower():match("^%s*(.-)%s*$")]
    local look=pair and pair[1+player:getSex()]
    if not look then player:sendCancelMessage("Choose an outfit name.") return false end
    if player:hasOutfit(look,3) then player:sendCancelMessage("You already own this outfit.") return false end
    if not player:removeItem(Angelion18.client(9693),1) then
        player:sendCancelMessage("You need an addon doll.")
        return false
    end
    player:addOutfitAddon(look,3)
    player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
    return false
end
addon:separator(" ")
assert(addon:register())

-- The numeric storages 15001..15006 and 15009..15012 count kills in
-- AngelionHunt. Use the original rank keys inside a player-specific KV
-- scope. Membership and the door permission follow from the rank.
local M={factions=factions}
local function progress(player)
    return player:kv():scoped("angelion-orders")
end
function M.status(player)
    local data=progress(player)
    local current,rank=nil,0
    for key,config in pairs(factions) do
        local value=data:get(config.rank)
        if value~=nil and value~=0 then
            if current or type(value)~="number" or value<1 or value>4 or value%1~=0 then
                return nil,-1
            end
            current,rank=key,value
        end
    end
    return current,rank
end
function M.join(player,key)
    local _,rank=M.status(player)
    return rank==0 and progress(player):set(factions[key].rank,1)
end
function M.advance(player,key,expected)
    local current,rank=M.status(player)
    if current~=key or rank~=expected or rank>=4 then return false end
    local faction=factions[key]
    local count=faction.steps[rank][1]
    if player:getItemCount(6499)<count then return false end
    -- Both inventory calls are synchronous. Restore the previous rank on refusal.
    local data=progress(player)
    if not data:set(faction.rank,rank+1) then return false end
    local paid
    if rank==2 then
        paid=player:exchangeItemsExact(6499,count,faction.shield,1)
    else
        paid=player:removeItem(6499,count)
    end
    if not paid then data:set(faction.rank,rank) return false end
    return true
end
function M.authorized(player,aid)
    local key,rank=M.status(player)
    return rank==4 and factions[key].door==aid
end

-- doc.lua exchanges one small diamond at an adjacent basin. Access to
-- the rooms is handled by their doors, not by an extra use requirement.
function M.lever(player,lever)
    local spec=levers[lever:getActionId()]
    if not spec then return false end
    if lever:getId()==2773 then return lever:transform(2772) end
    if lever:getId()~=2772 then return false end
    local p=Position(spec[1],spec[2],spec[3])
    local tile=Tile(p)
    if not tile or not tile:getItemById(2110) then return true end
    local gem=tile:getItemById(3028)
    if not gem or gem:getActionId()~=0 or gem:getUniqueId()<=65535 then
        player:sendCancelMessage("Place a small diamond on the basin first.")
        return true
    end
    local doc=Game.createItem(spec[4],1,p)
    if not doc then return true end
    if not lever:transform(2773) or lever:getId()~=2773 then doc:remove() return true end
    if not gem:remove(1) then
        doc:remove()
        lever:transform(2772)
    end
    return true
end

local documents={[768]=1,[769]=2,[770]=3}
function M.documents(player,item)
    local level=documents[item:getId()]
    local key,rank=M.status(player)
    if not level or not key or rank<level or item:getTopParent()~=player then return false end
    local claim=level==1 and (key=="bone" and "15009" or "15010") or (level==2 and "15011" or "15012")
    local data=progress(player)
    if data:get(claim)==1 then return true end
    if not data:set(claim,1) then return false end
    if not item:remove(1) then data:set(claim,0) return false end
    for _,look in ipairs(factions[key].looks) do
        if level==1 then player:addOutfit(look) else player:addOutfitAddon(look,level-1) end
    end
    return true
end
return M

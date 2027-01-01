-- Exact position-bound continuation of the historical R2 tutorial.
-- Existing map nodes have no AID/UID. Never create or retag these nodes.
local M = {}
local STAGE, LOG, SHOVEL, ROPE = 908774037, 1406724280, 515763662, 867140593
local function same(p,x,y,z) return p and p.x==x and p.y==y and p.z==z end
local function near(a,b)
    return a and b and a.z==b.z and math.max(math.abs(a.x-b.x),math.abs(a.y-b.y))<=1
end
local function ordinary(player)
    return player and player:getVocation():getId()==0 and not player:getGroup():getAccess()
        and player:getStorageValue(STAGE)==8 and player:getStorageValue(LOG)==8
end
local function deny(player, message)
    player:sendCancelMessage(message or "Zirella has not given you permission yet.")
    return true
end
local function untagged(item)
    return item and item:getActionId()==0 and not item:hasAttribute(ITEM_ATTRIBUTE_UNIQUEID)
end
local function tileAt(p,ground)
    local tile=Tile(p)
    local actual=tile and tile:getGround()
    if not tile or tile:getHouse() or not actual or actual:getId()~=ground then return nil end
    return tile
end
local function doorAt(p,item,id)
    return same(p,32058,32266,7) and same(item:getPosition(),32058,32266,7)
        and item:getId()==id and untagged(item) and tileAt(p,408)
end
local function doorApproach(p)
    return same(p,32058,32265,7) or same(p,32058,32267,7)
end
local function closeEmpty(tile,item)
    if tile:getCreatureCount()~=0 then return true end
    -- Never move loose objects or creatures to another tile just to close.
    for _,thing in ipairs(tile:getItems() or {}) do
        if thing:getId()~=6899 and thing:getType():isMovable() then return true end
    end
    if not item:transform(6898) then return false end
    return tile:getItemById(6898)~=nil
end
function M.useDoor(player,item,p)
    if not same(p,32058,32266,7) then return nil end
    if not ordinary(player) or not doorApproach(player:getPosition()) then return deny(player) end
    local tile=doorAt(p,item,6898)
    if tile then
        if tile:getCreatureCount()~=0 then return deny(player,"The door is occupied.") end
        -- Walk through the original door, never teleport into the house.
        if not item:transform(6899) then return false end
        local actual=tile:getItemById(6899)
        return actual~=nil and untagged(actual)
    end
    tile=doorAt(p,item,6899)
    if tile then return closeEmpty(tile,item) end
    return deny(player)
end
function M.stepDoor(creature,item,p,from)
    if not same(p,32058,32266,7) then return nil end
    local player=creature:getPlayer()
    if not player then return nil end
    local tile=doorAt(p,item,6899)
    if ordinary(player) and tile and doorApproach(from) and tile:getCreatureCount()==1 then return true end
    deny(player)
    -- MoveEvents are post-move: roll back only to the exact ordinary adjacent origin.
    if near(p,from) and not same(from,p.x,p.y,p.z) and same(player:getPosition(),p.x,p.y,p.z) then
        local origin=Tile(from)
        if origin and not origin:getHouse() and origin:getGround() and origin:getCreatureCount()==0
            and origin:queryAdd(player)==RETURNVALUE_NOERROR then
            player:teleportTo(from,true,CONST_ME_NONE)
        end
    end
    return false
end
function M.closeDoor(creature,item,p)
    if not same(p,32058,32266,7) then return nil end
    local tile=doorAt(p,item,6899)
    return tile and closeEmpty(tile,item) or true
end
function M.chest(player,item,p)
    local key,reward,ground,allowed
    if same(p,32059,32265,7) then
        key,reward,ground=SHOVEL,7883,408
        allowed=same(player:getPosition(),32058,32265,7)
    elseif same(p,32067,32264,8) then
        key,reward,ground=ROPE,7884,352
        allowed=same(player:getPosition(),32068,32265,8)
        if player:getStorageValue(SHOVEL)<1 then return deny(player,"Claim Zirella's shovel first.") end
    else return false end
    if not ordinary(player) or not allowed then return deny(player,"Complete Zirella's firewood quest first.") end
    if item:getId()~=7757 or not untagged(item) or not same(item:getPosition(),p.x,p.y,p.z) then return false end
    local tile=tileAt(p,ground)
    if not tile then return false end
    local count=0
    for _,it in ipairs(tile:getItems() or {}) do if it:getId()==7757 then count=count+1 end end
    if count~=1 then return false end
    local claimed=player:getStorageValue(key)
    if claimed>=1 then return deny(player,"The chest is empty.") end
    if claimed~=-1 and claimed~=0 then return deny(player,"Unexpected tutorial state.") end
    -- Both rewards are non-stackable. No floor drop, no flag before actual grant.
    local before=player:getItemCount(reward)
    local grant=player:addItem(reward,1,false)
    if not grant then return deny(player,"Make room for the tool.") end
    if grant:getId()~=reward or player:getItemCount(reward)~=before+1 then
        grant:remove(1)
        return deny(player,"The tool could not be delivered.")
    end
    player:setStorageValue(key,1)
    if player:getStorageValue(key)~=1 then
        grant:remove(1)
        return deny(player,"The tool could not be delivered.")
    end
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE,reward==7883 and "You found a shovel." or "You found a rope.")
    return true
end
function M.shovel(player,item,from,target,p,hotkey)
    if not same(p,32070,32266,7) then return onUseShovel(player,item,from,target,p,hotkey) end
    if not ordinary(player) or player:getStorageValue(SHOVEL)<1 or item:getId()~=7883
        or player:getItemCount(7883)<1 or not from or from.x~=CONTAINER_POSITION
        or not same(player:getPosition(),32070,32267,7) then return deny(player,"Claim Zirella's shovel first.") end
    local tile=tileAt(p,7749)
    if not tile or not target or not target:isItem() or target:getId()~=7749
        or not same(target:getPosition(),p.x,p.y,p.z) or not untagged(target)
        or tile:getCreatureCount()~=0 then return false end
    local ground=tile:getGround()
    if not ground:transform(7755) then return false end
    local opened=tile:getGround()
    if not opened or opened:getId()~=7755 then return false end
    opened:decay()
    return true
end
function M.rope(player,item,from,target,p,hotkey)
    if not same(p,32070,32266,8) then return false end
    if not ordinary(player) or player:getStorageValue(SHOVEL)<1 or player:getStorageValue(ROPE)<1
        or item:getId()~=7884 or player:getItemCount(7884)<1
        or not from or from.x~=CONTAINER_POSITION
        or not same(player:getPosition(),32069,32265,8) then return deny(player,"Claim the tutorial rope first.") end
    local tile=tileAt(p,386)
    local upstairs=Tile(Position(32070,32267,7))
    if not tile or not tile:isRopeSpot() or not target or not target:isItem() or target:getId()~=386
        or not same(target:getPosition(),p.x,p.y,p.z) or not untagged(target)
        or not upstairs or upstairs:getHouse() or upstairs:getCreatureCount()~=0
        or not upstairs:isWalkable() or not upstairs:getGround() or upstairs:getGround():getId()~=4515
        or upstairs:queryAdd(player)~=RETURNVALUE_NOERROR then return false end
    return onUseRope(player,item,from,target,p,hotkey)
end
return M

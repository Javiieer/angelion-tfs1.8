-- Angelion tutorial: two historical dead trees and the original wood cart.
-- Uses only exact AIDs/coordinates restored in the V830 current map.
-- Ground-only, owner-scoped branch. Existing NPC remains the sole XP reward.
local STAGE, LOG = 908774037, 1406724280
local TREE, BRANCH, CART = 7753, 7752, 7751
local TREE_AID, BRANCH_AID, CART_AID = 62437, 62438, 62439
local OWNER, MARK = "angelion.zirella.owner", "angelion.zirella.token"
local VERSION = "current-firewood-v1"
local lastTree = {}
local function same(a,b)
    return a and b and a.x==b.x and a.y==b.y and a.z==b.z
end
local function near(a,b)
    return a and b and a.z==b.z and math.max(math.abs(a.x-b.x),math.abs(a.y-b.y))<=1
end
local function bounded(p)
    return p and p.z==7 and p.x>=32050 and p.x<=32080 and p.y>=32262 and p.y<=32285
end
local function treePos(p)
    return same(p,Position(32067,32281,7)) or same(p,Position(32073,32276,7))
end
local function cartPos(p)
    return same(p,Position(32062,32271,7))
end
local function onGround(item,p)
    local parent=item:getParent()
    return parent and parent.getGround and same(parent:getPosition(),p)
end
local function ground(p)
    if not bounded(p) then return nil end
    local tile=Tile(p)
    if not tile or not tile:getGround() or tile:getHouse()
        or tile:hasProperty(CONST_PROP_BLOCKSOLID)
        or tile:hasFlag(TILESTATE_FLOORCHANGE)
        or tile:hasFlag(TILESTATE_TELEPORT)
        or tile:hasFlag(TILESTATE_MAGICFIELD)
        or tile:hasFlag(TILESTATE_TRASHHOLDER)
        or tile:hasFlag(TILESTATE_MAILBOX)
        or tile:hasFlag(TILESTATE_DEPOT)
        or tile:hasFlag(TILESTATE_BED) then return nil end
    return tile
end
local function ready(player)
    return player:getInstanceId()==0 and player:getStorageValue(STAGE)==6
        and player:getStorageValue(LOG)==6
end
local function isBranch(item)
    return item and item:isItem() and item:getId()==BRANCH and item:getActionId()==BRANCH_AID
end
local function owned(player,item)
    return isBranch(item) and item:getInstanceId()==0
        and item:getCustomAttribute(OWNER)==player:getGuid()
        and item:getCustomAttribute(MARK)==VERSION
end
local function reject(player,msg)
    player:sendCancelMessage(msg)
    return true
end
-- Recover an existing branch after logout/reload; never generate another if
-- any owned tagged branch remains within the only permitted ground corridor.
-- No live item userdata or stale temporary script IDs stored across calls.
local function branches(player)
    local count,found=0,nil
    for x=32050,32080 do
        for y=32262,32285 do
            local tile=Tile(Position(x,y,7))
            if tile then
                for _,item in ipairs(tile:getItems() or {}) do
                    if owned(player,item) then count=count+1; found=item:getPosition() end
                end
            end
        end
    end
    return count,found
end
local treeAction=Action()
function treeAction.onUse(player,item,fromPosition)
    local pos=item:getPosition()
    if item:getId()~=TREE or item:getActionId()~=TREE_AID
        or not treePos(pos) or not same(pos,fromPosition)
        or item:getInstanceId()~=0 or not onGround(item,pos) then return false end
    if not ready(player) then return reject(player,"Speak to Zirella before taking her firewood.") end
    local p=player:getPosition()
    local tile=ground(p)
    if not tile or not near(p,pos) or not p:isSightClear(pos,true) then
        return reject(player,"Walk closer to the tree.")
    end
    local guid=player:getGuid()
    local now=os.time()
    if lastTree[guid] and now-lastTree[guid]<5 then return reject(player,"Wait a few seconds before using the tree again.") end
    if branches(player)>0 then return reject(player,"Drag your existing branch to Zirella's cart.") end
    -- Create a temporary item, tag it before adding, then use the normal
    -- tile add path without FLAG_NOLIMIT. No inventory or map fallback.
    local branch=Game.createItem(BRANCH,1)
    if not branch then return reject(player,"There is no room for the branch.") end
    if not branch:setActionId(BRANCH_AID)
        or not branch:setCustomAttribute(OWNER,guid)
        or not branch:setCustomAttribute(MARK,VERSION)
        or tile:queryAdd(branch)~=RETURNVALUE_NOERROR
        or tile:addItemEx(branch)~=RETURNVALUE_NOERROR then
        -- Unattached temporary item is released by ScriptEnvironment::resetEnv.
        return reject(player,"There is no room for the branch.")
    end
    lastTree[guid]=now
    player:sendTutorial(24)
    return true
end
treeAction:aid(TREE_AID)
assert(treeAction:register(),"Zirella tree action failed to register")
local branchAction=Action()
function branchAction.onUse(player,item,fromPosition,target,toPosition)
    if not isBranch(item) or not target or not target:isItem()
        or target:getId()~=CART or target:getActionId()~=CART_AID
        or target:getInstanceId()~=0 or not cartPos(target:getPosition())
        or not same(toPosition,target:getPosition()) or not onGround(target,toPosition) then return false end
    if not ready(player) then return reject(player,"You are not at this part of Zirella's quest.") end
    local p=player:getPosition(); local pos=item:getPosition()
    if not owned(player,item) then return reject(player,"This is not your branch.") end
    if not ground(pos) or not onGround(item,pos) or not same(fromPosition,pos)
        or not near(pos,toPosition) or not near(p,pos)
        or not p:isSightClear(pos,true) or not pos:isSightClear(toPosition,true) then
        return reject(player,"Drag the branch next to Zirella's cart first.")
    end
    local count,found=branches(player)
    if count~=1 or not same(found,pos) then return reject(player,"Use your single branch.") end
    if not item:remove(1) then return reject(player,"The branch could not be delivered.") end
    -- Native setters synchronously update these valid integer keys. This is
    -- one dispatcher callback, not a claim of cross-crash atomicity.
    assert(player:setStorageValue(LOG,7) and player:getStorageValue(LOG)==7)
    assert(player:setStorageValue(STAGE,7) and player:getStorageValue(STAGE)==7)
    lastTree[player:getGuid()]=nil
    toPosition:sendMagicEffect(CONST_ME_MAGIC_GREEN)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"Well done! Tell Zirella you brought her firewood.")
    return true
end
branchAction:aid(BRANCH_AID)
assert(branchAction:register(),"Zirella branch action failed to register")
-- Trigger before the ordinary move callback. Nil allows the existing
-- chain to keep applying all normal checks; denial is an actual ReturnValue.
local move=Event()
function move.onMoveItem(player,item,count,fromPosition,toPosition,fromCylinder,toCylinder)
    if not isBranch(item) then return nil end
    local pos=item:getPosition();local p=player:getPosition()
    local dest=ground(toPosition)
    if not ready(player) or not owned(player,item) or count~=1
        or not ground(pos) or not onGround(item,pos) or not same(pos,fromPosition)
        or not fromCylinder or not fromCylinder.getGround or not same(fromCylinder:getPosition(),fromPosition)
        or not dest or not toCylinder or not toCylinder.getGround or not same(toCylinder:getPosition(),toPosition)
        or not near(p,pos) or not near(pos,toPosition)
        or not p:isSightClear(pos,true) or not pos:isSightClear(toPosition,true) then
        player:sendCancelMessage("Drag your own branch over the grass next to you.")
        return RETURNVALUE_NOTPOSSIBLE
    end
    return nil
end
assert(move:register(-100),"Zirella branch move guard failed to register")
local trade=Event()
function trade.onTradeRequest(player,target,item)
    if isBranch(item) then
        player:sendCancelMessage("Zirella's branch is not for trade.")
        return false
    end
    return nil
end
assert(trade:register(-100),"Zirella branch trade guard failed to register")

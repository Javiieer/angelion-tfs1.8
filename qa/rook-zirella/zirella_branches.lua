-- Opt-in tutorial reconstruction for the ClientID map. Selectors have
-- been collision-checked on the pinned R2 catalog/map; no global id actions.
local TREE, BRANCH, CART = 7753, 7752, 7751
local TREE_AID, BRANCH_AID, CART_AID = 62437, 62438, 62439
local OWNER_KEY, TOKEN_KEY = "angelion.zirella.owner", "angelion.zirella.token"
local active, lastTree, nextToken = {}, {}, 0
local function questKeys()
    return Storage.Quest.U8_2.TheBeginningQuest
end
local function same(pos, x, y, z)
    return pos.x == x and pos.y == y and pos.z == z
end
local function nearby(a,b)
    return a.z == b.z and math.max(math.abs(a.x-b.x), math.abs(a.y-b.y)) <= 1
end
local function isTree(pos)
    return same(pos,32067,32281,7) or same(pos,32073,32276,7)
end
local function reject(player,message)
    player:sendCancelMessage(message)
    return true
end
-- Search the bounded outdoor tutorial only when using a tree. An existing
-- owned branch is not duplicated; another player's branch is never claimed.
local function findBranch(guid, token)
    if not token then return false end
    for x=32050,32080 do
        for y=32262,32285 do
            local tile=Tile(Position(x,y,7))
            if tile then
                for _,item in ipairs(tile:getItems() or {}) do
                    if item:getId()==BRANCH and item:getActionId()==BRANCH_AID
                        and item:getCustomAttribute(OWNER_KEY)==guid
                        and item:getCustomAttribute(TOKEN_KEY)==token then
                        return true
                    end
                end
            end
        end
    end
    return false
end
local treeAction=Action()
function treeAction.onUse(player,item)
    local pos=item:getPosition()
    if item:getId()~=TREE or not isTree(pos) then return false end
    local q=questKeys()
    if player:getStorageValue(q.ZirellaNpcGreetStorage)~=6 then
        return reject(player,"Speak to Zirella before taking her firewood.")
    end
    local playerPos=player:getPosition()
    if not nearby(playerPos,pos) then return reject(player,"Walk closer to the tree.") end
    local guid=player:getGuid()
    local now=os.time()
    if lastTree[guid] and now-lastTree[guid]<5 then
        return reject(player,"Wait a few seconds before using the tree again.")
    end
    if findBranch(guid,active[guid]) then
        return reject(player,"Drag your existing branch to Zirella's cart.")
    end
    local branch=Game.createItem(BRANCH,1,playerPos)
    if not branch then return reject(player,"There is no room for the branch.") end
    nextToken=nextToken+1
    branch:setActionId(BRANCH_AID)
    branch:setCustomAttribute(OWNER_KEY,guid)
    branch:setCustomAttribute(TOKEN_KEY,nextToken)
    active[guid]=nextToken
    lastTree[guid]=now
    player:sendTutorial(24)
    return true
end
treeAction:aid(TREE_AID)
assert(treeAction:register(),"Zirella tree action failed to register")
local branchAction=Action()
function branchAction.onUse(player,item,fromPosition,target,toPosition)
    if item:getId()~=BRANCH or not target or not target:isItem() then return false end
    if target:getId()~=CART or target:getActionId()~=CART_AID
        or not same(target:getPosition(),32062,32271,7) then return false end
    local q=questKeys()
    local guid=player:getGuid()
    if player:getStorageValue(q.ZirellaNpcGreetStorage)~=6 then
        return reject(player,"You are not at this part of Zirella's quest.")
    end
    local pos=item:getPosition()
    if pos.x==65535 or not nearby(pos,target:getPosition())
        or not nearby(player:getPosition(),pos) then
        return reject(player,"Drag the branch next to Zirella's cart first.")
    end
    if not active[guid] or item:getCustomAttribute(OWNER_KEY)~=guid
        or item:getCustomAttribute(TOKEN_KEY)~=active[guid] then
        return reject(player,"This is not your branch.")
    end
    if not item:remove(1) then return reject(player,"The branch could not be delivered.") end
    active[guid]=nil
    lastTree[guid]=nil
    player:setStorageValue(q.ZirellaNpcGreetStorage,7)
    player:setStorageValue(q.ZirellaQuestLog,7)
    toPosition:sendMagicEffect(CONST_ME_MAGIC_GREEN)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"Well done! Tell Zirella you brought her firewood.")
    return true
end
branchAction:aid(BRANCH_AID)
assert(branchAction:register(),"Zirella branch action failed to register")

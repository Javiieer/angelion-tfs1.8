-- Return nil only for positions outside this rule or the native closing path.
local M={}
local orders=dofile("data/angelion/orders.lua")
local function rule(p)
    return p and locations[table.concat({p.x,p.y,p.z},",")]
end
local function allowed(player,item,p,entry)
    if item:getActionId()~=entry[1] or item:getUniqueId()<=65535 then return false end
    local tile=Tile(p)
    if not tile or tile:getHouse() or (tile:hasFlag(TILESTATE_PROTECTIONZONE) and player:isPzLocked()) then
        return false
    end
    -- Royal mailbox doors take precedence over the legacy AID 100 rule.
    -- XML alone cannot prove the Archpostman promotion. Never guess key IDs.
    if entry[4] then
        local quest=Storage and Storage.Quest and Storage.Quest.U7_24
        local post=quest and quest.ThePostmanMissions
        return post and type(post.Rank)=="number" and type(post.Door)=="number"
            and player:getStorageValue(post.Rank)==5 and player:getStorageValue(post.Door)==1
    end
    if entry[1]==15005 or entry[1]==15006 then return orders.authorized(player,entry[1]) end
    return entry[1]==100 or player:getStorageValue(entry[1])>0
end
function M.use(player,item,p)
    local entry=rule(p)
    if not entry or item:getId()==entry[3] then return nil end
    if item:getId()~=entry[2] or not allowed(player,item,p,entry) or Tile(p):getCreatureCount()>0 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"The door seems to be sealed against unwanted intruders.")
        return true
    end
    if not item:transform(entry[3]) or item:getId()~=entry[3] then return true end
    if not player:teleportTo(p,true,CONST_ME_NONE) then
        if item:getId()==entry[3] and Tile(p):getCreatureCount()==0 then item:transform(entry[2]) end
        return true
    end
    p:sendSingleSoundEffect(SOUND_EFFECT_TYPE_ACTION_OPEN_DOOR,player)
    return true
end
function M.step(creature,item,p,from)
    local entry=rule(p)
    if not entry then return nil end
    local player=creature:getPlayer()
    if not player then return true end
    if item:getId()==entry[3] and allowed(player,item,p,entry) then return true end
    if from and from.x~=CONTAINER_POSITION and Tile(from) then player:teleportTo(from,true,CONST_ME_NONE) end
    return false
end
function M.isExtra(item,p)
    local entry=rule(p)
    return entry and entry[2]==5745 and item:getActionId()==100 and item:getUniqueId()>65535
end
return M

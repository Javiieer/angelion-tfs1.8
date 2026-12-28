-- Opt-in reconstructed quest access. Only the three documented unique IDs
-- and their exact positions are accepted, never a whole family of chests.
local DOOR, SHOVEL, ROPE = 50085, 50093, 50094
local function same(pos,x,y,z)
    return pos.x==x and pos.y==y and pos.z==z
end
local function stage(player)
    return player:getStorageValue(Storage.Quest.U8_2.TheBeginningQuest.ZirellaNpcGreetStorage)
end
local function deny(player,msg)
    player:sendCancelMessage(msg)
    return true
end
local door=Action()
function door.onUse(player,item)
    if not same(item:getPosition(),32058,32266,7) then return false end
    if stage(player)<8 then return deny(player,"Zirella has not given you permission yet.") end
    if item:getId()==6898 then item:transform(6899);return true end
    if item:getId()==6899 then
        local tile=Tile(item:getPosition())
        if tile and tile:getCreatureCount()==0 then item:transform(6898) end
        return true
    end
    return false
end
door:uid(DOOR)
assert(door:register(),"Zirella door UID registration failed")
local doorStep=MoveEvent()
function doorStep.onStepIn(creature,item,position,fromPosition)
    if not same(position,32058,32266,7) then return true end
    local player=creature:getPlayer()
    if player and stage(player)<8 then
        player:teleportTo(fromPosition,true,CONST_ME_NONE)
        deny(player,"Zirella has not given you permission yet.")
        return false
    end
    return true
end
-- UID-specific event replaces the generic quest door item-ID event.
doorStep:uid(DOOR)
assert(doorStep:register(),"Zirella door gate registration failed")
local doorClose=MoveEvent()
function doorClose.onStepOut(creature,item,position,fromPosition)
    if not same(position,32058,32266,7) then return true end
    local tile=Tile(position)
    local open=tile and tile:getItemById(6899)
    if open and tile:getCreatureCount()==0 then open:transform(6898) end
    return true
end
doorClose:uid(DOOR)
assert(doorClose:register(),"Zirella door close registration failed")
local chest=Action()
function chest.onUse(player,item)
    if item:getId()~=7757 then return false end
    local pos=item:getPosition()
    local key,reward
    if same(pos,32059,32265,7) then
        key,reward=Storage.QuestChests.TutorialShovel,7883
    elseif same(pos,32067,32264,8) then
        if player:getStorageValue(Storage.QuestChests.TutorialShovel)<1 then
            return deny(player,"Claim Zirella's shovel first.")
        end
        key,reward=Storage.QuestChests.TutorialRope,7884
    else return false end
    if stage(player)<8 then return deny(player,"Complete Zirella's firewood quest first.") end
    if player:getStorageValue(key)>=1 then return deny(player,"The chest is empty.") end
    if not player:addItem(reward,1,false) then return deny(player,"Make room for the tool.") end
    player:setStorageValue(key,1)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE,reward==7883 and "You found a shovel." or "You found a rope.")
    return true
end
chest:uid(SHOVEL,ROPE)
assert(chest:register(),"Zirella tool chest UID registration failed")
-- The tutorial rope (7884) was absent from the ordinary tool registry.
-- Reuse the native rope action only at the documented escape location.
local rope=Action()
function rope.onUse(player,item,fromPosition,target,toPosition,isHotkey)
    if not same(toPosition,32070,32266,8) then return false end
    if stage(player)<8 or player:getStorageValue(Storage.QuestChests.TutorialRope)<1 then
        return deny(player,"Claim the tutorial rope first.")
    end
    return onUseRope(player,item,fromPosition,target,toPosition,isHotkey)
end
rope:id(7884)
assert(rope:register(),"Zirella tutorial rope registration failed")

local function gemIndex(list,sid)
    for i,value in ipairs(list) do if value==sid then return i end end
end
local altar={
    ["32887,32633,11"]=2084, ["32887,32634,11"]=2086,
    ["32888,32633,11"]=2085, ["32888,32634,11"]=2087
}
function M.egg(player,item,_,target)
    if item:getId()~=9606 or item:getTopParent()~=player or not target or not target:isItem()
        or target:getActionId()~=62378 then return false end
    local pos=target:getPosition()
    if altar[table.concat({pos.x,pos.y,pos.z},",")]~=target:getId() then return false end
    if player:getStorageValue(62378)==1 then return true end
    if not item:remove(1) then return false end
    player:setStorageValue(62378,1)
    pos:sendMagicEffect(CONST_ME_WATERSPLASH)
    return true
end

function M.enchant(player,item,_,target,p)
    if not target or not target:isItem() then return false end
    local gem,base=Angelion18.thing(item).itemid,Angelion18.thing(target).itemid
    local index=gemIndex(enchantedGems,gem)
    if p.z==10 and p.y==31830 and (p.x==33268 or p.x==33269) and player:getStorageValue(65100)>0 then
        local v=player:getVocation():getId()
        if not index or (v>4 and v-4 or v)~=({1,3,2,4})[index] then return false end
        if base==7915 or base==7916 then
            player:say("Turn off the machine first.",TALKTYPE_MONSTER_SAY)
            return true
        end
        if base~=7911 and base~=7912 then return false end
        if item:remove(1) then
            player:setStorageValue(65102,math.max(1,player:getStorageValue(65102)+1))
            p:sendMagicEffect(CONST_ME_PURPLEENERGY)
        end
        return true
    end
    local result,charges
    if gem==2147 and base==2342 then result=2343
    elseif gem==7760 and (base==9934 or base==10022) then result=9933
    elseif gem==7761 and (base==9954 or base==9949) then result=base-1
    elseif index and enchantedItems[base] then
        result=enchantedItems[base][index]
        charges=(base==2544 or base==8905) and target:getSubType() or 1000
    else
        local slot=gemIndex(enchantableGems,gem)
        if not slot or not gemIndex(enchantingAltars[slot],base) then return false end
        local count=item:getCount()
        if player:getMana()<300*count or player:getSoul()<2*count then
            player:sendCancelMessage("You need more mana or soul.")
            return true
        end
        if item:transform(c(enchantedGems[slot]),count) then
            player:addMana(-300*count)
            player:addSoul(-2*count)
            player:addManaSpent(300*count)
            player:getPosition():sendMagicEffect(CONST_ME_HOLYDAMAGE)
        end
        return true
    end
    if result and target:transform(c(result),charges or -1) then
        item:remove(1)
        target:decay()
        p:sendMagicEffect(CONST_ME_MAGIC_RED)
    end
    return true
end
M.documents=dofile("data/angelion/orders.lua").documents
function M.soil(_,item,_,target,p)
    local spec=soils[Angelion18.thing(item).itemid]
    if not spec or not isTarget(target,spec.useOn) then return false end
    local ok
    if spec.transform then ok=target:transform(c(spec.transform))
    elseif spec.create and not Tile(p):getItemById(c(spec.create)) then ok=Game.createItem(c(spec.create),1,p) end
    if ok then
        if spec.effect then p:sendMagicEffect(spec.effect) end
        target:decay()
        item:remove(1)
    end
    return true
end
local function ride(id,where,direction,steps)
    local player=Player(id)
    if not player or player:getPosition()~=Position(where) then return end
    local here=player:getPosition()
    local tile=Tile(here)
    local segment
    for i=7121,7130 do if tile:getItemById(c(i)) then segment=i break end end
    local bends={[7123]={1,2},[7124]={3,2},[7125]={1,0},[7126]={3,0}}
    local turn=bends[segment]
    if turn then direction=turn[1]==(direction+2)%4 and turn[2] or turn[1] end
    local to=Position(here)
    to:getNextPosition(direction)
    if not segment and steps>0 or steps>=256 or not Tile(to) or Tile(to):queryAdd(player)~=RETURNVALUE_NOERROR then
        player:removeCondition(CONDITION_OUTFIT)
        return
    end
    local cart=Condition(CONDITION_OUTFIT)
    cart:setOutfit({lookTypeEx=c(direction%2==0 and 7132 or 7131)})
    cart:setTicks(450)
    if player:teleportTo(to) then
        player:addCondition(cart)
        addEvent(ride,200,id,{x=to.x,y=to.y,z=to.z},direction,steps+1)
    end
end
function M.rail(player,item,p)
    local dir=item:getActionId()-500
    if dir<0 or dir>3 or p.x==CONTAINER_POSITION or player:getCondition(CONDITION_OUTFIT) then return false end
    if player:teleportTo(p) then ride(player:getId(),p,dir,0) end
    return true
end
local questDoors=dofile('data/angelion/quest_doors.lua')
function M.door(player,item,p)
    local id=item:getId()
    if id==5745 and questDoors.isExtra(item,p) then return questDoors.use(player,item,p) end
    local entrance=id==6800 or id==6802
    if not entrance and id~=5745 and id~=5746 then return false end
    if (not entrance and item:getActionId()~=0) or item:getUniqueId()<=65535 or p.x==CONTAINER_POSITION then return false end
    local t=Tile(p)
    if not t or t:getHouse() or t:getCreatureCount()>0 or t:hasFlag(TILESTATE_PROTECTIONZONE) and player:isPzLocked() then return false end
    -- The old map also contains open entrances outside the native door table.
    -- Close only. Reopening a locked entrance remains the native key handler's job.
    if entrance then return item:transform(id-1) end
    return item:transform(id==5745 and 5746 or 5745)
end
function M.close(_,item,p)
    local t=Tile(p)
    if t and item:getId()==5746 and t:getCreatureCount()==0 and (item:getActionId()==0 or questDoors.isExtra(item,p))
        and item:getUniqueId()>65535 and not t:getHouse() then return item:transform(5745) end
    return true
end

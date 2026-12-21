local M={}
local c=Angelion18.client
local function isTarget(target,sid)
    return target and target:isItem() and target:getId()==c(sid)
end
function M.destroy(player,item,_,target,p)
    if not target or not target:isItem() then return false end
    if cutters[item:getId()] then
        for _,sid in ipairs({7538,7539,3799,3798,1499,5464,5463}) do
            if isTarget(target,sid) then
                if target:getActionId()~=0 or target:getUniqueId()<=65535 or p.x==CONTAINER_POSITION then return false end
                if sid==1499 then target:remove()
                elseif sid==5464 or sid==5463 then
                    if item:getId()~=c(2405) then return false end
                    target:transform(c(sid-1))
                    target:decay()
                    Game.createItem(c(5467),1,p)
                else
                    target:transform(c(sid+(sid>7000 and 6 or 160)))
                    target:decay()
                end
                p:sendMagicEffect(CONST_ME_POFF)
                return true
            end
        end
    end
    return destroyItem(player,target,p)
end
function M.snow(creature,item)
    if creature:isPlayer() and not creature:isInGhostMode() then
        item:transform(c(item:getId()==c(670) and 6594 or 6598))
        item:decay()
    end
    return true
end
function M.walkback(creature,item,p,from)
    if not creature:isPlayer() then return true end
    if item:isContainer() then
        if item:getActionId()~=2001 and item:getUniqueId()>65535 then return true end
    elseif Tile(p):getCreatureCount()<=1 then return true end
    creature:teleportTo(from.x==0 and creature:getTown():getTemplePosition() or from,true)
    return true
end
function M.dough(moved,_,p)
    if moved:getId()==c(2693) then
        moved:transform(c(2689))
        p:sendMagicEffect(CONST_ME_HITBYFIRE)
    end
    return true
end
function M.grass(_,tile,p)
    tile:transform(c(4209))
    p:sendMagicEffect(CONST_ME_POFF)
    return true
end
function M.azerusdeath(creature)
    if creature:isPlayer() then creature:teleportTo(Position(32780,31168,14)) end
    return true
end
function M.blade(player,item,_,target)
    if isTarget(target,6028) and player:getStorageValue(36205)==-1 and item:remove(1) then
        player:setStorageValue(36205,1)
        player:say("At last I have it back, my precious amulet.",TALKTYPE_MONSTER_SAY)
    end
    return true
end
function M.stamina(player,item)
    if player:getStamina()>=2520 then player:sendCancelMessage("Your stamina is already full.")
    elseif not player:isPremium() then player:sendCancelMessage("You must have a premium account.")
    elseif item:remove(1) then player:setStamina(2520) end
    return true
end
function M.wedding(player,item)
    if player:getStorageValue(8800)==-1 and item:remove(1) then
        player:addOutfit(328)
        player:addOutfit(329)
        player:setStorageValue(8800,1)
    end
    return true
end
function M.snack(player,item)
    local def=snacks[item:getId()]
    if def=="mana" then player:addMana(player:getMaxMana()-player:getMana())
    elseif def=="health" then player:addHealth(player:getMaxHealth()-player:getHealth())
    elseif def=="cleanse" then
        for _,kind in ipairs({CONDITION_POISON,CONDITION_FIRE,CONDITION_ENERGY,CONDITION_PARALYZE,
            CONDITION_DRUNK,CONDITION_DROWN,CONDITION_FREEZING,CONDITION_DAZZLED,CONDITION_CURSED}) do
            player:removeCondition(kind)
        end
    else
        local buff=Condition(def[1]=="SPEED" and CONDITION_HASTE or CONDITION_ATTRIBUTES)
        buff:setParameter(CONDITION_PARAM_TICKS,3600000)
        buff:setParameter(assert(_G["CONDITION_PARAM_"..def[1]]),def[2])
        if not player:addCondition(buff) then return true end
    end
    item:remove(1)
    player:say("Mmmm.",TALKTYPE_MONSTER_SAY)
    return true
end
function M.machine(player,item,p)
    if p.z~=10 or p.y~=31830 or (p.x~=33268 and p.x~=33269) then return false end
    local sid=p.x==33268 and 7911 or 7912
    local stage=item:getId()==c(sid) and 0 or 4
    if item:getId()~=c(sid+stage) then return false end
    local other=Tile(Position(66537-p.x,p.y,p.z))
    local pair=other and other:getItemById(c(15823-sid+stage))
    if not pair then return false end
    if stage==0 and player:getStorageValue(65102)>=20 then
        local v=player:getVocation():getId()
        local dest={{33183,32197},{33331,32076},{33265,32202},{33087,32096}}
        local to=dest[v>4 and v-4 or v]
        if to and player:teleportTo(Position(to[1],to[2],13)) then
            player:setStorageValue(65102,player:getStorageValue(65102)-20)
        end
    end
    pair:transform(c(15823-sid+4-stage))
    item:transform(c(sid+4-stage))
    return true
end
function M.bread(player,item,_,target)
    if isTarget(target,1786) and player:addItemExact(c(2689),1) then item:remove(1) return true end
    return false
end
function M.climb(player,item,p)
    local up=item:getId()==c(8599) or item:getId()==c(10035)
    local to=Position(p.x,p.y+(up and 1 or 0),p.z+(up and -1 or 1))
    local tile=Tile(to)
    if up and (not tile or tile:queryAdd(player)~=RETURNVALUE_NOERROR) then
        to.y=to.y-2
        tile=Tile(to)
    end
    return tile and tile:queryAdd(player)==RETURNVALUE_NOERROR and player:teleportTo(to) or false
end
return M

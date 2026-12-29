-- Coordinates and item types come from the Angelion map. All delays retain only plain data.
local M, active = {}, {}
local cid = Angelion18.client
local function pos(p) return Position(p[1],p[2],p[3]) end
local function coords(p) return {p.x,p.y,p.z} end
local function at(p, sid)
    local t = Tile(pos(p))
    return t and t:getItemById(cid(sid or p[4]))
end
local function create(p, sid)
    if Tile(pos(p)) then return Game.createItem(cid(sid or p[4]),1,pos(p)) end
end
local function put(p,sid) return at(p,sid) or create(p,sid) end
local function free(p)
    local t = Tile(pos(p))
    return t and t:getCreatureCount() == 0
end
local function match(list)
    local items = {}
    for i,p in ipairs(list) do
        items[i] = at(p) or (p[5] and at(p,p[5]))
        if not items[i] then return end
    end
    return items
end
local function consume(items)
    for _,v in ipairs(items) do v:remove(1) end
end
local function close(n,session)
    if active[n] ~= session then return end
    local list = walls[n][2]
    for _,p in ipairs(list) do
        if not free(p) then addEvent(close,1000,n,session) return end
    end
    for _,p in ipairs(list) do
        if not put(p) then addEvent(close,1000,n,session) return end
    end
    active[n] = nil
    if n == 56222 then
        local lever = put(session.origin,1945)
        if lever then lever:setActionId(n) end
        put(session.origin,1492)
    elseif session.origin then
        local lever = at(session.origin,1946)
        if lever and lever:getUniqueId()==n then lever:transform(cid(1945)) end
    end
end
local function open(n,objects,lever,origin)
    if active[n] then return false end
    local found = match(walls[n][2])
    if not found then return false end
    local session = {origin=origin}
    active[n] = session
    consume(found)
    consume(objects)
    if lever then
        if n==56222 then lever:remove() else lever:transform(cid(1946)) end
    end
    addEvent(close,walls[n][1]*1000,n,session)
    return true
end
function M.wall(player,item,p)
    local n = item:getActionId()==56222 and 56222 or item:getUniqueId()
    if item:getId()==cid(1946) then
        if n==8889 and active[n] then close(n,active[n])
        elseif not active[n] then item:transform(cid(1945)) end
        return true
    end
    local offer = n==8889 and at({32594,32214,9},2166)
    if (n==8889 and not offer) or not open(n,{offer or nil},item,coords(p)) then
        player:sendCancelMessage("There is something missing.")
    end
    return true
end
function M.drop(moved,tile,p)
    local n,id = tile:getActionId(),moved:getId()
    if (n==6413 and id==cid(1774)) or (n==6462 and (id==cid(6300) or id==cid(6301))) then
        if open(n,{moved}) then p:sendMagicEffect(2) end
    end
    return true
end
function M.merge(moved,_,p)
    local all,found = {},false
    for sid=2335,2341 do
        local part = at(coords(p),sid)
        if not part then return true end
        if moved:getId()==cid(sid) then found=true end
        all[#all+1]=part
    end
    if found and create(coords(p),2342) then
        consume(all)
        p:sendMagicEffect(CONST_ME_FIREAREA)
    end
    return true
end
local mosaic = {{32874,32263,14},{32875,32263,14},{32874,32264,14},{32875,32264,14}}
local function floorPieces(base)
    local pieces = {}
    for i,p in ipairs(mosaic) do
        pieces[i] = at(p,base+i)
        if not pieces[i] then return end
    end
    return pieces
end
-- Dreamer AID51061 asks for a fire field on this exact plate. The
-- donor 1492 maps to persistent 2123, but stock 3188 creates full
-- 2118 (PvP), converted by native combat to 21465 in no-PvP. Preserve
-- the donor ID and accept only these two authentic full-field variants.
local function matchDreamerElements(list)
    local parts={}
    for i,p in ipairs(list) do
        local obj=at(p) or (p[5] and at(p,p[5]))
        if not obj and i==3 and p[1]==32884 and p[2]==32270 and p[3]==14 and p[4]==1492 then
            local tile=Tile(pos(p))
            if tile then obj=tile:getItemById(21465) or tile:getItemById(2118) end
        end
        if not obj then return end
        parts[i]=obj
    end
    return parts
end
function M.puzzle(player,item)
    if item:getId()==cid(1946) then item:transform(cid(1945)) return true end
    local number=item:getActionId()
    local spec=puzzles[number]
    local n=spec[1]
    local parts
    if number==51061 and n==2223 then parts=matchDreamerElements(spec[2])
    else parts=match(spec[2]) end
    local p=portals[n]
    if not parts or at(p,1387) or not free(p) then return true end
    local rock,tiles=at(p,1355),floorPieces(3728)
    if n==2223 and (not rock or not tiles) then return true end
    local tp=create(p,1387)
    if not tp then return true end
    tp:setActionId(n)
    if n==2223 then
        rock:remove()
        for i,t in ipairs(tiles) do t:transform(cid(3732+i)) end
    end
    consume(parts)
    item:transform(cid(1946))
    return true
end
function M.cross(player,item)
    local n=item:getActionId()
    local dest=n==2222 and Position(32875,32274,14) or Position(32920,32296,13)
    if Tile(dest) and player:teleportTo(dest) then
        item:remove()
        dest:sendMagicEffect(12)
        if n==2223 then
            put(portals[n],1355)
            for i,t in ipairs(floorPieces(3732) or {}) do t:transform(cid(3728+i)) end
        end
    end
    return true
end
local entrance={32614,32482,9}
local cathedralDestination={32614,32483,9}
local cathedralSwitches={
    [6551]={33055,32487,13}, [6552]={33036,32507,13},
    [6553]={33077,32507,13}, [6554]={33089,32514,13},
    [6555]={33104,32514,13}, [6556]={33130,32489,13},
}
-- The physical map items retain their UIDs, but this downgraded engine's global
-- Item(uid) lookup does not resolve them. Bind only the six known map anchors.
local function cathedralSwitch(n)
    local p=cathedralSwitches[n]
    local t=p and Tile(pos(p))
    if not t then return nil end
    local found
    for _,obj in ipairs(t:getItems() or {}) do
        local uid,id=obj:getUniqueId(),obj:getId()
        if uid==n then
            if found or (id~=cid(1945) and id~=cid(1946)) then return nil end
            found=obj
        elseif id==cid(1945) or id==cid(1946) then
            -- An unexpected second lever at this anchor is ambiguous.
            return nil
        end
    end
    return found
end
local function cathedralPortal()
    local t=Tile(pos(entrance))
    if not t then return nil,false end
    local found
    for _,obj in ipairs(t:getItems() or {}) do
        if obj:getId()==cid(1387) then
            if found then return nil,false end
            found=obj
        end
    end
    return found,true
end
local cathedralMarker="angelion-cathedral-session"
local cathedralGeneration,cathedralActive=0,nil
local function ownCathedralPortal(tp,generation)
    return tp and tp:getId()==cid(1387) and tp.getDestination and
        tp:getDestination()==pos(cathedralDestination) and
        tp:getCustomAttribute(cathedralMarker)==generation
end
local function closeCathedral(generation)
    if cathedralActive~=generation then return end
    local tp,valid=cathedralPortal()
    -- Never touch an ambiguous/foreign replacement or its switches. A removed
    -- owned portal may still leave the six original switches needing reset.
    if not valid or (tp and not ownCathedralPortal(tp,generation)) then
        cathedralActive=nil
        return
    end
    if tp and not tp:remove() then return end
    cathedralActive=nil
    for n=6551,6556 do
        local switch=cathedralSwitch(n)
        if switch and switch:getId()==cid(1946) then switch:transform(cid(1945)) end
    end
end
function M.cathedral(player,item)
    if not item then return false end
    local uid=item:getUniqueId()
    if not cathedralSwitches[uid] then return false end
    local switches={}
    for n=6551,6556 do
        local switch=cathedralSwitch(n)
        if not switch then return false end
        switches[n]=switch
    end
    if switches[uid]~=item then return false end
    local tp,valid=cathedralPortal()
    if not valid then return false end
    if tp then return true end -- active or foreign portal: no new timer or switch mutation
    cathedralActive=nil -- if an external removal ended a session, invalidate its old callback
    local switch=switches[uid]
    if switch:getId()==cid(1946) then return switch:transform(cid(1945)) end
    if not switch:transform(cid(1946)) then return false end
    for n=6551,6556 do
        local current=cathedralSwitch(n)
        if not current or current:getId()~=cid(1946) then return true end
    end
    local function rollback(newPortal)
        if newPortal then newPortal:remove() end
        local current=cathedralSwitch(uid)
        if current and current:getId()==cid(1946) then current:transform(cid(1945)) end
        cathedralActive=nil
        return true
    end
    tp=create(entrance,1387)
    if not tp then return rollback() end
    cathedralGeneration=cathedralGeneration+1
    local generation=cathedralGeneration
    if tp:getId()~=cid(1387) or not tp.setDestination or not tp.getDestination or
        not tp:setDestination(pos(cathedralDestination)) or
        not tp:setCustomAttribute(cathedralMarker,generation) or
        not ownCathedralPortal(tp,generation) then return rollback(tp) end
    cathedralActive=generation
    local event=addEvent(closeCathedral,600000,generation)
    if not event or event==0 then return rollback(tp) end
    return true
end
local glass, south = {32739,32392,14}, {32739,32393,14}
function M.tapestry(_,item)
    if not at(south,6434) and create(south,6434) then item:remove() end
    return true
end
function M.mirror(player)
    local cloth=at(south,6434)
    if cloth and not at(glass,6434) and player:teleportTo(Position(32712,32392,13)) then
        local cover=create(glass,6434)
        if cover then cover:setActionId(39511) cloth:remove() end
    end
    return true
end
local function revert(p,sid,replacement)
    local obj=at(p,sid)
    if not obj then return end
    if not free(p) then addEvent(revert,1000,p,sid,replacement) return end
    if replacement then obj:transform(cid(replacement)) else obj:remove() end
end
function M.bush()
    local p={32478,31902,7}
    local rock=at(p,1304)
    if rock and at({32478,31906,7},2782) then
        rock:transform(cid(1385))
        addEvent(revert,45000,p,1385,1304)
    end
    return true
end
-- The old plate flags 1013 and 1014 also belong to Demon Oak. No reward is
-- implied here: the unmarked chests and the two old prize lists disagree.
local paradoxPlates={[11006]=32477,[11007]=32478,[11008]=32479,[11009]=32480}
function M.paradoxRoom(player,item)
    local aid=item:getActionId()
    local x=paradoxPlates[aid]
    if not x or item:getId()~=431 then return true end
    local p=Position(x,31900,1)
    local t=Tile(p)
    if t and t:getItemById(2472) and player:kv():scoped("angelion-paradox"):set("plate-"..aid,true) then
        p:sendMagicEffect(CONST_ME_EXPLOSIONAREA)
    end
    return true
end
-- A switch only owns the ladder that it created. Never remove stack position 1.
local marker="angelion-switch"
local function makeLadder(target,sid,switch)
    if at(target,sid) then return nil end
    local obj=create(target,sid)
    if obj and not obj:setCustomAttribute(marker,switch) then obj:remove() return nil end
    return obj
end
local function removeLadder(target,sid,switch)
    local obj=at(target,sid)
    if not obj or obj:getCustomAttribute(marker)~=switch then return true end
    return obj:remove()
end
function M.box(moved,tile,p)
    if tile:getId()~=431 or moved:getId()~=cid(1739) then return true end
    local ladder={32478,31904,5}
    if at(coords(p),1739) then makeLadder(ladder,1386,11004)
    else removeLadder(ladder,1386,11004) end
    return true
end
function M.paradoxCrate(player,item)
    if item:getId()~=cid(1945) or player:getStorageValue(10008)~=-1 then return true end
    local target={32479,31900,5}
    if at(target,1739) or not free(target) then return true end
    local crate=create(target,1739)
    if not crate then return true end
    if not item:transform(cid(1946)) or item:getId()~=cid(1946) then
        crate:remove()
        return true
    end
    player:setStorageValue(10008,1)
    return true
end
local poiStairs={32854,32321,11}
function M.poiDown(_,pad)
    if pad:getId()~=cid(426) then return true end
    local stairs=makeLadder(poiStairs,5543,51886)
    if stairs and (not pad:transform(cid(425)) or pad:getId()~=cid(425)) then stairs:remove() end
    return true
end
function M.poiUp(_,pad,p)
    if pad:getId()~=cid(425) or not free(coords(p)) then return true end
    if removeLadder(poiStairs,5543,51886) then pad:transform(cid(426)) end
    return true
end
function M.poiExplosion(player,pad)
    if pad:getId()==431 and player:getStorageValue(45114)==-1 then
        player:setStorageValue(45114,1)
        for y=32274,32279 do Position(32826,y,12):sendMagicEffect(4) end
    end
    return true
end
local stone,handle={32849,32282,10},{32850,32268,10}
function M.stone()
    if free(stone) and put(stone,1304) then
        local lever=at(handle,1946)
        if lever and lever:getActionId()==42880 then lever:transform(cid(1945)) end
    end
    return true
end
function M.openStone(_,item)
    if item:getId()==cid(1946) then return M.stone() end
    local obj=at(stone,1304)
    if obj and obj:remove() then item:transform(cid(1946)) end
    return true
end
function M.poi(player)
    local p={32826,32274,11}
    if player:teleportTo(Position(32826,32273,12)) and free(p) and not at(p,1285) and create(p,1285) then
        addEvent(revert,5000,p,1285)
    end
    return true
end
local function deliver(player,obj,key)
    if obj and player:addItemEx(obj,false)==RETURNVALUE_NOERROR then
        player:setStorageValue(key,1)
        player:sendTextMessage(MESSAGE_INFO_DESCR,"You have found a reward.")
        return true
    end
    if obj then obj:remove() end
    player:sendCancelMessage("You do not have enough room or capacity.")
    return false
end
-- TFS keeps only the first duplicate UID. AID 2000 still routes both map containers.
local splitChests={
    ["32130,32066,12"]={2473,3483,"fishing-rod"},
    ["32174,32149,11"]={4240,3300,"katana"}
}
function M.chest(player,item)
    local k=item:getUniqueId()
    local p=item:getPosition()
    -- AID 2000 owns both Lighthouse chests. Respect saves from either script.
    for uid,entry in pairs(lighthouse) do
        local pos=entry[1]
        local here=p.x==pos[1] and p.y==pos[2] and p.z==pos[3]
        if here or k==uid then
            if not here or k~=uid or item:getActionId()~=2000 or item:getId()~=2472
                or not item:isContainer() or item:getSize()~=1 then return false end
            local original=item:getItem(0)
            if not original or original:getId()~=entry[2] then return false end
            if player:getStorageValue(k)>0 or player:getStorageValue(entry[3])~=-1 then
                player:sendTextMessage(MESSAGE_INFO_DESCR,"It is empty.")
                return true
            end
            if deliver(player,original:clone(),k) then player:setStorageValue(entry[3],1) end
            return true
        end
    end
    local split=splitChests[table.concat({p.x,p.y,p.z},",")]
    if split then
        if item:getActionId()~=2000 or (k>0 and k<=65535 and k~=64111) or
            item:getId()~=split[1] or not item:isContainer() or item:getSize()~=1 then return false end
        local original=item:getItem(0)
        if not original or original:getId()~=split[2] then return false end
        local progress=player:kv():scoped("angelion-chests")
        if player:getStorageValue(64111)>0 or progress:get(split[3]) then
            player:sendTextMessage(MESSAGE_INFO_DESCR,"It is empty.")
            return true
        end
        local copy=original:clone()
        if not copy then return false end
        if not progress:set(split[3],true) then copy:remove() return false end
        if player:addItemEx(copy,false)~=RETURNVALUE_NOERROR then
            progress:remove(split[3])
            copy:remove()
            player:sendCancelMessage("You do not have enough room or capacity.")
        else
            player:sendTextMessage(MESSAGE_INFO_DESCR,"You have found a reward.")
        end
        return true
    end
    if k==64111 then return false end
    if k<1 or k>65535 or not item:isContainer() then return false end
    if player:getStorageValue(k)>0 then
        player:sendTextMessage(MESSAGE_INFO_DESCR,"It is empty.")
        return true
    end
    local count=item:getSize()
    if count==0 then return false end
    local prize
    if count==1 then prize=item:getItem(0):clone()
    else
        prize=Game.createItem(cid(count>8 and 1988 or 1987),1)
        for i=0,count-1 do
            if prize:addItemEx(item:getItem(i):clone())~=RETURNVALUE_NOERROR then
                prize:remove()
                return false
            end
        end
    end
    deliver(player,prize,k)
    return true
end
function M.key(player)
    if player:getStorageValue(10004)==-1 then
        local key=Game.createItem(cid(2089),1)
        if not key then return true end
        if not key:setActionId(3899) or key:getActionId()~=3899 then key:remove() return true end
        deliver(player,key,10004)
    end
    return true
end
-- Koshei: native QA V315 found the physical selectors but Item(uid) did not
-- resolve them globally. Restrict this repair to the nine donor map anchors.
local kosheiAnchors = {
    [4000]={33276,32444,8,3698,3697}, [4001]={33281,32442,8,3698,3697},
    [4002]={33286,32444,8,3698,3697}, [4003]={33278,32450,8,3698,3697},
    [4004]={33284,32450,8,3698,3697}, [4005]={33281,32447,8,7534,nil,true},
    [4006]={33273,32458,8,1742,7525}, [4007]={33273,32459,8,1743,7521},
    [4008]={33273,32457,9,7351,nil,true},
}
-- Dial and reset anchor types are observed native CIDs (flag true); other states use donor IDs.
local function kosheiAt(uid)
    local spec=kosheiAnchors[uid]
    local t=Tile(pos(spec))
    if not t then return nil end
    local found
    for k=0,t:getThingCount()-1 do
        local obj=t:getThing(k)
        if obj and obj:isItem() then
            local id,tag=obj:getId(),obj:getUniqueId()
            local compatible=id==(spec[6] and spec[4] or cid(spec[4])) or (spec[5] and id==cid(spec[5]))
            if tag==uid then
                if found or not compatible or obj:getActionId()~=0 or obj:getCount()~=1 then return nil end
                found=obj
            elseif compatible then return nil end
        end
    end
    return found
end
local function kosheiPreflight(item,uid,position)
    local anchor=kosheiAnchors[uid]
    if not item or item:getUniqueId()~=uid or item:getPosition()~=pos(anchor) or
        (position and Position(position)~=pos(anchor)) then return nil end
    local objects={}
    for n=4000,4008 do
        objects[n]=kosheiAt(n)
        if not objects[n] then return nil end
    end
    if item:getId()~=objects[uid]:getId() then return nil end
    return objects
end
local function kosheiChange(objects,changes)
    local attempted={}
    for _,entry in ipairs(changes) do
        local uid,target=entry[1],cid(entry[2])
        local object=objects[uid]
        local old=object:getId()
        if old~=target then
            attempted[#attempted+1]={uid,old}
            local ok=object:transform(target)
            local after=kosheiAt(uid)
            if not ok or not after or after:getId()~=target then
                -- Best effort rollback only for still-identifiable original anchors.
                -- Never retag a replacement, overwrite a foreign item, or create one.
                for i=#attempted,1,-1 do
                    local prev=attempted[i]
                    local original=kosheiAt(prev[1])
                    if original and original:getId()~=prev[2] then original:transform(prev[2]) end
                end
                return false
            end
        end
    end
    return true
end
function M.kosheiDial(player,item,position)
    local objects=kosheiPreflight(item,4005,position)
    if not objects then return false end
    local match=true
    for n=4000,4004 do
        local desired=(n==4000 or n==4003 or n==4004) and 3697 or 3698
        if objects[n]:getId()~=cid(desired) then match=false end
    end
    if not match then
        player:say("CRANK",TALKTYPE_MONSTER_SAY,false,{},Position(33281,32447,8))
        return true
    end
    if not kosheiChange(objects,{{4006,7525},{4007,7521}}) then return false end
    player:say("CLICK",TALKTYPE_MONSTER_SAY,false,{},Position(33275,32451,8))
    return true
end
function M.kosheiReset(player,item,position)
    local objects=kosheiPreflight(item,4008,position)
    if not objects then return false end
    return kosheiChange(objects,{{4000,3698},{4001,3698},{4002,3698},{4003,3698},
        {4004,3698},{4006,1742},{4007,1743}})
end

function M.pages(player,pages)
    if player:getStorageValue(14050)==-1 then
        local bag=Game.createItem(cid(1987),1)
        for _,text in ipairs(pages) do
            bag:addItem(cid(1951),1):setAttribute(ITEM_ATTRIBUTE_TEXT,text)
        end
        deliver(player,bag,14050)
    end
    return true
end
local nextParch=0
function M.parch(player)
    if player:getStorageValue(60999)<1 and os.time()>=nextParch then
        local bag=Game.createItem(cid(1987),1)
        for _,sid in ipairs({2165,2151,2230,2229,1951}) do bag:addItem(cid(sid),sid==2151 and 2 or 1) end
        if deliver(player,bag,60999) then
            nextParch=os.time()+1800
            for _,x in ipairs({33060,33066}) do
                for _,y in ipairs({31623,31627}) do Game.createMonster("Demon",Position(x,y,15),true) end
            end
        end
    end
    return true
end
function M.addon(player)
    if player:getStorageValue(4767)==-1 then
        player:addOutfit(335)
        player:addOutfit(336)
        player:setStorageValue(4767,1)
    end
    return true
end
function M.count(player)
    if player:getStorageValue(1889)~=22 then return true end
    local objects=match({{32777,31982,9,2199},{32779,31977,9,2199},{32781,31982,9,2199}})
    if not objects then player:sendCancelMessage("Place the three amulets on the altars.") return true end
    local p=Position(32780,31980,9)
    for _,mob in ipairs(Game.getSpectators(p,false,false,5,5,5,5)) do
        if mob:getName()=="The Count" then return true end
    end
    if Game.createMonster("The Count",p,true) then consume(objects) end
    return true
end
function M.pirate(player,item,p)
    local stonePos={32256,32790,7}
    if player:getStorageValue(1889)==26 and p.x==CONTAINER_POSITION and item:getId()==cid(2006)
       and free(stonePos) and not at(stonePos,1304) then
        local ghost=Game.createMonster("Pirate Ghost",Position(32257,32791,7),true)
        if ghost then
            if not create(stonePos,1304) then ghost:remove() return true end
            item:remove(1)
            player:setStorageValue(1889,27)
            addEvent(revert,20000,stonePos,1304)
        end
    else player:sendCancelMessage("Hold the quest vial and check your mission.") end
    return true
end
function M.cave(player)
    for _,mob in ipairs(Game.getSpectators(Position(32133,31147,2),false,false,4,4,4,4)) do
        if mob:isMonster() and mob:getName():lower()=="man in the cave" then
            player:teleportTo(Position(32131,31148,2))
            break
        end
    end
    return true
end
local function cushion(x,y)
    for sid=1686,1689 do
        local obj=at({x,y,9},sid)
        if obj then return obj,sid end
    end
end
local pillowExit={32826,32347,9}
function M.rotate(_,item,p)
    local row=item:getActionId()==5400
    local pieces,ids={},{}
    for i=0,5 do
        pieces[i],ids[i]=cushion(row and 32818+i or p.x,row and p.y or 32334+i)
        if not pieces[i] then return true end
    end
    local tp=at(pillowExit,1387)
    if tp and tp:getActionId()==5408 then tp:remove() end
    for i=0,5 do pieces[i]:transform(cid(ids[(i+5)%6])) end
    item:transform(cid(425))
    for x=0,5 do
        for y=0,5 do
            local _,sid=cushion(32818+x,32334+y)
            if sid~=1686+2*(x//3)+y//3 then return true end
        end
    end
    if not at(pillowExit,1387) then
        local exit=create(pillowExit,1387)
        if exit then exit:setDestination(Position(32764,32273,14)) exit:setActionId(5408) end
    end
    return true
end
function M.reset(_,item)
    if item:getActionId()~=5408 then item:transform(cid(426)) return true end
    item:remove()
    local ids={}
    for i=0,35 do table.insert(ids,1686+i%4) end
    for x=32818,32823 do
        for y=32334,32339 do
            local piece=cushion(x,y)
            if piece then piece:transform(cid(table.remove(ids,math.random(#ids)))) end
        end
    end
    return true
end
function M.elements(player,item)
    if item:getId()==cid(1946) then item:transform(cid(1945)) return true end
    local team={}
    local places={{33268,31830,11,"isSorcerer"},{33268,31838,11,"isDruid"},
                  {33272,31834,11,"isPaladin"},{33264,31834,11,"isKnight"}}
    local gifts=match({{33268,31829,11,8304},{33268,31839,11,8305},{33273,31834,11,8300},{33263,31834,11,8306}})
    local dest={{33263,31831,12},{33272,31831,12},{33263,31840,12},{33272,31840,12}}
    local center=Position(33267,31835,12)
    if not gifts or #Game.getSpectators(center,false,false,6,6,6,6)>0 then return true end
    for i,p in ipairs(places) do
        local member=Tile(pos(p)) and Tile(pos(p)):getTopCreature()
        if not member or not member:isPlayer() or not member[p[4]](member) or not free(dest[i]) then return true end
        team[i]=member
    end
    local boss=Game.createMonster("Lord of the Elements",center)
    if not boss then return true end
    for i,member in ipairs(team) do
        if not member:teleportTo(pos(dest[i])) then
            for j=1,i-1 do team[j]:teleportTo(pos(places[j])) end
            boss:remove()
            return true
        end
    end
    consume(gifts)
    item:transform(cid(1946))
    return true
end
-- Four Inquisition switches shield the twins' arena from ranged traps.
-- Both donor states are solid: railings permit projectiles, stone walls do not.
-- Only these exact AID anchors use this adapter; unrelated generic gates stay unchanged.
local inqShield={
    [12965]={anchor={33240,31722,11},wall=1050},
    [12966]={anchor={33224,31722,11},wall=1049},
    [12967]={anchor={33224,31734,11},wall=1050},
    [12968]={anchor={33240,31734,11},wall=1049},
}
local function inqShieldItem(p,ground,id,aid,empty)
    local t=Tile(pos(p))
    if not t or not t:getGround() or t:getGround():getId()~=ground then return nil end
    if empty and t:getCreatureCount()~=0 then return nil end
    local items=t:getItems() or {}
    if #items~=1 then return nil end
    local obj=items[1]
    local uid=obj:getUniqueId()
    if obj:getId()~=id or obj:getActionId()~=aid or obj:getCount()~=1 or
        (uid>0 and uid<=65535) or obj:getPosition()~=pos(p) then return nil end
    return obj
end
local function inqShieldSwitch(player,item,n)
    local spec=inqShield[n]
    local off,on=cid(1945),cid(1946)
    local oldLever=item:getId()
    if item:getActionId()~=n or item:getPosition()~=pos(spec.anchor) or
        (oldLever~=off and oldLever~=on) or
        inqShieldItem(spec.anchor,7350,oldLever,n,false)~=item then return true end
    local shielding=oldLever==off
    local changes={}
    for _,p in ipairs(gates[n]) do
        local railing,wall=cid(p[4]),cid(spec.wall)
        local old,new=shielding and railing or wall,shielding and wall or railing
        local obj=inqShieldItem(p,429,old,0,true)
        if not obj then
            player:sendCancelMessage("The mechanism is blocked.")
            return true
        end
        changes[#changes+1]={p=p,ground=429,aid=0,old=old,new=new,obj=obj,empty=true}
    end
    changes[#changes+1]={p=spec.anchor,ground=7350,aid=n,old=oldLever,
        new=shielding and on or off,obj=item,empty=false}
    local attempted={}
    for _,entry in ipairs(changes) do
        attempted[#attempted+1]=entry
        local ok,result=pcall(function() return entry.obj:transform(entry.new) end)
        local after=inqShieldItem(entry.p,entry.ground,entry.new,entry.aid,entry.empty)
        if not ok or not result or after~=entry.obj then
            -- Roll back only the original still-identifiable item; never create
            -- or remove unrelated map objects, and never expose a traversable gap.
            for i=#attempted,1,-1 do
                local e=attempted[i]
                local changed=inqShieldItem(e.p,e.ground,e.new,e.aid,e.empty)
                if changed==e.obj then
                    local restored=pcall(function() return changed:transform(e.old) end)
                    if not restored or inqShieldItem(e.p,e.ground,e.old,e.aid,e.empty)~=e.obj then
                        print("[Angelion] Inquisition shield rollback failed at "..e.p[1]..","..e.p[2]..","..e.p[3])
                    end
                elseif inqShieldItem(e.p,e.ground,e.old,e.aid,e.empty)~=e.obj then
                    print("[Angelion] Inquisition shield state changed at "..e.p[1]..","..e.p[2]..","..e.p[3])
                end
            end
            player:sendCancelMessage("The mechanism is blocked.")
            return true
        end
    end
    return true
end
function M.gate(player,item)
    local n=item:getUniqueId()
    if not gates[n] then n=item:getActionId() end
    if inqShield[n] then return inqShieldSwitch(player,item,n) end
    local group=gates[n]
    if item:getId()==cid(1945) then
        local pieces=match(group)
        if not pieces then player:sendCancelMessage("The mechanism is blocked.") return true end
        consume(pieces)
        item:transform(cid(1946))
    elseif n~=56267 and n~=13310 then
        for _,p in ipairs(group) do
            if not free(p) then player:sendCancelMessage("The passage is occupied.") return true end
        end
        for _,p in ipairs(group) do if not put(p) then return true end end
        item:transform(cid(1945))
    end
    return true
end
function M.portal(_,item)
    local dhq=item:getUniqueId()==45221
    local p=dhq and {33316,31591,15} or {32233,32276,9}
    local to=dhq and Position(33328,31592,14) or Position(32225,32275,10)
    local rock={33314,31592,15,1355}
    local tp=at(p,1387)
    if item:getId()==cid(1945) then
        if tp or not free(p) or (dhq and not at(rock)) then return true end
        tp=create(p,1387)
        if tp then
            tp:setDestination(to)
            if dhq then at(rock):remove() end
            item:transform(cid(1946))
        end
    elseif tp and tp:getDestination()==to and (not dhq or (free(rock) and put(rock))) then
        tp:remove()
        item:transform(cid(1945))
    end
    return true
end
function M.bridge(_,item)
    local uid=item:getUniqueId()
    local n=bridges[uid] and uid or item:getActionId()
    local before,after,cells,decor=table.unpack(bridges[n])
    local opening=item:getId()==cid(1945)
    if n==8933 and (not opening or not at({32800,32339,11},2016)) then return true end
    local parts=match(decor)
    if opening and not parts then return true end
    local floors={}
    for i,p in ipairs(cells) do
        if not free(p) then return true end
        floors[i]=Tile(pos(p)):getGround()
        if not floors[i] or floors[i]:getId()~=cid(opening and before or after) then return true end
    end
    if opening then consume(parts) end
    for _,ground in ipairs(floors) do ground:transform(cid(opening and after or before)) end
    if not opening then for _,p in ipairs(decor) do put(p) end end
    item:transform(cid(opening and 1946 or 1945))
    return true
end
function M.seals(player,item,points)
    if item:getId()==cid(1945) then
        for i=1,15 do
            if not at(points[i],1946) then player:sendCancelMessage("Check the fifteen switches.") return true end
        end
        local a,b=at(points[16],1304),at(points[17],1304)
        if a and b then consume({a,b}) item:transform(cid(1946)) end
    elseif free(points[16]) and free(points[17]) and put(points[16],1304) and put(points[17],1304) then
        item:transform(cid(1945))
    end
    return true
end
-- Giorox Paradox levels 2, 4 and 5. Keep the movement plate with the
-- same AID on floor 5 separate from the food lever on floor 4.
local riddles={
    [11002]={goal={32476,31904,6},x=32476,y=31900,items={1946,1946,1945,1945,1946,1945}},
    [11004]={goal={32478,31904,4},x=32476,y=31900,items={2682,2676,2679,2674,2681,2678},effect=12},
    [11005]={goal={32479,31904,3},x=32478,y=31903,items={2628,2634},effect=36,timed=true}
}
local cycle=0
local function expireLadder(goal,token)
    local obj=at(goal,1386)
    if not obj or obj:getCustomAttribute(marker)~=token then return end
    if not free(goal) then addEvent(expireLadder,1000,goal,token) return end
    obj:remove()
end
function M.riddle(_,item)
    local aid=item:getActionId()
    local spec=riddles[aid]
    local goal=spec.goal
    if item:getId()==cid(1946) then
        if not spec.timed and (not free(goal) or not removeLadder(goal,1386,aid)) then return true end
        item:transform(cid(1945))
        return true
    end
    if item:getId()~=cid(1945) or not free(goal) or at(goal,1386) then return true end
    local items,places={},{}
    for i,sid in ipairs(spec.items) do
        local point=Position(spec.x+i-1,spec.y,goal[3])
        local tile=Tile(point)
        if not tile then return true end
        local obj
        if spec.effect then obj=tile:getTopDownItem() else obj=tile:getItemById(cid(sid)) end
        if not obj or obj:getId()~=cid(sid) then return true end
        if spec.effect then
            local uid=obj:getUniqueId()
            if tile:getCreatureCount()>0 or obj:getActionId()~=0 or (uid>0 and uid<=65535) then return true end
        end
        items[i],places[i]=obj,point
    end
    cycle=cycle+1
    local token=spec.timed and ("11005-"..cycle) or aid
    local ladder=makeLadder(goal,1386,token)
    if not ladder then return true end
    if not item:transform(cid(1946)) or item:getId()~=cid(1946) then ladder:remove() return true end
    if spec.timed and not addEvent(expireLadder,45000,goal,token) then
        ladder:remove()
        item:transform(cid(1945))
        return true
    end
    if spec.effect then
        for i,obj in ipairs(items) do
            if not obj:remove(1) then
                ladder:remove()
                item:transform(cid(1945))
                for j=1,i-1 do Game.createItem(cid(spec.items[j]),1,places[j]) end
                return true
            end
        end
        for _,point in ipairs(places) do point:sendMagicEffect(spec.effect) end
    end
    return true
end
function M.voc(_,item)
    if item:getId()==cid(1946) then item:transform(cid(1945)) return true end
    local stands={{32673,32093,8,"isKnight"},{32673,32085,8,"isPaladin"},
                  {32669,32089,8,"isDruid"},{32677,32089,8,"isSorcerer"}}
    local offers=match({{32673,32094,8,2376},{32673,32083,8,2455},{32667,32089,8,2674},{32679,32089,8,2175}})
    if not offers then return true end
    local dest={{32671,32069,8},{32672,32069,8},{32671,32070,8},{32672,32070,8}}
    local team={}
    for i,p in ipairs(stands) do
        local member=Tile(pos(p)) and Tile(pos(p)):getTopCreature()
        if not member or not member:isPlayer() or member:getLevel()<20 or not member[p[4]](member)
            or not free(dest[i]) then return true end
        team[i]=member
    end
    for i,member in ipairs(team) do
        if not member:teleportTo(pos(dest[i])) then
            for j=1,i-1 do team[j]:teleportTo(pos(stands[j])) end
            return true
        end
    end
    consume(offers)
    item:transform(cid(1946))
    return true
end
return M

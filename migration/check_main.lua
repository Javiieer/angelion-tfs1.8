-- Run the generated key/quest doors together with main's actual item handlers.
local function noop() end
Storage={Quest={U7_24={ThePostmanMissions={Mission05=5,Mission08=8,Mission09=9}},
    U8_1={WhatAFoolishQuest={Questline=29,Contract=1}}}}
function Position(x,y,z)
    return {x=x,y=y,z=z,sendMagicEffect=noop,sendSingleSoundEffect=noop}
end
function table.contains(t,n)
    for _,v in ipairs(t) do if v==n then return true end end
    return false
end
function ItemType() return {setPersistentTransformFamily=function() return true end} end
local ids,positions={},{}
function Action()
    local obj={}
    local function bind(reg,key)
        assert(not reg[key] or reg[key]==obj,"overlapping action "..key)
        reg[key]=obj
    end
    function obj:id(...) for _,id in ipairs({...}) do bind(ids,id) end end
    function obj:position(p) bind(positions,table.concat({p.x,p.y,p.z},",")) end
    function obj:register() return true end
    return obj
end
dofile("data/lib/core/doors.lua")
dofile("data/scripts/actions/others/doors.lua")
for _,name in ipairs({"waldo_corpse","santa_letterbag","postman_present","foolish_contract"}) do
    dofile("data/scripts/actions/quests/angelion_"..name..".lua")
end
local p={storage={},sendTextMessage=noop,say=noop,getGroup=function() return {getAccess=noop} end}
function p:getPosition() return Position(1,1,7) end
function p:getStorageValue(k) return self.storage[k] or -1 end
function p:setStorageValue(k,v) self.storage[k]=v end
function p:addItem(id,n,drop)
    assert(not drop and n==1)
    if not self.full then self.gift=id return true end
end
function p:getItemCount() return self.count or 0 end
function p:teleportTo(pos) self.destination=pos return true end
local function item(id,pos)
    return {itemid=id,actionid=0,owner=p,getTopParent=function(self) return self.owner end,
        getPosition=function() return pos end,getId=function(self) return self.itemid end,
        getActionId=function(self) return self.actionid end,getUniqueId=function(self) return self.uid or 70001 end,
        isItem=function() return true end,transform=function(self,n) self.itemid=n return true end,
        remove=function(self) return not self.fail end}
end
for _,s in ipairs({{1644,32569,32023,6,5,4},{5113,32515,32248,8,8,3},{1644,32567,32023,6,9,4}}) do
    local pos=Position(s[2],s[3],s[4])
    for _,stage in ipairs({-1,0,1,s[6],s[6]+1}) do
        local door=item(s[1],pos)
        p.destination=nil
        p.storage[s[5]]=stage
        assert(ids[s[1]].onUse(p,door,pos,nil,pos))
        local pass=stage>=1 and stage<=s[6]
        assert((p.destination==pos)==pass and door.itemid==s[1]+(pass and 1 or 0))
    end
end
function Tile() return {getHouse=noop,hasFlag=noop,getCreatureCount=function() return 0 end} end
local mine=Position(32455,31967,14)
local gate=item(1644,mine)
gate.actionid=42535
ids[1644].onUse(p,gate,mine,nil,mine)
assert(gate.itemid==1644)
p.storage[42535]=1
ids[1644].onUse(p,gate,mine,nil,mine)
assert(gate.itemid==1645)
for _,n in ipairs({9113,9172}) do
    local key,door=item(n),item(6799,mine)
    door.actionid=3520
    ids[n].onUse(p,key,nil,door)
    assert(door.itemid==6799)
    key.actionid=3520
    ids[n].onUse(p,key,nil,door)
    assert(door.itemid==6796)
end
for _,s in ipairs({{"32569,32024,6",2472,5,3218},{"32514,32248,8",4240,8,3219},{"32567,32024,6",2472,9,3217}}) do
    local use=positions[s[1]].onUse
    local obj=item(s[2])
    p.gift=nil
    p.storage[s[3]]=1
    assert(not use(p,item(999)) and not p.gift)
    p.full=true
    assert(use(p,obj) and not p.gift and p.storage[s[3]]==1)
    p.full=false
    assert(use(p,obj) and p.gift==s[4] and p.storage[s[3]]==2)
    p.gift=nil
    assert(use(p,obj) and not p.gift)
end
local mail,target=item(3217),item(3221,Position(31948,31711,6))
mail.owner=nil
assert(not ids[3217].onUse(p,mail,nil,target) and mail.itemid==3217)
mail.owner=p
assert(ids[3217].onUse(p,mail,nil,target) and mail.itemid==2859 and p.storage[9]==3)
local pen,contract=item(127),item(129)
p.storage[29],p.storage[1]=29,1
contract.owner=nil
assert(not ids[127].onUse(p,pen,nil,contract))
contract.owner=p
pen.fail=true
assert(not ids[127].onUse(p,pen,nil,contract) and contract.itemid==129)
pen.fail=false
assert(ids[127].onUse(p,pen,nil,contract) and contract.itemid==128)
-- With the XML profile, the Crystal quest table is absent. Keep its handlers out.
Storage={}
ids,positions={},{}
for _,name in ipairs({"waldo_corpse","santa_letterbag","postman_present"}) do
    dofile("data/scripts/actions/quests/angelion_"..name..".lua")
end
assert(next(ids)==nil and next(positions)==nil)
dofile("data/scripts/actions/others/doors.lua")
for _,s in ipairs({{1644,32569,32023,6},{5113,32515,32248,8},{1644,32567,32023,6}}) do
    local pos=Position(s[2],s[3],s[4])
    local door=item(s[1],pos)
    p.destination=nil
    ids[s[1]].onUse(p,door,pos,nil,pos)
    assert(not p.destination and door.itemid==s[1])
end
print("OK R5: XML profile without Crystal Postman storages")
print("OK integration: Postman gates, rewards and ownership, Sam, both keys and contract rollback")

-- Execute both native registration loops with the generated XML-only hooks.
local steps,exits={},{}
function MoveEvent()
    local event={}
    function event:id(n)
        local reg=self.onStepIn and steps or exits
        assert(not reg[n])
        reg[n]=assert(self.onStepIn or self.onStepOut)
    end
    function event:register() return true end
    return event
end
dofile("data/scripts/movements/others/closing_door.lua")
local tile={getHouse=function(t) return t.house end,hasFlag=function(t) return t.pz end,
    getCreatureCount=function(t) return t.busy and 1 or 0 end,
    queryAdd=function() return 0 end,getThingCount=function() return 1 end}
function Tile() return tile end
RETURNVALUE_NOERROR,RETURNVALUE_NOTENOUGHROOM=0,1
doRelocate=noop
function p:getPlayer() return self end
function p:isPzLocked() return true end
function p:teleportTo(dest)
    if self.blocked then return false end
    self.destination=dest
    return true
end
local total,public,postal=0,0,0
local ranks={}
function p:kv()
    return {scoped=function(_,scope)
        assert(scope=="angelion-orders")
        return {get=function(_,key) return ranks[key] end}
    end}
end
for key,entry in pairs(r6.doors) do
    local aid,closed,open,mailbox=table.unpack(entry)
    if closed~=5745 then
        local x,y,z=key:match("(%d+),(%d+),(%d+)")
        local pos=Position(tonumber(x),tonumber(y),tonumber(z))
        local from=Position(pos.x-1,pos.y,pos.z)
        local door=item(closed,pos)
        door.actionid=aid
        local use=assert(ids[closed]).onUse
        for _,stage in ipairs({-1,0,1}) do
            p.destination=nil
            p.storage[aid]=stage
            ranks={}
            if aid==15005 or aid==15006 then ranks[aid==15005 and "15004" or "15003"]=stage==1 and 4 or 0 end
            local allow=not mailbox and (aid==100 or stage>0)
            assert(use(p,door,pos,nil,pos))
            assert(door.itemid==(allow and open or closed) and (p.destination==pos)==allow)
            door.itemid=open
            p.destination=nil
            assert(steps[open](p,door,pos,from)==allow)
            assert((p.destination==from)==not allow)
            assert(exits[open](p,door,pos,from) and door.itemid==closed)
        end
        if mailbox then
            postal=postal+1
            -- Simulate the Crystal namespace with local test keys only.
            local post={Rank=21,Door=22}
            for _,case in ipairs({{nil,5,1,false},{{Rank=21},5,1,false},{{Door=22},5,1,false},
                    {post,-1,-1,false},{post,4,1,false},{post,5,-1,false},{post,5,0,false},
                    {post,5,2,false},{post,6,1,false},{post,5,1,true}}) do
                Storage=case[1] and {Quest={U7_24={ThePostmanMissions=case[1]}}} or nil
                p.storage[21],p.storage[22],p.destination=case[2],case[3],nil
                local pass=case[4]
                assert(use(p,door,pos,nil,pos))
                assert((p.destination==pos)==pass and door.itemid==(pass and open or closed))
                door.itemid=open
                p.destination=nil
                assert(steps[open](p,door,pos,from)==pass)
                assert((p.destination==from)==not pass)
                assert(exits[open](p,door,pos,from) and door.itemid==closed)
            end
        end
        for _,field in ipairs({"busy","house","pz"}) do
            tile[field]=true
            p.destination=nil
            use(p,door,pos,nil,pos)
            assert(door.itemid==closed and not p.destination)
            tile[field]=nil
        end
        door.uid=55
        use(p,door,pos,nil,pos)
        assert(door.itemid==closed)
        door.uid=nil
        door.actionid=aid+1
        use(p,door,pos,nil,pos)
        assert(door.itemid==closed)
        door.actionid=aid
        p.blocked=true
        use(p,door,pos,nil,pos)
        assert(door.itemid==closed)
        p.blocked=false
        total=total+1
        Storage={}
        if aid==100 and not mailbox then public=public+1 end
    end
end
assert(total==113 and public==77 and postal==20)
print("OK R6: 20 mailbox doors require Archpostman rank 5 and Door 1 on use and step")
-- No Crystal storage table is present here. Even progress in an unrelated
-- storage must not unlock a door that belongs to the Postman handlers.
for _,s in ipairs({{5114,32515,32248,8},{1645,32567,32023,6},{1645,32569,32023,6}}) do
    local pos,from=Position(s[2],s[3],s[4]),Position(1,2,3)
    local door=item(s[1],pos)
    door.actionid=100
    p.storage[100]=1
    assert(not steps[s[1]](p,door,pos,from) and p.destination==from)
end
print("OK R6: 113 quest doors, use, entry, closing, restrictions, rollback and Postman M05/08/09")

assert(load(originalWindows,"@donor/windows.lua"))()
assert(onUse(1,{itemid=5305})==false)
dofile("data/scripts/actions/others/windows.lua")
assert(not ids[5304])
ACCOUNT_TYPE_GAMEMASTER=4
function p:getTile() return {getHouse=function() return self.house end} end
function p:getAccountType() return self.role or 1 end
p.addAchievementProgress=noop
local count=0
for k,v in pairs(r6.windows) do
    local id=tonumber(k)
    local window=item(id)
    local use=assert(ids[id]).onUse
    tile.house,p.house,p.role=8,12,1
    assert(not use(p,window,Position(20,21,7)) and window.itemid==id)
    p.house=8
    assert(use(p,window,Position(20,21,7)) and window.itemid==v)
    p.house,p.role=12,4
    assert(ids[v].onUse(p,window,Position(20,21,7)) and window.itemid==id)
    tile.house=nil
    p.role=1
    assert(use(p,window,Position(20,21,7)) and window.itemid==v)
    count=count+1
end
assert(count==60)
print("OK R6: 60 native window transforms, house restrictions, GM access and donor no-op 5305")

-- /cliport stays on the engine's existing account and access gates.
do
    local command
    function TalkAction(word)
        assert(word=="/cliport" and not command)
        command={separator=noop,register=noop,access=function(t,b) t.staff=b end,
            accountType=function(t,n) t.rank=n end}
        return command
    end
    CONDITION_CLIPORT,CONDITIONID_DEFAULT,CONDITION_PARAM_TICKS='cliport','default','ticks'
    function Condition(kind,sub)
        assert(kind==CONDITION_CLIPORT and sub==CONDITIONID_DEFAULT)
        return {setParameter=function(_,k,v) assert(k==CONDITION_PARAM_TICKS and v==-1) end}
    end
    function p:getCondition(kind,sub)
        assert(kind==CONDITION_CLIPORT and sub==CONDITIONID_DEFAULT)
        return self.cliport
    end
    function p:addCondition(obj) self.cliport=obj end
    function p:removeCondition() self.cliport=nil end
    p.sendCancelMessage,p.isInGhostMode=noop,noop
    local effects=0
    function p:getPosition() return {sendMagicEffect=function() effects=effects+1 end} end
    dofile("data/scripts/talkactions/god/navigation/cliport.lua")
    assert(command.staff and command.rank==6)
    command.onSay(p)
    assert(p.cliport and effects==1)
    command.onSay(p)
    assert(not p.cliport and effects==1)
end
print("OK R6: native cliport registration and toggle")

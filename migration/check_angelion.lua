-- Run actual generated callbacks under Lua 5.5, with doubles for the TFS API.
local handlers, creatures, players = {}, {}, {}
local function event(kind)
    local e = {}
    function e:tileItem(value) self.tile=value end
    function e:type(value) self.kind=value end
    function e:uid(n) self.key='uid'..n end
    function e:aid(n) self.key='aid'..n end
    function e:register()
        local key = (self.kind or kind)..self.key
        assert(not handlers[key], key)
        handlers[key] = assert(self.onUse or self.onStepIn or self.onStepOut or self.onAddItem or self.onRemoveItem)
        return true
    end
    return e
end
function Action() return event('use') end
function MoveEvent() return event() end
function CreatureEvent(name)
    local e = {register=function() return true end,interval=function() end}
    creatures[name] = e
    return e
end
GlobalEvent = CreatureEvent
function Player(id) return players[id] end
function Position(x,y,z)
    if type(x)=='table' then return Position(x.x,x.y,x.z) end
    return {x=x,y=y,z=z,sendMagicEffect=function() end}
end
local roomOccupants = {}
local function mockOccupant(name, summoned)
    return {isMonster=function() return true end, getName=function() return name end,
        getMaster=function() return summoned and {} or nil end}
end
function Tile(pos)
    return {
        getCreatureCount=function() return occupied and 1 or #roomOccupants end,
        getCreatures=function()
            if occupied then return {{isMonster=function() return false end}} end
            return roomOccupants
        end
    }
end
function pushThing(item) return {itemid=item:getId(),uid=item:getUniqueId(),actionid=item:getActionId()} end
function doTeleportThing(id,pos) return Player(id):teleportTo(pos) end
function doPlayerSetTown(id,town) Player(id).town=town end
function doSendMagicEffect() end
function getCreaturePosition(id) return Player(id).pos end
function getPlayerStorageValue(id,k) return Player(id):getStorageValue(k) end
function setPlayerStorageValue(id,k,v) return Player(id):setStorageValue(k,v) end
function doPlayerAddItem(id,item) return item end
function doPlayerRemoveItem() end
function doTransformItem() end
function getPlayerItemCount() end
function doCreatureSay() end
function isPlayer(id) return Player(id) ~= nil end
TRUE, FALSE = true,false
ITEM_ATTRIBUTE_TEXT, RETURNVALUE_NOERROR = 1,0
local serial = 200
Game = {}
function Game.createMonster(name)
    serial=serial+1
    local id=serial
    return {getId=function() return id end, remove=function() end}
end
function Game.createItem(id)
    local t={id=id, children={}}
    function t:getId() return self.id end
    function t:getCount() return self.count or 1 end
    function t:getTopParent() return self.owner end
    function t:setAttribute(_,text) self.text=text end
    function t:setActionId(aid) self.aid=aid end
    function t:isContainer() return true end
    function t:addItem(i,n)
        local nested=Game.createItem(i)
        nested.count=n
        table.insert(self.children,nested)
        return nested
    end
    function t:remove() self.removed=true end
    return t
end
local function player(id)
    local p = {s={},grants=0,pos=Position(1,2,3),money=0,exp=0,inventory={}}
    local currencyWorth = {[3031]=1,[3035]=100,[3043]=10000}
    players[id]=p
    function p:getId() return id end
    function p:getPlayer() return self end
    function p:isPlayer() return true end
    function p:getSex() return 1 end
    function p:addOutfitAddon() self.outfit=true end
    function p:getPosition() return self.pos end
    function p:teleportTo(pos) self.pos=pos return true end
    function p:getStorageValue(k) assert(k) return self.s[k] or -1 end
    function p:setStorageValue(k,v) self.s[k]=v end
    function p:addMoney(n) self.money=self.money+n return true end
    function p:getItemCount(item) return self.inventory[item] or 0 end
    function p:getFreeCapacity() return self.full and 0 or 10000000 end
    function p:isPersistenceQuarantined() return self.quarantined == true end
    function p:quarantinePersistence() self.quarantined=true end
    function p:removeItem(item,n)
        if self:getItemCount(item)<n then return false end
        self.inventory[item]=self:getItemCount(item)-n
        if currencyWorth[item] then self.money=self.money-n*currencyWorth[item] end
        return true
    end
    function p:addExperience(n) self.exp=self.exp+n end
    function p:sendCancelMessage() end
    function p:sendTextMessage() end
    function p:say() end
    function p:addItemExact(item,n)
        if self.full then return false end
        self.grants=self.grants+1
        self.inventory[item]=self:getItemCount(item)+n
        if currencyWorth[item] then self.money=self.money+n*currencyWorth[item] end
        self.id,self.n=item,n
        return true
    end
    function p:addItemEx(item,drop)
        assert(drop==false)
        if self.full then return 1 end
        self.gift=item
        item.owner=self
        self:addItemExact(item.id,1)
        return 0
    end
    return p
end
dofile('data/angelion/bridge.lua')
local env = Angelion18.environment()
assert(env.doPlayerAddItem(7,2160)==3043 and doPlayerAddItem(7,2160)==2160)
dofile('data/scripts/angelion/events.lua')
dofile('data/scripts/angelion/hunting.lua')
local function invoke(row,p,wrong)
    local a=row.anchors[1]
    local pos=Position(table.unpack(a[1]))
    local obj={getId=function() return a[2] end,
        getActionId=function() return row.selector=='aid' and row.number or 0 end,
        getUniqueId=function() return row.selector=='uid' and row.number or 0 end}
    if wrong then pos.z=pos.z+1 end
    local fn=assert(handlers[row.kind:lower()..row.selector..row.number])
    return fn(p,obj,pos,p.pos,pos)
end
local index, groups = {}, {}
local count = 0
for _, row in ipairs(entries) do
    index[row.kind..row.number]=row
    local prize=row.reward
    if prize then
        local p=player(1)
        if prize.arena then
            invoke(row,p)
            assert(p.grants==0)
            p.s[42355]=prize.arena
        end
        assert(not invoke(row,p,true))
        p.full=true
        assert(invoke(row,p) and not p.s[prize.key] and p.grants==0)
        p.full=false
        assert(invoke(row,p) and p.s[prize.key]==1)
        assert(p.id==prize.item and p.n==prize.count)
        if prize.text then assert(prize.text==p.gift.text) end
        if prize.aid then assert(prize.aid==p.gift.aid) end
        if prize.contents then assert(#p.gift.children==#prize.contents) end
        if prize.outfit then assert(p.outfit) end
        assert(invoke(row,p) and p.grants==1)
        local prior=groups[prize.key]
        if prior then assert(invoke(row,prior) and prior.grants==1) end
        groups[prize.key]=p
        count=count+1
    end
    if row.file:find('/Hometown/') then
        local p=player(1)
        invoke(row,p)
        -- Original Port Hope and Svargrond scripts land near their temple.
        local town=assert(towns[p.town],row.file)
        if row.number==30031 then assert(p.town==8) town={32595,32744,6} end
        if row.number==30032 then assert(p.town==12) town={32213,31133,7} end
        assert(town[1]==p.pos.x and town[2]==p.pos.y and town[3]==p.pos.z,row.file)
    end
end
local p=player(1)
p.s[61905]=1
invoke(index.Use61906,p)
assert(p.grants==0)
for level=0,2 do
    p.s[42351]=1
    for room=0,9 do
        local row=index['StepIn'..(42300+room)]
        invoke(row,p)
        local id=serial
        local kill=creatures.AngelionArenaKill.onKill
        local key=42300+10*level+room
        kill(p,{getId=function() return id+1 end})
        assert(not p.s[key])
        kill(p,{getId=function() return id end})
        assert(p.s[key]==1,key)
    end
    invoke(index.StepIn42310,p)
    assert(p.s[42355]==level+1)
end

KeywordHandler,FocusModule={new=function() return {} end},{new=function() return {} end}
NpcSystem={parseParameters=function() end}
CALLBACK_MESSAGE_DEFAULT=9
local handler={isFocused=function() return true end, say=function() end,addModule=function() end}
function handler:setCallback(key,fn) if key==9 then self.talk=fn end end
NpcHandler={new=function() return handler end}
function msgcontains(text,word) return text==word end
dofile('data/npc/scripts/angelion/killinginthenameof.lua')
p=player(1)
local function talk(msg) handler.talk(1,1,msg) end
local function hunt(name,master)
    creatures.AngelionHunt.onKill(p,{isMonster=function() return true end,
        getName=function() return name end,getMaster=function() return master end})
end
for n,t in ipairs(Angelion18.tasks) do
    local name=next(t.monsters)
    talk('report')
    assert(not p.s[t.started])
    talk('task')
    assert(p.s[t.started]==1 and p.s[t.total]==0)
    hunt(name,true)
    hunt('Unrelated monster')
    assert(p.s[t.total]==0)
    for monster,key in pairs(t.monsters) do
        hunt(monster)
        assert(p.s[key]==1,monster)
    end
    talk('report')
    assert(p.s[64521]==n)
    p.s[t.total]=t.limit-1
    hunt(name)
    hunt(name)
    assert(p.s[t.total]==t.limit)
    if t.journal then assert(p.s[t.journal]==t.limit,t.journal) end
    local money,exp=p.money,p.exp
    talk('report')
    talk('report')
    assert(p.s[t.started]==2 and p.s[64521]==n+1)
    assert(p.money==money+(t.money or 0) and p.exp==exp+(t.experience or 0))
    if t.boss then
        local row=index['StepIn'..t.boss]
        local stranger=player(77)
        local created=serial
        invoke(row,stranger)
        occupied=true
        invoke(row,p)
        assert(serial==created and not stranger.s[t.boss+100] and p.s[t.boss+100]==1)
        occupied=false
        if t.boss == 14003 then
            roomOccupants={mockOccupant('Necromancer', true)}
            invoke(row,p)
            assert(serial==created and p.s[t.boss+100]==1)
            roomOccupants={mockOccupant('Necropharus', false)}
            invoke(row,p)
            assert(serial==created and p.s[t.boss+100]==1)
            roomOccupants={mockOccupant('Necromancer', false),mockOccupant('Necromancer', false),mockOccupant('Necromancer', false),mockOccupant('Necromancer', false)}
        end
        local create,teleport=Game.createMonster,p.teleportTo
        local removed=false
        Game.createMonster=function() return {remove=function() removed=true end} end
        p.teleportTo=function(_,_,forced) return forced==true end
        invoke(row,p)
        assert(removed and p.s[t.boss+100]==1)
        Game.createMonster,p.teleportTo=create,teleport
        invoke(row,p)
        invoke(row,p)
        assert(p.s[t.boss+100]==2 and serial==created+1)
        if t.boss==14003 then assert(#roomOccupants==4);roomOccupants={} end
    end
end
assert(p.s[65535]==1 and p.s[14503]==1 and p.s[14501]==p.s[32150])
print('OK',count,'rewards, 30 tasks, 3 arena levels, towns')

do
    local originalTile=Tile
    local flags,walker={},player(50)
    function walker:kv()
        return {scoped=function(_,scope)
            assert(scope=="angelion-paradox")
            return {set=function(_,k,v) flags[k]=v return true end}
        end}
    end
    walker.s[1013],walker.s[1014]=9,12
    for aid=11006,11009 do
        local row=index['StepIn'..aid]
        assert(#row.anchors==3)
        local key='plate-'..aid
        for _,anchor in ipairs(row.anchors) do
            local plate={kind=row.kind,selector=row.selector,number=aid,anchors={anchor}}
            flags[key]=nil
            Tile=function() return nil end
            invoke(plate,walker)
            assert(not flags[key])
            Tile=function(pos)
                assert(pos.x==32477+aid-11006 and pos.y==31900 and pos.z==1)
                return {getItemById=function(_,id) return id==2472 end}
            end
            invoke(plate,walker,true)
            assert(not flags[key])
            invoke(plate,walker)
            assert(flags[key] and walker.grants==0 and walker.s[1013]==9 and walker.s[1014]==12)
        end
    end
    Tile=originalTile
    print('OK R4: 12 Paradox plates, no Demon Oak mutation or implicit reward')
end
for _,s in ipairs({{62375,32886,32632,11},{62376,32892,32632,11},{62377,32858,32666,9}}) do
    local row=index['StepIn'..s[1]]
    local walker=player(44)
    local from=walker.pos
    invoke(row,walker)
    assert(walker.pos==from)
    walker.s[62378]=1
    invoke(row,walker,true)
    assert(walker.pos==from)
    local step=walker.teleportTo
    local bounced=false
    function walker:teleportTo(to,forced)
        if not forced then return false end
        bounced=to==from
        return true
    end
    invoke(row,walker)
    assert(bounced and walker.s[62378]==1)
    walker.teleportTo=step
    invoke(row,walker)
    assert(walker.pos.x==s[2] and walker.pos.y==s[3] and walker.pos.z==s[4])
end
print('OK R4: three Banuta routes, failed boss entry and single-use permits')
-- Old boss flags are not interchangeable with the UID-based access tokens.
for _,s in ipairs({{14505,16693,16694},{14506,16730,16733}}) do
    local actor=player(81)
    local row=index['StepIn'..s[1]]
    local before=serial
    actor.s[s[2]]=1
    invoke(row,actor)
    assert(serial==before and not actor.s[s[1]] and not actor.s[s[3]])
    actor.s[s[1]]=1
    occupied=true
    invoke(row,actor)
    assert(serial==before and actor.s[s[1]]==1)
    occupied=false
    invoke(row,actor)
    invoke(row,actor)
    assert(serial==before+1 and actor.s[s[1]]==2 and not actor.s[s[3]])
end
print('OK R5: no implicit access for Demodras or Tiquandas Revenge')
local team, monsters, busy = {}, {}, false
local blockedSpawn, relocatedSpawn = false, false
local closedGate, lockedGate, openGate = Angelion18.client(5108), Angelion18.client(5107), Angelion18.client(5109)
local missingGate, failedGate = false, false
local gateDoor={id=lockedGate,getId=function(self) return self.id end,transform=function(self,id) if not failedGate then self.id=id end end}
function Game.getSpectators() return busy and {p} or {} end
function Monster(id) return monsters[id] end
function Game.createMonster(name,pos)
    serial=serial+1
    local id=serial
    local actual=relocatedSpawn and pos.x==33221 and Position(33222,31659,13) or pos
    monsters[id]={getId=function() return id end, getName=function() return name end,
        getPosition=function() return actual end, remove=function() monsters[id]=nil end}
    return monsters[id]
end
function Tile(pos)
    return {getTopCreature=function() return pos.y==31671 and team[pos.x] or nil end,
        hasProperty=function() return blockedSpawn and pos.x==33221 and pos.y==31657 end,
        getItemById=function(_,id) if pos.x==33225 and pos.y==31659 and not missingGate and gateDoor.id==id then return gateDoor end end}
end
local lever={id=2772,getId=function(self) return self.id end,transform=function(self,id) self.id=id end}
local start=dofile('data/angelion/Use/quests/annihilator.lua')
start(p,lever)
assert(not next(monsters) and gateDoor.id==lockedGate)
for i=1,4 do
    local member=player(i)
    function member:getLevel() return 100 end
    team[33226-i]=member
end
missingGate=true
start(p,lever)
assert(lever.id==2772 and not next(monsters) and gateDoor.id==lockedGate)
missingGate=false
blockedSpawn=true
start(p,lever)
assert(lever.id==2772 and not next(monsters))
blockedSpawn=false
relocatedSpawn=true
start(p,lever)
assert(lever.id==2772 and not next(monsters))
relocatedSpawn=false
failedGate=true
start(p,lever)
assert(lever.id==2772 and not next(monsters) and gateDoor.id==lockedGate)
for i=1,4 do assert(team[33226-i].pos.x==33226-i and team[33226-i].pos.y==31671) end
failedGate=false
start(p,lever)
local amount=0
for _ in pairs(monsters) do amount=amount+1 end
assert(lever.id==2773 and amount==6 and gateDoor.id==closedGate)
busy=true
start(p,lever)
assert(lever.id==2773 and next(monsters))
busy=false
start(p,lever)
assert(lever.id==2772 and not next(monsters))
gateDoor.id=openGate
start(p,lever)
assert(lever.id==2773 and gateDoor.id==closedGate)
start(p,lever)
assert(lever.id==2772 and not next(monsters))
p=player(1)
p.s[17935]=2
p.full=true
invoke(index.Use24150,p)
assert(p.s[17935]==2)
p.full=false
invoke(index.Use24150,p)
invoke(index.Use24150,p)
assert(p.grants==1 and p.s[17935]==3)
dofile('data/npc/scripts/angelion/bank.lua')
function p:getBankBalance() return 10 end
function p:depositMoney(n) self.bank=(self.bank or 0)+n return true end
function p:withdrawMoney(n) self.bank=self.bank-n return true end
talk('deposit 4')
talk('yes')
talk('yes')
assert(p.bank==4)
talk('withdraw 2')
talk('yes')
assert(p.bank==2)
talk('deposit 0')
talk('yes')
assert(p.bank==2)
print('OK Annihilator, Lazaran, bank confirmations')
assert(load(load_source('check_mechanisms.lua')))({handlers,index,player,testTiles,testWalls,testPuzzles,testPortals,creatures})

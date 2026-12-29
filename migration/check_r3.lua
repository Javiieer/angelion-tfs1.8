-- Offline doubles for the actual generated modules. No clients or live services.
local function noop() end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local now,timer=1000
os.time=function() return now end
function addEvent(fn,delay) eq(delay,125) timer=fn return 1 end
DIRECTION_EAST,DIRECTION_NORTHWEST=1,4
function Position(x,y,z)
    if type(x)=="table" then return Position(x.x,x.y,x.z) end
    return {x=x,y=y,z=z,sendMagicEffect=noop,
        getNextPosition=function(self,d,n) eq(d,1) self.x=self.x+(n or 1) return self end,
        isInRange=function(self,a,b) return self.x>=a.x and self.x<=b.x end}
end
local occupied=false
function Tile(p)
    if not p or p.x==0 then return nil end
    return {getCreatureCount=function() return occupied and 1 or 0 end,
        getHouse=noop,hasFlag=function() return false end}
end
local p={storage={},voc=0,pos=Position(10,11,7)}
function Player(id) if id==7 then return p end end
function p:isPlayer() return true end
function p:getVocation() return {getId=function() return self.voc end} end
function p:getPosition() return self.pos end
function p:hasFlag() return self.exempt end
function p:getStorageValue(k) return self.storage[k] or -1 end
function p:setStorageValue(k,v) self.storage[k]=v return true end
function p:teleportTo(dest)
    if self.blocked and dest.x~=10 then return false end
    self.pos=dest return true
end
p.sendTextMessage,p.sendCancelMessage,p.say=noop,noop,noop
function p:isPzLocked() return false end
local flags={}
local kv={}
function kv:scoped(name) self.name=name return self end
function kv:get(name) return flags[name] end
function kv:set(name,v) if self.fail then return false end flags[name]=v return true end
function kv:remove(name) flags[name]=nil end
function p:kv() return kv end
function getPlayerStorageValue(id,k) return Player(id):getStorageValue(k) end
function setPlayerStorageValue(id,k,v) return Player(id):setStorageValue(k,v) end
doPlayerAddItem,doTransformItem,doPlayerRemoveItem,getPlayerItemCount=noop,noop,noop,noop
dofile("data/angelion/bridge.lua")
local reads,frees,offset=0,0,0
db={storeQuery=function(q)
    reads=reads+1
    if q=="empty" then return false end
    offset=0
    return reads
end}
result={getNumber=function(id,field) return 77 end,getString=function() return "row" end,
    getStream=function() return "bytes" end,next=function() offset=offset+1 return offset<3 end,
    free=function() frees=frees+1 return true end}
local api=Angelion18.environment()
local rows=api.db.getResult("SELECT test")
eq(rows:getDataInt("col"),77)
eq(rows:getDataString("col"),"row")
eq(rows:getDataStream("col"),"bytes")
eq(rows:numRows(),3)
eq(reads,2)
eq(rows:getRows(true),3)
eq(frees,2)
assert(not rows:free() and not db.getResult)
eq(api.db.getResult("empty"):getRows(),0)
Game={convertIpToString=function(n)
    return string.format("%d.%d.%d.%d",n&255,(n>>8)&255,(n>>16)&255,n>>24)
end}
for _,addr in ipairs({"127.0.0.1","192.0.2.*","192.0.2.1:255.255.255.128"}) do
    eq(api.doConvertIntegerToIp(api.doConvertIpToInteger(addr)),addr)
end
eq(api.doRevertIp("127.0.0.1"),"1.0.0.127")
eq(api.doConvertIpToInteger("192.0.2.300"),0)
local a=api.createClass()
local b=api.createClass(a)
a:setAttributes({cost=9})
local obj=b:new()
assert(obj:isa(a) and obj:isa(b) and not obj:isa(api.createClass()))
eq(obj.cost,9)
local progress=0
api.createThread(function() progress=1 api.wait(125) progress=2 end)
eq(progress,1) timer() eq(progress,2)
assert(not api.createThread("return 42"))
eq(api.Storage.DemonOak.Done,1010)
eq(api.WARINFO_LIMIT,2)
api.Storage.DemonOak.Done=3
eq(Angelion18.environment().Storage.DemonOak.Done,1010)
assert(api.isRookie(7))
p.voc=8
assert(api.isKnight(7) and not api.isRookie(7) and not api.isKnight(8))
eq(api.getDirectionTo(Position(5,6,7),Position(4,5,7)),4)
eq(api.getPositionByDirection(Position(4,5,7),1,3).x,7)
eq(api.getDistanceBetween(Position(3,1,7),Position(5,3,8)),17)
eq(#api.getArea(p.pos,2,1),15)
assert(api.isInRange(p.pos,Position(9,10,7),Position(11,12,7)))
assert(api.doComparePositions(p.pos,Position(10,11,7)))
assert(api.exhaustion.make(7,35,2) and not api.exhaustion.make(7,35,2))
now=1002
eq(api.exhaustion.get(7,35),0)
now=1003
assert(not api.exhaustion.check(7,35))
p.exempt=true
assert(api.exhaustion.make(7,35,2) and not api.exhaustion.check(7,35))
eq(p.storage[35],1002)
eq(api.table.count({1,2,1},1),2)
eq(#api.table.getCombinations({1,2,3,4},2),6)
eq(#api.table.getCombinations({1},3),0)
assert(api.table.contains("an old backpack",{"old"}) and not api.table.contains("gold",{"old"}))
assert(api.table.contains({3,4},4))
eq(api.string.explode(" hi ; foo;bar ",";",1)[2],"foo;bar")
eq(#api.string.split("a b"),2)
eq(table.concat(api.string.timediff(61)),"1 minute and 1 second")
api.label="NPC"
eq(api.string.expand("test $label"),"test NPC")

local function item(id,aid,uid)
    local o={id=id,aid=aid,uid=uid}
    function o:getId() return self.id end
    function o:getActionId() return self.aid end
    function o:getUniqueId() return self.uid end
    function o:getPosition() return self.pos end
    function o:isContainer() return true end
    function o:getSize() return self.size or 1 end
    function o:remove(n) if self.fail then return false end self.removed=true return true end
    function o:transform(n) self.id=n return true end
    return o
end
local pack=item(3244)
function p:getItemById(id,deep)
    assert(deep and id==3244)
    return self.pack
end
local handler={isFocused=function(_,id) return id==7 end,say=noop,addModule=noop}
function handler:setCallback(_,fn) self.talk=fn end
NpcHandler={new=function() return handler end}
NpcSystem={parseParameters=noop}
KeywordHandler={new=function() return {addKeyword=function(_,k) eq(k[1],"rose") end} end}
FocusModule={new=noop}
StdModule={say=noop}
function msgcontains(s,k) return s:find(k,1,true)~=nil end
local npc="data/npc/scripts/angelion/"
dofile(npc.."Rose.lua")
dofile(npc.."Sam.lua")
local sam=handler.talk
assert(not sam(8,0,"old backpack"))
sam(7,0,"old backpack")
p.pack=pack
sam(7,0,"old backpack")
assert(not pack.removed and not p.storage[18256])
pack.size,pack.fail=0,true
sam(7,0,"old backpack")
assert(not p.storage[18256])
pack.fail=false
sam(7,0,"Old Backpack")
assert(pack.removed and p.storage[18256]==1)
pack.removed=false
sam(7,0,"old backpack")
assert(not pack.removed)
dofile(npc.."Kroox.lua")
handler.talk(7,0,"Sam sent me")
eq(p.storage[42535],1)

CALLBACK_ONRELEASEFOCUS=1
CALLBACK_MESSAGE_DEFAULT=2
CALLBACK_CREATURE_SAY=3
CALLBACK_GREET=4
CALLBACK_FAREWELL=5
handler.talkStart={}
function handler:isInRange(id) return id==7 end
KeywordHandler={new=function() return {reset=noop} end}
function handler:setCallback(kind,fn)
    if kind==CALLBACK_ONRELEASEFOCUS then self.release=fn
    elseif kind==CALLBACK_MESSAGE_DEFAULT then self.default=fn
    elseif kind==CALLBACK_CREATURE_SAY then self.before=fn
    elseif kind==CALLBACK_GREET then self.greet=fn
    elseif kind==CALLBACK_FAREWELL then self.farewell=fn end
end
dofile(npc.."Aldo.lua")
handler.talk=function(id,kind,text)
    if handler.before(id,kind,text) then return handler.default(id,kind,text) end
end
local coins,boots=10000,item(3123)
function p:getItemById(id) if boots.id==id then return boots end end
function p:removeMoney(value) if coins<value then return false end coins=coins-value return true end
function p:addMoney(value) coins=coins+value return true end
function boots:hasAttribute() return self.duration~=nil end
function boots:getAttribute() return self.duration end
function boots:setAttribute(_,v) if self.fail then return false end self.duration=v return true end
local function repair()
    handler.talk(7,0,"soft boots")
    handler.talk(7,0,"yes")
end
repair()
eq(coins,10000)
eq(boots.id,3123)
boots.id=6530
handler.talk(7,0,"soft boots")
handler.release(7)
handler.talk(7,0,"yes")
eq(coins,10000)
boots.fail=true
repair()
eq(boots.id,6530)
eq(coins,10000)
boots.fail=false
repair()
eq(boots.id,6529)
eq(coins,0)
eq(boots.duration,14400000)
coins=10000
repair()
eq(coins,10000)
boots.duration=5000
repair()
eq(coins,0)
eq(boots.duration,14400000)
print("OK Aldo: leather boots, focus, refund, conversion, partial and full charge")
RETURNVALUE_NOERROR=0
local rewards={}
function p:addItemEx(gift,drop)
    assert(not drop)
    if self.full then return 1 end
    rewards[#rewards+1]=gift.id
    return 0
end
local mech=dofile("data/angelion/mechanisms.lua")
for _,s in ipairs({{2473,32130,32066,12,3483,64111},{4240,32174,32149,11,3300,70001}}) do
    local chest=item(s[1],2000,s[6])
    chest.pos=Position(s[2],s[3],s[4])
    local inside=item(s[5])
    function inside:clone() return item(self.id) end
    function chest:getItem() return inside end
    local before=#rewards
    p.storage[64111]=1
    mech.chest(p,chest)
    p.storage[64111]=nil
    kv.fail=true
    mech.chest(p,chest)
    kv.fail=false
    p.full=true
    mech.chest(p,chest)
    eq(#rewards,before)
    p.full=false
    mech.chest(p,chest)
    mech.chest(p,chest)
    eq(#rewards,before+1)
    eq(rewards[#rewards],s[5])
end
for _,s in ipairs({{46574,32225,3305,5601},{46575,32226,3421,5600}}) do
    local uid,x,gift,legacy=table.unpack(s)
    local chest=item(2472,2000,uid)
    chest.pos=Position(x,32265,10)
    local inside=item(gift)
    function inside:clone() return item(self.id) end
    function chest:getItem(n) eq(n,0) return inside end
    local before=#rewards
    chest.pos.z=11
    assert(not mech.chest(p,chest))
    chest.pos.z=10
    chest.uid=0
    assert(not mech.chest(p,chest))
    chest.uid=uid
    inside.id=1
    assert(not mech.chest(p,chest))
    inside.id=gift
    for _,v in ipairs({0,1}) do
        p.storage[legacy]=v
        assert(mech.chest(p,chest))
    end
    p.storage[legacy]=nil
    p.storage[uid]=1
    assert(mech.chest(p,chest))
    p.storage[uid]=nil
    p.full=true
    assert(mech.chest(p,chest))
    eq(#rewards,before)
    assert(not p.storage[legacy] and not p.storage[uid])
    p.full=false
    assert(mech.chest(p,chest) and mech.chest(p,chest))
    eq(#rewards,before+1)
    eq(rewards[#rewards],gift)
    eq(p.storage[legacy],1)
    eq(p.storage[uid],1)
end
print("OK R4 Lighthouse: both storage layouts, capacity and physical chest identity")
local function reserve(name) return dofile('reserve/'..name..'.lua') end
local from=Position(10,11,7)
function p:getItemCount(id) return self.count end
function p:removeItem(id,n)
    if self.fail then return false end
    self.count=self.count-n return true
end
for aid=9631,9639 do
    local gate=reserve('StepIn/aid-'..aid)
    local pad=item(1,aid)
    p.count=0
    gate(p,pad,nil,from)
    eq(p.pos,from)
    p.count,p.blocked=1,true
    gate(p,pad,nil,from)
    eq(p.count,1)
    p.blocked,p.fail=false,true
    gate(p,pad,nil,from)
    eq(p.pos,from)
    p.fail=false
    gate(p,pad,nil,from)
    assert(p.pos~=from and p.count==0)
end
local icon=reserve('StepIn/uid-7232')
p.count=1
icon(p,item(1,0,7232),nil,from)
eq(p.storage[35735],1)
function Town(id) return id end
function p:setTown(id) self.town=id return true end
for uid=10300,10303 do
    reserve('StepIn/uid-'..uid)(p,item(1,0,uid),nil,from)
    eq(p.town,6)
end
Game={getSpectators=function() return {} end}
local boss
function Game.createMonster(name) boss=item(1) boss.name=name return boss end
for _,s in ipairs({{16335,16693,16694},{16337,16696,16699},{16339,16710,16711},
                    {16340,16721,16720},{16345,16730,16733},{16350,16751,16753}}) do
    local gate=reserve('StepIn/aid-'..s[1])
    local pad=item(1,s[1])
    boss=nil
    gate(p,pad,nil,from)
    assert(not boss)
    p.storage[s[2]]=1
    occupied=true
    gate(p,pad,nil,from)
    assert(not boss)
    occupied,p.blocked=false,true
    gate(p,pad,nil,from)
    assert(boss.removed and not p.storage[s[3]])
    p.blocked=false
    gate(p,pad,nil,from)
    assert(not boss.removed and p.storage[s[3]]==1)
    if s[1]==16350 then eq(boss.name,"The Noxious Spawn") end
    boss=nil
    gate(p,pad,nil,from)
    assert(not boss)
end
QuestDoorTable={{closedDoor=1644,openDoor=1645}}
CustomDoorTable={}
local door=item(1644,61133)
local gate=reserve("Use/aid-61133")
local pos=Position(11,11,7)
p.pos=from
for _,key in ipairs({"verminor","infernatil","tafariel","apocalypse","pumin","ashfalor"}) do flags[key]=true end
gate(p,door,pos)
eq(door.id,1644)
flags.bazir=true
p.blocked=true
gate(p,door,pos)
eq(door.id,1644)
p.blocked=false
gate(p,door,pos)
eq(door.id,1645)
eq(p.pos,pos)
-- These distinct orphan callbacks require an eighth flag that has no source.
local last=item(Angelion18.client(1223),0)
last.uid=5999
assert(reserve("data/actions/scripts/quests/lastdoor")(p,last,pos)==false)
eq(last.id,Angelion18.client(1223))
local before=p:getStorageValue(83422)
assert(reserve("data/movements/scripts/poilast")(p,last,pos)==false)
eq(p:getStorageValue(83422),before)
print("OK R6: seven thrones cannot open UID 5999 or write 83422")
print("OK R3: legacy helpers, Sam/Kroox, Rose, UID 64111, DCQ, Rookgaard, six task bosses, Holy Icon and POI")

local actions={}
function Action()
    return {id=function(self,...)
        for _,n in ipairs({...}) do assert(not actions[n]) actions[n]=self end
    end,register=function() return true end}
end
table.contains=api.table.contains
keysID={2967}
KeyDoorTable={{lockedDoor=6799,closedDoor=6795,openDoor=6796},
              {lockedDoor=6801,closedDoor=6797,openDoor=6798}}
LevelDoorTable={}
dofile("data/scripts/actions/others/doors.lua")
local extra=dofile("data/angelion/items_extra.lua")
for _,spec in ipairs({{9113,6800,6796},{9172,6802,6798}}) do
    local key,open,native=table.unpack(spec)
    eq(actions[2967],actions[key])
    local entry=item(open,200,70001)
    entry.pos=Position(20,21,7)
    entry.pos.sendSingleSoundEffect=noop
    occupied=true
    assert(not extra.door(p,entry,entry.pos))
    eq(entry.id,open)
    occupied=false
    assert(extra.door(p,entry,entry.pos))
    eq(entry.id,open-1)
    entry.itemid,entry.actionid=entry.id,entry.aid
    actions[key].onUse(p,{itemid=key,actionid=100},nil,entry,entry.pos)
    eq(entry.id,open-1)
    actions[key].onUse(p,{itemid=key,actionid=200},nil,entry,entry.pos)
    eq(entry.id,native)
end
do
    local pos=Position(15,10,7)
    for _,id in ipairs({8040,5304,5747,8267,8268,9569}) do
        local obj=item(id,0,70001)
        assert(not extra.door(p,obj,pos) and obj.id==id)
    end
    local obj=item(5745,0,70001)
    assert(extra.door(p,obj,pos) and obj.id==5746)
    occupied=true
    extra.close(nil,obj,pos)
    eq(obj.id,5746)
    occupied=false
    obj.uid=4777
    extra.close(nil,obj,pos)
    assert(not extra.door(p,obj,pos) and obj.id==5746)
    obj.uid,obj.aid=70001,555
    assert(not extra.door(p,obj,pos) and obj.id==5746)
    obj.aid=0
    extra.close(nil,obj,pos)
    eq(obj.id,5745)
end
local fieldIds={}
function MoveEvent()
    return {type=function(_,kind) eq(kind,"stepin") return true end,
        id=function(_,...) for _,id in ipairs({...}) do fieldIds[#fieldIds+1]=id end end,
        register=function(self) assert(not self.onStepIn) return true end}
end
dofile("data/scripts/angelion/fields.lua")
eq(table.concat(fieldIds,","),"2140,10181,10182")
print("OK R3: quest keys, occupied entrances and native field bindings")

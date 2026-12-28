-- In-memory API doubles only. No process startup, database or network.
local function noop() end
local function yes() return true end
function dofile(path) return assert(load(source(path),"@"..path))() end
doPlayerAddItem,doPlayerRemoveItem,getPlayerItemCount,doTransformItem=noop,noop,noop,noop
CONTAINER_POSITION,RETURNVALUE_NOERROR=65535,0
function Position(x,y,z) return {x=x,y=y,z=z,sendMagicEffect=noop} end
local map={}
local function key(p) return table.concat({p.x,p.y,p.z},",") end
function Tile(p) return map[key(p)] end
local function object(id)
    return {id=id,getId=function(self) return self.id end,isItem=yes,decay=noop,
        getActionId=function(self) return self.aid or 0 end,
        getUniqueId=function(self) return self.uid or 70000 end,
        transform=function(self,new)
            if self.fail then return false end
            self.id=new
            return true
        end}
end
local function put(pos,id)
    local tile={ground=object(id),getGround=function(t) return t.ground end,
        getHouse=noop,getCreatureCount=function(t) return t.busy and 1 or 0 end,
        getItemCount=function(t) return t.part and 1 or 0 end,
        getItemById=function(t,n) if t.part and t.part.id==n then return t.part end end}
    map[key(pos)]=tile
    return tile
end
Game={}
function Game.createItem(id,_,pos)
    if Game.fail==id then return nil end
    local obj=object(id)
    if pos then
        Tile(pos).part=obj
        obj.remove=function() Tile(pos).part=nil return true end
    else obj.remove=function() obj.removed=true return true end end
    return obj
end
local player={isPlayer=yes,storage={},getId=function() return 1 end,
    getPosition=function() return Position(1,1,1) end,
    getVocation=function() return object(5) end,
    teleportTo=function(self,to) self.to=to return not self.blocked end,
    getStorageValue=function(self,n) return self.storage[n] or -1 end,
    setStorageValue=function(self,n,v) self.storage[n]=v return true end}
function Player(cid) if cid==1 or cid==2 then return player end end
dofile("data/angelion/bridge.lua")
local env=Angelion18.environment()
assert(env.AREA_WAVE4[4][3]==3 and not _G.AREA_WAVE4 and env.SAND==231 and env.SPOTS[1]==384)
assert(env.ITEM_NAIL==8309 and env.comparePos(Position(1,2,3),Position(1,2,3)))
local queue=env.Queue:new({isInRange=yes,isFocused=noop,greet=function(_,cid) assert(cid==2) end})
assert(queue:push(1) and not queue:push(1) and not queue:push(99) and queue:push(2))
assert(queue:getSize()==2 and queue:greetNext(function(id) return id==2 end) and queue:empty())

local use
function Action() return {id=noop,register=function(t) use=t.onUse return true end} end
dofile("data/scripts/actions/others/transforms.lua")
local a,b=Position(32098,32204,8),Position(32104,32204,8)
local left,right=put(a,352),put(b,352)
left.part,right.part=object(2773),object(2773)
local floors={}
for i=1,3 do floors[i]=put(Position(32098+i,32205,8),5770) end
local function open()
    assert(left.part.id==2773 and right.part.id==2773)
    for _,tile in ipairs(floors) do assert(tile.ground.id==5770 and not tile.part) end
end
floors[1].busy=true
assert(not use(player,left.part,a))
floors[1].busy=nil
open()
floors[2].part=object(999)
assert(not use(player,right.part,b) and floors[2].part.id==999)
floors[2].part=nil
Game.fail=4636
assert(not use(player,left.part,a))
open()
Game.fail=nil
assert(use(player,right.part,b) and floors[1].ground.id==4611 and floors[2].ground.id==351)
assert(floors[2].part.id==4634 and floors[3].part.id==4636)
right.part.fail=true
assert(not use(player,left.part,a) and floors[3].part.id==4636 and floors[2].part.id==4634)
right.part.fail=nil
assert(use(player,left.part,a))
open()
local other=object(2772)
assert(use(player,other,Position(10,10,7)) and other.id==2773)
open()

local extra=dofile("data/angelion/items_extra.lua")
for _,piece in ipairs({{32887,32633,2084},{32887,32634,2086},{32888,32633,2085},{32888,32634,2087}}) do
    local egg,target=object(9606),object(piece[3])
    player.storage[62378]=nil
    function egg:getTopParent() return self.owner end
    function egg:remove(n) assert(n==1) self.taken=not self.fail return self.taken end
    function target:getPosition() return Position(piece[1],piece[2],self.z) end
    target.aid,target.z=62378,11
    assert(not extra.egg(player,egg,nil,target))
    egg.owner=player
    target.z=10
    assert(not extra.egg(player,egg,nil,target))
    target.z,target.aid=11,0
    assert(not extra.egg(player,egg,nil,target) and not egg.taken)
    target.aid,egg.fail=62378,true
    assert(not extra.egg(player,egg,nil,target) and not player.storage[62378])
    egg.fail=false
    assert(extra.egg(player,egg,nil,target) and egg.taken and player.storage[62378]==1)
    egg.taken=false
    assert(extra.egg(player,egg,nil,target) and not egg.taken)
end
print("OK R4 Banuta altar: ownership, all four pieces, failed consumption and replay")
assert(#pairsToTest==91)
for _,s in ipairs(pairsToTest) do
    local x,y,z,id=table.unpack(s)
    local vertical=id==844 or id==848
    local first,second=Position(x,y,z),Position(x+(vertical and 0 or 1),y+(vertical and 1 or 0),z)
    local p,q=put(first,410),put(second,410)
    p.part=object(id)
    player.storage[65102]=40
    player.to=nil
    assert(not extra.machine(player,p.part,first))
    q.part=object(id+1)
    p.part.fail=true
    assert(not extra.machine(player,p.part,first) and q.part.id==id+1)
    p.part.fail=nil
    assert(extra.machine(player,p.part,first))
    assert(p.part.id==(id>845 and id-4 or id+4))
    assert(extra.machine(player,q.part,second) and p.part.id==id and q.part.id==id+1)
    if x==33268 and y==31830 and z==10 then
        assert(player.storage[65102]==20 and player.to.x==33183)
        player.blocked=true
        assert(extra.machine(player,p.part,first) and extra.machine(player,q.part,second))
        assert(player.storage[65102]==20)
        player.blocked=nil
    else assert(player.storage[65102]==40 and not player.to) end
end
local cane=object(5463)
local field=Position(5,6,7)
local crop=put(field,100)
assert(extra.destroy(player,object(3293),nil,cane,field))
assert(cane.id==5462 and crop.part.id==5466)
function destroyItem() return false end
assert(not extra.destroy(player,object(3293),nil,cane,field))
print("OK R4: scoped libraries, Rook bridge rollback, 91 machine pairs and sugar cane")

local handlers={}
function TalkAction(word)
    return {separator=noop,access=noop,accountType=noop,register=function(t)
        assert(not handlers[word])
        handlers[word]=t.onSay
        return true
    end}
end
WORLD_TYPE_NO_PVP,WORLD_TYPE_PVP,WORLD_TYPE_PVP_ENFORCED=1,2,3
dofile("data/scripts/angelion/admin.lua")
dofile("data/scripts/angelion/commands.lua")
for _,path in pairs(commandsToTest) do dofile(path) end
configKeys=setmetatable({},{__index=function(_,k) return k end})
configManager={getNumber=function() return 3 end,getBoolean=yes}
function player:popupFYI(text) self.text=text end
function player:sendTextMessage(_,text) self.text=text end
function player:getAccountType() return self.role end
function player:getGroup() return {getAccess=yes} end
handlers["!pvp"](player,"","info")
assert(player.text:find("FRAG_TIME") and player.text:find("FREE_PREMIUM"))
function getWorldUpTime() return 7200 end
Game.getPlayers=function() return {player} end
handlers["!uptime"](player)
assert(player.text:find("2 hours"))
Game.getExperienceStage,Game.getMagicLevelStage,Game.getSkillStage=function() return 1 end,yes,yes
player.getSkillLevel,player.getLevel,player.getMagicLevel,player.getExperienceRate=noop,noop,noop,function() return 100 end
ExperienceRateType={}
handlers["!serverinfo"](player)
assert(player.text:find("Spawn rate: 3"))
player.role=1
local read=handlers["/notations"]
read(player,"","A")
local freed=0
MultiWorld={currentId=function() return 2 end,isEnabled=yes,sqlFilter=function() return " AND world_id=2" end}
db={escapeString=function(v) return "'"..v.."'" end,storeQuery=function(query)
    assert(query:find("world_id=2") and query:find("'A'"))
    return 1
end}
result={getNumber=function() return 4 end,free=function() freed=freed+1 end}
local values={latest=2,["2.comment"]="hidden",["1.active"]=true,["1.comment"]="visible"}
kv={scoped=function(s)
    assert(s=="angelion-notes")
    return {scoped=function(_,w)
        assert(w=="2")
        return {scoped=function(_,id)
            assert(id=="4")
            return {get=function(_,k) return values[k] end,scoped=function(_,n)
                return {get=function(_,k) return values[n.."."..k] end}
            end}
        end}
    end}
end}
player.role=6
read(player,"","A")
assert(freed==1 and player.text:find("visible"))
values.latest=nil
read(player,"","A")
assert(freed==2 and player.text:find("No notes"))
print("OK R4: staff-only scoped notes, PvP, spawn rate and uptime")

CALLBACK_MESSAGE_DEFAULT,CALLBACK_ONRELEASEFOCUS=1,2
local callbacks={}
NpcHandler={new=function() return {isFocused=yes,say=noop,addModule=noop,
    setCallback=function(_,kind,fn) callbacks[kind]=fn end} end}
NpcSystem={parseParameters=noop}
KeywordHandler,FocusModule={new=noop},{new=noop}
function msgcontains(text,word) return text:find(word,1,true) end
PLAYERSEX_FEMALE=0
player.isPremium,player.hasOutfit=yes,noop
function player:getSex() return 0 end
function player:getItemCount(id) return self.count end
function player:removeItem(id,n)
    assert(id==6499)
    if self.fail then return false end
    self.count=self.count-n
    return true
end
function player:addItemEx(item)
    if self.full then return 7 end
    self.gift=item
    return 0
end
function player:addOutfitAddon(look,stage) self.look=look self.stage=stage return true end
for _,s in ipairs({{"Bone",279,6432},{"Dream",269,6390}}) do
    dofile("reserve/data/npc/scripts/The "..s[1].." Master.lua")
    local function say(word,cid) return callbacks[1](cid or 1,0,word) end
    player.count,player.stage=1500,0
    say("second") say("yes")
    assert(player.count==1500)
    say("first") assert(not say("yes",2))
    callbacks[2](1)
    assert(not say("yes"))
    say("first") say("yes")
    assert(player.stage==1 and player.look==s[2] and player.count==1000)
    player.full=true
    say("second") say("yes")
    assert(player.count==1000 and player.stage==1)
    player.full=nil
    player.fail=true
    say("second") say("yes")
    assert(player.count==1000 and player.gift.removed)
    player.fail=nil
    say("second") say("yes")
    assert(player.count==0 and player.gift.id==s[3] and player.stage==2)
    player.count=1000
    say("second") say("yes")
    assert(player.count==1000)
end
local offers=0
ShopModule={new=function() return {addBuyableItem=function(_,names,id,price,subtype)
    assert(names[1] and id>0 and price>0 and subtype==1)
    offers=offers+1
end} end}
for _,name in ipairs({"tools","food"}) do dofile("reserve/data/npc/scripts/Sell/"..name..".lua") end
assert(offers>30)
for _,path in ipairs(modulesToTest) do
    assert(type(dofile(path))=="function",path)
end
print("OK R4: loaded "..#modulesToTest.." dormant callbacks and "..offers.." shop entries")
local koshei=dofile("reserve/StepIn/aid-21190.lua")
local portal=object(1)
portal.aid=21190
local spawn=Position(33271,32409,12)
put(spawn,1)
local summons=0
Game.createMonster=function(name,pos)
    assert(name=="Koshei the Deathless" and key(pos)==key(spawn))
    summons=summons+1
end
local from=Position(33271,32419,12)
Game.getSpectators=function() return {object(777)} end
koshei(player,portal,from)
assert(summons==0)
Game.getSpectators=function() return {} end
koshei(player,portal,from)
assert(summons==1)
local lava=dofile("reserve/Use/uid-56330.lua")
local lever=object(2772)
lever.uid=56330
local start=Position(32915,32215,15)
put(start,410).part=lever
assert(not lava(player,lever,start))
local peer=object(2772)
peer.uid=56331
put(Position(32908,32207,15),410).part=peer
for x=32911,32912 do for y=32209,32210 do put(Position(x,y,15),727) end end
assert(lava(player,lever,start) and peer.id==2773)
assert(lava(player,lever,start) and lever.id==2772)
print("OK R4: both outfit variants, Koshei and lava levers in reserve")

local combat
CallBackParam={TARGETTILE=1,LEVELMAGICVALUE=2}
function Combat()
    combat={setParameter=noop,setFormula=noop,setArea=noop,addCondition=noop,
        setCallback=function(self,id,fn) self[id]=fn end,
        execute=function(_,caster,v) return caster==player and v==17 end}
    return combat
end
function createCombatArea(t) assert(#t>0) return t end
function Condition() return {setParameter=noop,addDamage=noop} end
assert(#spellsToTest==8)
for _,path in ipairs(spellsToTest) do
    local cast=dofile(path)
    assert(cast(player,17))
    if path:find("manadepleter") then
        local a,b=combat[2](player,60,10)
        assert(a==-540 and b==-542)
    elseif path:find("apocalypse") then
        Creature=Player
        local ticks=0
        addEvent=function(fn,delay,...)
            assert(delay>=1000 and delay<=4000)
            ticks=ticks+1
            fn(...)
        end
        doAreaCombatHealth=noop
        combat[1](player,spawn)
        assert(ticks==5)
    end
end
print("OK R4: eight unregistered spell modules, drain and fire timers")

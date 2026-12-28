-- Isolated Lua state. Exercise real native handlers and generated XML callbacks.
local function noop() end
local function yes() return true end
function dofile(path) return assert(load(source(path),"@"..path))() end
function Position(x,y,z) return {x=x,y=y,z=z,sendMagicEffect=noop} end
local regs={}
local function register(self)
    local key=self.wordsKey or self.idKey
    assert(key and not regs[key])
    regs[key]=self
end
function Action()
    return {id=function(t,n) t.idKey=n end,register=register,tileItem=function(t,v) t.tile=v end}
end
MoveEvent=Action
local function obj(n)
    return {id=n,getId=function(t) return t.id end,isItem=yes,decay=noop,
        getPosition=function(t) return t.pos end,getTopParent=function(t) return t.owner end,
        remove=function(t,count)
            if t.blocked then return false end
            t.used=(t.used or 0)+(count or 1)
            return true
        end,
        transform=function(t,id) t.id=id return true end}
end
dofile("data/scripts/actions/others/explosive_present.lua")
local box=obj(906)
assert(regs[906].onUse({say=noop,getPosition=function() return Position(1,1,7) end},box))
assert(box.used==1)
dofile("data/scripts/movements/others/seeds.lua")
local pot,seed=obj(306),obj(646)
local sow=regs[306]
assert(sow.tile and sow.onAddItem(seed,pot,Position(1,1,7)))
assert(not seed.used and pot.id==306)
seed.id=647
assert(sow.onAddItem(seed,pot,Position(1,1,7)) and pot.id==316 and seed.used==1)

function Spell(kind)
    assert(kind=="instant")
    local s=Action()
    function s:words(key) self.wordsKey=key end
    return setmetatable(s,{__index=function() return noop end})
end
COMBAT_PARAM_TYPE,COMBAT_ENERGYDAMAGE,COMBAT_ICEDAMAGE=1,2,3
STANCE_MASTER_OF_FLAMES,STANCE_MASTER_OF_DECAY=4,5
function Combat()
    return {setParameter=function(t,key,v) if key==COMBAT_PARAM_TYPE then t.element=v end end,
        setCallback=function(t,_,name) t.formula=assert(_G[name]) end,
        execute=function(t,player)
            local min,max=t.formula(player,80,40)
            assert(min<0 and max<min)
            return t.element
        end}
end
local caster={getPlayer=function(t) return t end,getElementalStance=function() return 0 end}
dofile("data/scripts/spells/attack/sorcerer/strong_energy_strike.lua")
dofile("data/scripts/spells/attack/druid/strong_ice_strike.lua")
for _,s in ipairs({{"exori gran vis",151,2},{"exori gran frigo",152,3}}) do
    local spell=regs[s[1]]
    assert(spell.idKey==s[2] and spell.onCastSpell(caster,1)==s[3])
end
print("OK R5: native present, seeds and two registered elemental strikes")

local callbacks,players={},{}
local now=1800000000
os.time=function() return now end
function Player(id) return players[id] end
CALLBACK_MESSAGE_DEFAULT,CALLBACK_GREET,CALLBACK_FAREWELL=1,2,3
NpcHandler={new=function()
    return {say=noop,addModule=noop,onCreatureDisappear=noop,
        isFocused=function(_,id) return players[id].focused end,
        setCallback=function(_,k,f) callbacks[k]=f end}
end}
KeywordHandler,FocusModule,NpcSystem={new=noop},{new=noop},{parseParameters=noop}
function msgcontains(msg,word) return msg:find(word,1,true) end
doPlayerAddItem,doPlayerRemoveItem,getPlayerItemCount,doTransformItem=noop,noop,noop,noop
dofile("data/angelion/bridge.lua")
dofile("data/npc/scripts/angelion/A Sweaty Cyclops.lua")
local function actor(id,stage)
    local p={bag={},s={[52180]=stage},focused=true,say=noop}
    players[id]=p
    function p:getId() return id end
    function p:talk(msg) return callbacks[1](id,0,msg) end
    function p:getStorageValue(k) return self.s[k] or -1 end
    function p:setStorageValue(k,v) self.s[k]=v return true end
    function p:getItemCount(k) return self.bag[k] or 0 end
    function p:removeItem(k,n)
        if k==self.fail or self:getItemCount(k)<n then return false end
        self.bag[k]=self.bag[k]-n
        return true
    end
    function p:addItemExact(k,n)
        if self.full then return false end
        self.bag[k]=self:getItemCount(k)+n
        return true
    end
    function p:getInbox()
        return {addItem=function(_,k,n) self.returned=(self.returned or 0)+n return obj(k) end}
    end
    function p:exchangeItemsExact(k,n,out,count)
        return not self.full and self:removeItem(k,n) and self:addItemExact(out,count)
    end
    return p
end
local p,q=actor(1,-1),actor(2,1)
for _,a in ipairs({p,q}) do
    for k=7528,7531 do a.bag[k]=2 end
    a.bag[3035]=100
    a:talk("broken")
    a:talk("no")
    a:talk("yes")
    a:talk("amulet")
    onCreatureDisappear(a)
    a:talk("yes")
    assert(a.bag[3035]==100 and not a.s[3212])
    a:talk("amulet")
    a.fail=3035
    a:talk("yes")
    for k=7528,7531 do assert(a.bag[k]==2) end
    assert(a.bag[3035]==100 and not a.s[3212])
    a.fail=nil
    a:talk("amulet")
    a:talk("yes")
    a:talk("yes")
    assert(a.bag[3035]==50 and a.s[3212]==now+86400)
    for k=7528,7531 do assert(a.bag[k]==1) end
    now=now+86399
    a:talk("amulet")
    assert(not a.bag[7532])
    now=now+1
    a.full=true
    a:talk("amulet")
    assert(not a.bag[7532] and a.s[3212]==now)
    a.full=false
    a:talk("amulet")
    a:talk("amulet")
    assert(a.bag[7532]==1 and a.s[3212]==-2)
end
local blocked=actor(3,1)
blocked.bag[3035]=50
blocked:talk("amulet") blocked:talk("yes")
assert(not blocked.s[3212] and blocked.bag[3035]==50)
for k=7528,7531 do blocked.bag[k]=1 end
blocked.fail,blocked.full=7530,true
blocked:talk("amulet") blocked:talk("yes")
assert(blocked.returned==2 and not blocked.s[3212] and blocked.bag[3035]==50)
p.bag[3560]=3
p:talk("uth'lokr") p:talk("yes") p:talk("yes") p:talk("bast skirt") p:talk("yes")
assert(p.s[52180]==1 and p.bag[3560]==0)
q.s[52186],q.bag[5880]=1,4
for i=1,4 do q:talk("gear wheel") q:talk("yes") end
assert(q.s[52186]==4 and q.bag[5880]==1 and q.bag[8775]==3)
for _,spec in ipairs({{"uth'kean",3381,5887,1},{"uth'lokr",3416,5889,1},{"za'ralator",3356,5888,1},
        {"uth'prta",3281,5892,1},{"soul orb",5944,6528,6}}) do
    local word,src,dst,n=table.unpack(spec)
    p.bag[src]=2
    p.full=true
    p:talk(word) p:talk("yes")
    assert(p.bag[src]==2 and not p.bag[dst])
    p.full=false
    p:talk(word) q:talk("yes") p:talk("yes") p:talk("yes")
    assert(p.bag[src]==1 and p.bag[dst]==n)
end
local use=dofile("data/angelion/items_extra.lua").blade
local necklace,corpse=obj(7532),obj(7538)
necklace.owner=q
corpse.pos=Position(33271,32406,12)
assert(not use(p,necklace,nil,corpse))
necklace.owner=p
corpse.id=6028
assert(not use(p,necklace,nil,corpse))
corpse.id,corpse.pos.z=7538,11
assert(not use(p,necklace,nil,corpse))
corpse.pos.z,necklace.blocked=12,true
use(p,necklace,nil,corpse)
assert(not p.s[36205] and not necklace.used)
local doors=dofile("data/angelion/quest_doors.lua")
local door,entry,from=obj(5131),Position(33269,32446,12),Position(33269,32445,12)
function door:getActionId() return 36205 end
function door:getUniqueId() return 65536 end
function Tile() return {getHouse=noop,hasFlag=noop,getCreatureCount=function() return 0 end} end
entry.sendSingleSoundEffect=noop
for _,player in ipairs({p,q}) do
    player.sendTextMessage=noop
    function player:getPlayer() return self end
    function player:teleportTo(dest) self.dest=dest return true end
end
assert(doors.use(p,door,entry) and door.id==5131 and not p.dest)
necklace.blocked=false
use(p,necklace,nil,corpse)
use(p,necklace,nil,corpse)
assert(p.s[36205]==1 and necklace.used==1)
assert(doors.use(p,door,entry) and door.id==5132 and p.dest==entry)
assert(doors.step(p,door,entry,from))
assert(not doors.step(q,door,entry,from) and q.dest==from and not q.s[36205])
print("OK R6: amulet -> Koshei door 36205, failed consumption and second player")
for aid=9901,9904 do
    local grant=dofile("reserve/Use/aid-"..aid..".lua")
    assert(not grant(p) and not p.s[9000])
end
print("OK R5: Cyclops payment, 24 h, retry, trades, Koshei remains and Paradox refusal")

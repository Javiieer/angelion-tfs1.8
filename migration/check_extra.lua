-- Local pure-Lua doubles. No server, client, network, database or map traversal.
local requested=...
local seen,commands,events={},{},{}
local function event(kind)
    local e={ids={}}
    function e:type(t) kind=t end
    function e:id(...) for _,n in ipairs({...}) do table.insert(self.ids,n) end end
    function e:allowFarUse(t) self.far=t end
    function e:tileItem(t) self.tile=t end
    function e:register()
        local f=assert(self.onUse or self.onStepIn or self.onStepOut or self.onAddItem)
        assert(kind~='additem' or self.tile)
        for _,id in ipairs(self.ids) do
            if id==9306 then assert(self.far) end
            local k=kind..id
            assert(not seen[k],k)
            seen[k]=f
        end
        return true
    end
    return e
end
function Action() return event('use') end
function MoveEvent() return event() end
function TalkAction(word)
    return {separator=function() end,access=function(self,arg) self.accessOnly=arg end,
        accountType=function(self,n) self.role=n end,register=function(self)
            assert(not commands[word])
            commands[word]=self
            return true
        end}
end
function GlobalEvent(name)
    return {interval=function(self,ms) self.ms=ms end,register=function(self)
        assert(not events[name])
        events[name]=self
        return true
    end}
end
CreatureEvent=GlobalEvent
local function noop() end
function Combat() return {setParameter=noop,setFormula=noop,setArea=noop} end
function Spell()
    return setmetatable({register=function(self) return self.onCastSpell~=nil end},{__index=function() return noop end})
end
createCombatArea=noop
for _,module in ipairs({'objects','switches','lifecycle','raids','signs','admin','spells','player_commands'}) do
    dofile('data/scripts/angelion/'..module..'.lua')
end
local count=0
for id in pairs(requested) do assert(seen[id],id) count=count+1 end
for id in pairs(seen) do assert(requested[id],id) end
for _,id in ipairs({8040,5304,5747,8267,8268,9569}) do assert(not seen['use'..id]) end
for _,id in ipairs({2118,2119,2123,2124}) do
    assert(not seen['stepin'..id], 'Firewalker fields are registered by the native item catalog')
end
for word,c in pairs(commands) do
    if word:sub(1,1)=='/' or word=='!z' or word=='!x' or word=='!y' then
        assert(c.accessOnly and c.role==6,word)
        assert(not c.onSay({getAccountType=function() return 1 end},word,""))
    end
end
assert(events.AngelionZzaion.ms==28800000 and events.AngelionRoamingBoss.ms==1200000)
local p={gold=50000,days=4,sex=1}
function p:getPosition() return Position(2,2,7) end
function p:removeMoney(n) if self.gold<n then return false end self.gold=self.gold-n return true end
function p:addMoney(n) self.gold=self.gold+n end
function p:addItemExact(id,count) assert(id==3057 and count==1) return self.space end
function p:sendCancelMessage() end
function p:getSex() return self.sex end
function p:setSex(value) self.sex=value return true end
function p:getPremiumDays() return self.days end
function p:removePremiumDays(value) self.days=self.days-value return true end
commands['!aol'].onSay(p)
assert(p.gold==50000)
p.space=true
commands['!aol'].onSay(p)
assert(p.gold==0)
commands['!changender'].onSay(p)
commands['!changender'].onSay(p)
assert(p.sex==0 and p.days==1)
local stone={id=475,transform=function(self,id) self.id=id return true end,getId=function(self) return self.id end}
assert(seen.use475(p,stone) and stone.id==476)
assert(seen.use476(p,stone) and stone.id==475)
print('OK',count,'unique item handlers, GM restrictions, gold refund, premium cost, raid intervals')

-- Test the actual registered onUse, not a separately loaded fishing helper.
do
    local fish=assert(seen.use9306)
    assert(not seen.use3483)
    local user={nails=1,tries=0}
    function user:getId() return 5 end
    function user:getTile() return {hasFlag=function() return self.pz end} end
    function user:getSkillLevel() return 55 end
    function user:exchangeItemsExact(src,n,dst,k)
        assert(src==953 and dst==9307 and n==1 and k==1)
        if self.full or self.nails<1 then return false end
        self.nails=self.nails-1
        return true
    end
    function user:addSkillTries(_,n) self.tries=self.tries+n end
    function user:addItem(id,n) assert(n==1) self.loot=id end
    local rod={getId=function() return 9306 end,getTopParent=function(t) return t.owner end}
    local target={id=4597,isItem=function() return true end,getId=stone.getId,
        getAttribute=function(t) return t.owner end,getUniqueId=function() return 70000 end,
        getActionId=function() return 0 end,isContainer=function() return true end,
        getSize=function(t) return t.size or 0 end,decay=noop,
        transform=function(t,id) if not t.fail then t.id=id end return true end}
    local rng=math.random
    math.random=function(a,b) if b then assert(b==105) return 1 end return 50 end
    local function cast(id)
        target.id=id
        return fish(user,rod,nil,target,Position(100,200,7))
    end
    assert(not cast(4597))
    rod.owner=user
    assert(not cast(12345))
    user.pz=true
    assert(cast(4597))
    user.pz=false
    assert(cast(622))
    user.full=true
    assert(cast(4597) and user.nails==1 and user.tries==0)
    user.full=false
    assert(cast(4597) and cast(4597) and user.nails==0 and user.tries==1)
    target.owner=6
    assert(cast(9582) and target.id==9582)
    target.owner,target.size=5,1
    assert(cast(9582) and target.id==9582)
    target.size,target.fail=0,true
    assert(cast(9582) and target.id==9582 and not user.loot)
    target.fail=false
    assert(cast(9582) and target.id==2886 and user.loot==9303)
    math.random=rng
end
print("OK R5: mechanical rod, exact exchange, ownership and failed transform")

do
    local oldTile=Tile
    local tile={getHouse=noop,hasFlag=noop,getCreatureCount=function(t) return t.busy and 1 or 0 end}
    function Tile() return tile end
    local pos=Position(32084,32776,11)
    pos.sendSingleSoundEffect=noop
    local door={id=5745,getId=stone.getId,transform=stone.transform,
        getUniqueId=function() return 70002 end,getActionId=function() return 100 end}
    local user={sendTextMessage=noop,teleportTo=function(self,target) self.to=target return true end}
    assert(not seen.use5745(user,door,Position(pos.x,pos.y,10)) and door.id==5745)
    assert(seen.use5745(user,door,pos) and door.id==5746 and user.to==pos)
    tile.busy=true
    assert(seen.stepout5746(user,door,pos) and door.id==5746)
    tile.busy=false
    assert(seen.stepout5746(user,door,pos) and door.id==5745)
    Tile=oldTile
end
print("OK R6: extra 5745/5746 door at 32084/32776/11")

do
    local diner={getVocation=function() return {} end,getName=function() return "Player" end}
    function diner:getCondition()
        return {getTicks=function() return self.seconds*1000 end}
    end
    function diner:feed(n) self.seconds=self.seconds+n return true end
    function diner:say(text) self.msg=text end
    function diner:sendCancelMessage() self.full=true end
    local food={getId=stone.getId,transform=stone.transform}
    function food:remove(n)
        assert(n==1)
        if self.fail then return false end
        self.used=self.used+1
        return true
    end
    for _,entry in ipairs({{3215,84,"Gulp."},{130,24,"Crunch."},{5678,96,"Gulp."},{904,180,"Mmmm."}}) do
        local id,n,phrase=table.unpack(entry)
        local eat=assert(seen['use'..id])
        food.id,food.used,food.fail=id,0,true
        diner.seconds,diner.full,diner.msg=1200-n,nil,nil
        assert(not eat(diner,food) and diner.seconds==1200-n and not diner.msg)
        food.fail=false
        assert(eat(diner,food) and diner.seconds==1200 and food.used==1 and diner.msg==phrase)
        diner.seconds=1201-n
        assert(eat(diner,food) and diner.full and food.used==1 and diner.seconds==1201-n)
    end
    local floor=Position(42,43,7)
    function diner:getPosition() return floor end
    function floor:sendMagicEffect() self.effect=true end
    for _,from in ipairs({floor,{x=CONTAINER_POSITION}}) do
        food.id,floor.effect=6279,nil
        assert(seen.use6279(diner,food,from) and food.id==6278 and floor.effect)
        assert(diner.msg=="Player blew out the candle." and food.used==1)
    end
end
print("OK R6: four additional foods, exact limit, failed removal and candle")

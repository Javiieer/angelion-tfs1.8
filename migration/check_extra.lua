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

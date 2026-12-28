-- Exercise the real Crystal NPC in a separate VM, without loading a server.
local function noop() end
local callback,topics,rabbits=nil,{},0
Storage={Quest={U7_24={ThePostmanMissions={Mission03=3}}}}
Game={createNpcType=function() return {register=noop} end,
    createMonster=function(name) assert(name=="Rabbit") rabbits=rabbits+1 end}
CALLBACK_MESSAGE_DEFAULT=1
KeywordHandler,FocusModule={new=noop},{new=noop}
NpcHandler={new=function()
    return {addModule=noop,say=noop,checkInteraction=function() return true end,
        setCallback=function(_,_,fn) callback=fn end,
        getTopic=function(_,id) return topics[id] or 0 end,
        setTopic=function(_,id,v) topics[id]=v end}
end}
function Player(p) return p end
function MsgContains(s,word) return s:lower():find(word,1,true)~=nil end
assert(load(davidSource,"@a_strange_fellow.lua"))()
local function actor(id)
    local p={stage=1,bills=2,attempts=0}
    function p:getId() return id end
    function p:getStorageValue(k) assert(k==3) return self.stage end
    function p:setStorageValue(k,v) assert(k==3) self.stage=v end
    function p:removeItem(cid,n)
        assert(n==1 and cid==3216)
        self.attempts=self.attempts+1
        if self.bills==0 then return false end
        self.bills=self.bills-1
        return true
    end
    function p:say(msg) assert(callback({getPosition=noop},self,1,msg)) end
    return p
end
local a,b=actor(1),actor(2)
a.stage=0
a:say("hat")
assert(not topics[1])
a.stage=1
for i=1,5 do a:say("hat") end
assert(rabbits==5 and topics[1]==6)
a:say("yes")
a:say("bill")
b:say("yes")
assert(topics[1]==7 and b.attempts==0)
a:say("no")
a:say("yes")
a:say("bill")
a:say("yes please")
assert(a.attempts==0 and topics[1]==6)
a.bills=0
a:say("bill")
a:say("yes")
assert(a.attempts==1 and a.stage==1 and topics[1]==6)
a.bills=2
a:say("yes")
assert(a.bills==2)
a:say("bill")
a:say(" YES ")
a:say("yes")
assert(a.stage==2 and a.bills==1 and a.attempts==2 and topics[1]==0)
print("OK Postman 3: David bill, per-player confirmation, failed removal and replay")

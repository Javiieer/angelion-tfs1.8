-- Feed the real generated XML NPC, hunting, door, lever and document handlers.
local hooks=...
local function noop() end
local function actor(id)
    local p=hooks.player(id)
    p.essence,p.shields,p.flags,p.looks=0,{}, {},{}
    function p:getName() return "Tester"..id end
    function p:kv()
        return {scoped=function(_,scope)
            assert(scope=="angelion-orders")
            return {get=function(_,k) return p.flags[k] end,
                set=function(_,k,v) if p.readonly then return false end p.flags[k]=v return true end}
        end}
    end
    function p:getItemCount(i) assert(i==6499) return self.essence end
    function p:removeItem(i,n)
        assert(i==6499)
        if self.fail or self.essence<n then return false end
        self.essence=self.essence-n
        return true
    end
    function p:exchangeItemsExact(i,n,out,qty)
        assert(n==1000 and qty==1)
        if self.full or not self:removeItem(i,n) then return false end
        self.shields[out]=(self.shields[out] or 0)+1
        return true
    end
    function p:addOutfit(i) self.looks[i]=0 end
    function p:addOutfitAddon(i,n) self.looks[i]=(self.looks[i] or 0)|n end
    return p
end

local last
NpcHandler={new=function()
    local npc={topic={},addModule=noop}
    function npc:setCallback(k,f) assert(k==CALLBACK_MESSAGE_DEFAULT) self.talk=f end
    function npc:isFocused(cid) return self.topic[cid]~=nil end
    function npc:say(message,cid) Player(cid).message=message end
    function npc:onCreatureDisappear(c) self.topic[c:getId()]=nil end
    last=npc
    return npc
end}
KeywordHandler,FocusModule,NpcSystem={new=noop},{new=noop},{parseParameters=noop}
CALLBACK_MESSAGE_DEFAULT=1
function msgcontains(msg,key) return msg:lower():find(key,1,true) end
local function master(name)
    dofile("data/npc/scripts/angelion/"..name..".lua")
    local npc=last
    npc.leave=onCreatureDisappear
    function npc:greet(p) self.topic[p:getId()]=0 end
    function npc:ask(p,...)
        for _,msg in ipairs({...}) do self.talk(p:getId(),0,msg) end
    end
    return npc
end
local bone,dream=master("bone"),master("dream")
local orders=dofile("data/angelion/orders.lua")
local gates=dofile("data/angelion/quest_doors.lua")
local function object(id,aid)
    return {id=id,aid=aid or 0,getId=function(t) return t.id end,
        getUniqueId=function() return 70001 end,getActionId=function(t) return t.aid end,
        getTopParent=function(t) return t.owner end,
        transform=function(t,to) if t.stuck then return false end t.id=to return true end,
        remove=function(t,n)
            if t.blocked then return false end
            t.removed=(t.removed or 0)+(n or 1)
            return true
        end}
end
local tile={getHouse=noop,hasFlag=noop,getCreatureCount=function() return 0 end}
function Tile() return tile end
local function checkDoor(p,aid,allow)
    local pos=aid==15005 and Position(32839,32226,14) or Position(32787,32227,14)
    pos.sendSingleSoundEffect=noop
    local from=Position(pos.x-1,pos.y,14)
    local door=object(5113,aid)
    p.pos=from
    assert(gates.use(p,door,pos))
    assert(door.id==(allow and 5114 or 5113) and (p.pos==pos)==allow)
    door.id,p.pos=5114,pos
    assert(gates.step(p,door,pos,from)==allow and (p.pos==pos)==allow)
end
for i,s in ipairs({{bone,dream,"bone",6432,15006,278,"Maggot","Dread Lord"},
                   {dream,bone,"dream",6390,15005,268,"Novice","Lord Protector"}}) do
    local npc,other,key,shield,aid,look,basic,top=table.unpack(s)
    local p,q=actor(900+i),actor(910+i)
    for task=1,3 do
        local spec=Angelion18.tasks[task]
        p.s[64521],p.s[spec.started]=task,1
        for name,storage in pairs(spec.monsters) do
            hooks.creatures.AngelionHunt.onKill(p,{isMonster=function() return true end,
                getMaster=noop,getName=function() return name end})
            assert(p.s[storage]==1)
        end
    end
    assert(not orders.status(p))
    checkDoor(p,15005,false)
    checkDoor(p,15006,false)
    local function document(n,ok)
        local doc=object(n)
        local use=hooks.items["use"..n]
        doc.owner=q
        use(p,doc)
        assert(not doc.removed)
        doc.owner,doc.blocked=p,true
        use(p,doc)
        assert(not doc.removed)
        doc.blocked=false
        use(p,doc)
        use(p,doc)
        assert(doc.removed==(ok and 1 or nil))
    end
    document(768,false)
    npc:ask(p,"join","yes","yes")
    assert(not orders.status(p))
    npc:greet(p)
    npc:greet(q)
    other:greet(p)
    npc:ask(p,"no","join","yes","no","yes","join","yes")
    npc:ask(q,"yes")
    npc.leave(p)
    npc:greet(p)
    npc:ask(p,"yes")
    assert(not orders.status(p) and not orders.status(q))
    other:ask(p,"join","yes")
    npc:ask(p,"join","yes","yes","yes","rank")
    other:ask(p,"yes","advancement","yes")
    assert(orders.status(p)==key and p.message)
    npc:ask(p,"rank")
    assert(p.message:find(basic))
    document(769,false)
    document(768,true)
    p.essence=499
    npc:ask(p,"advancement","yes")
    assert(p.essence==499)
    p.essence=3000
    npc:ask(p,"yes","advancement","no","yes","advancement","rank","yes")
    assert(p.essence==3000)
    for step,cost in ipairs({500,1000,1500}) do
        checkDoor(p,aid,false)
        local before=p.essence
        p.fail=true
        npc:ask(p,"advancement","yes")
        p.fail=false
        p.readonly=true
        npc:ask(p,"advancement","yes")
        p.readonly=false
        if step==2 then
            p.full=true
            npc:ask(p,"advancement","yes")
            p.full=false
            assert(not p.shields[shield])
        end
        assert(p.essence==before and select(2,orders.status(p))==step)
        npc:ask(p,"advancement")
        npc:ask(q,"yes")
        npc:ask(p,"yes","yes")
        assert(p.essence==before-cost and select(2,orders.status(p))==step+1)
        if step<3 then document(768+step,true) end
    end
    p.essence=3000
    npc:ask(p,"join","yes","yes","advancement","yes","rank")
    assert(p.message:find(top) and p.essence==3000 and p.shields[shield]==1)
    assert(p.looks[look]==3 and p.looks[look+1]==3)
    checkDoor(p,aid,true)
    checkDoor(p,aid==15005 and 15006 or 15005,false)
    for k=15000,15012 do assert(p.s[k]==1) end
    q.flags[orders.factions[key].rank]=4
    checkDoor(q,aid,true)
    checkDoor(q,aid==15005 and 15006 or 15005,false)
    p.flags["15003"],p.flags["15004"]=4,4
    checkDoor(p,aid,false)
end
print("OK R8: both orders, 13 actual kill counters, both doors, 3 documents, rank costs and shield failures")

local targets={
    [15051]={32784,32229},[15052]={32782,32225},[15053]={32785,32223},
    [15061]={32836,32228},[15062]={32834,32224},[15063]={32837,32222}
}
local user=actor(950)
for _,entry in ipairs(entries) do
    if entry.file=="data/actions/scripts/doc.lua" then
        local aid=entry.number
        local target=assert(targets[aid])
        targets[aid]=nil
        local origin=Position(table.unpack(entry.anchors[1][1]))
        local fn=hooks.handlers["useaid"..aid]
        local lever,basin,gem=object(2772,aid),object(2110),object(3028)
        local doc
        local function use() fn(user,lever,origin) end
        function tile:getItemById(id)
            if id==2110 then return basin end
            if id==3028 then return gem end
        end
        Game.createItem=function() error("unexpected document") end
        gem.aid=1
        use()
        gem.aid=0
        local a,b=gem,basin
        gem=nil
        use()
        gem,basin=a,nil
        use()
        basin=b
        Game.createItem=function() return nil end
        use()
        assert(not gem.removed and lever.id==2772)
        Game.createItem=function(id,count,pos)
            assert(count==1 and id==767+aid%10 and pos.z==14)
            assert(pos.x==target[1] and pos.y==target[2])
            assert(math.abs(origin.x-pos.x)+math.abs(origin.y-pos.y)==1)
            doc=object(id)
            return doc
        end
        fn(user,lever,Position(origin.x,origin.y,13))
        assert(not doc)
        lever.stuck=true
        use()
        assert(doc.removed and not gem.removed)
        lever.stuck,gem.blocked=false,true
        use()
        assert(doc.removed and lever.id==2772 and not gem.removed)
        gem.blocked=false
        use()
        assert(not doc.removed and gem.removed==1 and lever.id==2773)
        use()
        assert(lever.id==2772 and gem.removed==1)
    end
end
assert(next(targets)==nil)
print("OK R8: six document levers, missing basin, diamond, creation, transform, payment and reset")

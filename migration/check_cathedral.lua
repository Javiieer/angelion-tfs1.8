local code=...
local LEVERS={ [6551]={33055,32487,13},[6552]={33036,32507,13},[6553]={33077,32507,13},[6554]={33089,32514,13},[6555]={33104,32514,13},[6556]={33130,32489,13} }
function Position(x,y,z) return setmetatable({x=x,y=y,z=z},{__eq=function(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end}) end
local function pos(p) return Position(table.unpack(p)) end
local function key(p) return p.x..":"..p.y..":"..p.z end
local entry=Position(32614,32482,9)
local dest=Position(32614,32483,9)
local world,timers,failCreate,failSchedule,badDestination,wrongType
local lookupCalls=0
function Item(uid) lookupCalls=lookupCalls+1;return nil end -- demonstrated native failure; must not call this
local function object(id,p,uid)
    local obj={id=id,uid=uid or 0,attrs={},p=p,removed=false}
    function obj:getId() return self.id end
    function obj:getUniqueId() return self.uid end
    function obj:getPosition() return self.p end
    function obj:transform(id) self.id=id;return true end
    function obj:getDestination() return self.destination end
    function obj:setDestination(d) if badDestination then return false end self.destination=d;return true end
    function obj:getCustomAttribute(k) return self.attrs[k] end
    function obj:setCustomAttribute(k,v) self.attrs[k]=v;return true end
    function obj:remove() assert(not self.removed);self.removed=true;return true end
    table.insert(assert(world[key(p)]),obj)
    return obj
end
function Tile(p)
    local arr=world[key(p)];if not arr then return nil end
    local t={}
    function t:getItems() local out={} for _,it in ipairs(arr) do if not it.removed then out[#out+1]=it end end return out end
    function t:getItemById(id) for _,it in ipairs(t:getItems()) do if it.id==id then return it end end end
    return t
end
Game={createItem=function(id,count,p)
    if failCreate then return nil end
    assert(id==1949 and count==1 and p==entry)
    return object(wrongType and 101 or id,p)
end}
function addEvent(fn,ms,gen)
    assert(ms==600000 and type(gen)=="number")
    if failSchedule then return 0 end
    timers[#timers+1]={fn=fn,gen=gen};return #timers
end
local function fire(j) local e=assert(timers[j]);e.fn(e.gen) end
local function reset()
    world,timers={},{};failCreate,failSchedule,badDestination,wrongType=false,false,false,false
    world[key(entry)]={};world[key(dest)]={};local sw={}
    for uid,p in pairs(LEVERS) do local pt=pos(p);world[key(pt)]={};sw[uid]=object(2772,pt,uid) end
    local foreign=object(999,entry);local other=object(998,dest)
    return assert(load(code))(),sw,foreign,other
end
local function activate(m,sw,n) assert(m.cathedral({},sw[n])) end
local function all(m,sw) for n=6551,6556 do activate(m,sw,n) end end
local function countActive(sw) local n=0 for _,v in pairs(sw) do if v.id==2773 then n=n+1 end end return n end
local function portal() return Tile(entry):getItemById(1949) end
local cases=0
-- Five, off/on, another fifth, six, repeat every switch, exact expiry/mock only.
do local m,sw,foreign,other=reset()
    for n=6551,6555 do activate(m,sw,n);assert(countActive(sw)==n-6550 and not portal() and #timers==0) end
    activate(m,sw,6555);assert(countActive(sw)==4)
    activate(m,sw,6556);assert(countActive(sw)==5 and not portal())
    activate(m,sw,6555);local tp=assert(portal());assert(tp.destination==dest and countActive(sw)==6 and #timers==1)
    for n=6551,6556 do activate(m,sw,n);assert(portal()==tp and countActive(sw)==6 and #timers==1) end
    fire(1);assert(tp.removed and not portal() and countActive(sw)==0 and not foreign.removed and not other.removed);fire(1);cases=cases+1
end
-- Mis-tagged, missing, wrong item ID, duplicate same UID, duplicate other UID.
for _,fault in ipairs({'wrong_uid','missing','wrong_id','duplicate_uid','duplicate_other'}) do
    local m,sw,foreign=reset();local p=pos(LEVERS[6556])
    if fault=='wrong_uid' then sw[6556].uid=9999 elseif fault=='missing' then sw[6556]:remove() elseif fault=='wrong_id' then sw[6556].id=1333 elseif fault=='duplicate_uid' then object(2772,p,6556) else object(2772,p,9999) end
    assert(m.cathedral({},sw[6551])==false and sw[6551].id==2772 and not portal() and #timers==0 and not foreign.removed);cases=cases+1
end
-- Spoof callback object with same UID at a wrong position must not alter switches.
do local m,sw=reset();local p=Position(1,1,1);world[key(p)]={};local spoof=object(2772,p,6551);assert(m.cathedral({},spoof)==false and countActive(sw)==0);cases=cases+1 end
-- Existing foreign portal blocks all mutation even if its destination matches.
do local m,sw,foreign=reset();local tp=object(1949,entry);tp.destination=dest;activate(m,sw,6551);assert(not tp.removed and countActive(sw)==0 and #timers==0 and not foreign.removed);cases=cases+1 end
-- Duplicate portal ambiguity rejects action before any switch mutation.
do local m,sw=reset();local a=object(1949,entry);local b=object(1949,entry);assert(m.cathedral({},sw[6551])==false and not a.removed and not b.removed and countActive(sw)==0);cases=cases+1 end
-- Replaced foreign portal is not removed by old timer, nor are its switches reset.
do local m,sw,foreign=reset();all(m,sw);portal():remove();local tp=object(1949,entry);tp.destination=dest;fire(1);assert(not tp.removed and countActive(sw)==6 and not foreign.removed);cases=cases+1 end
-- Old callback cannot touch a newer session even if destination is identical.
do local m,sw,foreign=reset();all(m,sw);portal():remove();activate(m,sw,6551);activate(m,sw,6551);local nextPortal=assert(portal());assert(#timers==2 and countActive(sw)==6);fire(1);assert(portal()==nextPortal and countActive(sw)==6);fire(2);assert(not portal() and countActive(sw)==0 and not foreign.removed);cases=cases+1 end
-- If a physical UID becomes wrong by expiry, preserve that object; other known switches reset.
do local m,sw,foreign=reset();all(m,sw);sw[6556].uid=9999;fire(1);assert(not portal() and sw[6556].id==2773 and countActive(sw)==1 and not foreign.removed);cases=cases+1 end
-- Failure to create, set destination, portal type, or schedule rolls back only last lever.
for _,fault in ipairs({'create','destination','type','timer'}) do
    local m,sw,foreign=reset();for n=6551,6555 do activate(m,sw,n) end
    if fault=='create' then failCreate=true elseif fault=='destination' then badDestination=true elseif fault=='type' then wrongType=true else failSchedule=true end
    activate(m,sw,6556);assert(countActive(sw)==5 and sw[6556].id==2772 and not portal() and #timers==0 and not foreign.removed);cases=cases+1
end
assert(lookupCalls==0)
return cases

local events, pending, actors, monsters, tiles, log = {}, {}, {}, {}, {}, {}
local nextId, spawns, removed, failAt, misplaceAt = 500, 0, 0
local function key(p) return p.x..":"..p.y..":"..p.z end
function Position(x,y,z)
    return {x=x,y=y,z=z,isSightClear=function(_,_,same) assert(same);return true end,sendMagicEffect=function(_,_) end}
end
function MoveEvent()
    return {
        type=function(s,v)s.kind=v end,
        aid=function(s,v) s.bindings=s.bindings or {};s.bindings[v]=true end,
        register=function(s) assert(not events[s.kind]);events[s.kind]=s end,
    }
end
local action
function Action()
    action={aid=function(_,v)assert(v==4214)end,register=function()end}
    return action
end
function addEvent(f,ms,...) assert(ms==5000);pending[#pending+1]={f,...} end
function Monster(id) return monsters[id] end
function Player(id) return actors[id] end
function Tile(p)
    local entry=tiles[key(p)] or {}
    return {
        getGround=function()return not entry.missing end,
        getCreatureCount=function()return entry.busy and 1 or 0 end,
        hasFlag=function(_,flag)return entry.solid and flag==TILESTATE_BLOCKSOLID end,
        getCreatures=function()return entry.creatures end,
        queryAdd=function()return entry.solid and 0 or RETURNVALUE_NOERROR end,
    }
end
CONST_ME_NONE, CONST_ME_POFF, CONST_ME_LOSEENERGY, CONST_ME_ENERGYHIT, CONST_ME_HITAREA = 0, 3, 2, 12, 10
TILESTATE_BLOCKSOLID,TILESTATE_PROTECTIONZONE,RETURNVALUE_NOERROR = 1,2,3
COMBAT_HEALING,COMBAT_HOLYDAMAGE,COMBAT_DEATHDAMAGE,COMBAT_PHYSICALDAMAGE,CONST_ME_MAGIC_BLUE=1,2,3,4,13
Game={
 createMonsterType=function(label)
  assert(label=="Alvo")
  return {register=function(_,def)
   assert(def.outfit.lookTypeEx==5787 and def.flags.attackable and def.experience==0 and #def.loot==0)
   assert(def.speed==0 and def.health==999999 and def.attacks[1].minDamage==-1)
  end}
 end,
 createMonster=function(name,pos,extended,force,fx,instance)
  assert(name=="Alvo" and not extended and not force and fx==0 and instance==0)
  spawns=spawns+1
  if spawns==failAt then return nil end
  nextId=nextId+1
  local id=nextId
  if spawns==misplaceAt then pos=Position(pos.x+3,pos.y,pos.z) end
  local m={
    getId=function()return id end,getName=function()return name end,getInstanceId=function()return instance end,
    getPosition=function()return pos end,setTarget=function(_,p)assert(p:isPlayer())end,
    remove=function()removed=removed+1;monsters[id]=nil end,
  }
  monsters[id]=m
  return m
 end,
}
local function actor(id,pos)
 local p={
  id=id,pos=pos,instance=0,
  getId=function(s)return s.id end,getPlayer=function(s)return s end,isPlayer=function()return true end,
  getPosition=function(s)return s.pos end,getInstanceId=function(s)return s.instance end,
  sendCancelMessage=function(_,msg) log[#log+1]=msg end,
  teleportTo=function(s,to,push,fx)assert(not push and fx==0);s.pos=to;return true end,
 }
 actors[id]=p
 return p
end
local function item(actionId,client,p)
 return {actionid=actionId,getId=function()return client end,getPosition=function()return p end}
end
local function flush()
 local queue=pending;pending={}
 for _,job in ipairs(queue) do job[1](table.unpack(job,2)) end
end
local targetFile, moves, doors, positions = table.unpack(arg)
dofile(targetFile);dofile(moves);dofile(doors)
for a=9000,9004 do assert(events.stepin.bindings[a] and events.stepout.bindings[a]) end
local cases=0
for line in io.lines(positions) do
 local a,b,x,y,z=line:match("(%d+) (%d+) (%d+) (%d+) (%d+)")
 local pos=Position(tonumber(x),tonumber(y),tonumber(z))
 local p=actor(3,pos);local i=item(tonumber(a),tonumber(b),pos)
 local ss,rr=spawns,removed
 assert(events.stepin.onStepIn(p,i,pos,pos) and spawns==ss+2)
 assert(events.stepin.onStepIn(p,i,pos,pos) and spawns==ss+2)
 assert(events.stepout.onStepOut(actor(11,pos),i,pos,pos) and removed==rr)
 assert(events.stepout.onStepOut(p,i,pos,pos) and removed==rr+2)
 assert(next(monsters)==nil);flush()
 cases=cases+1
end
assert(cases==60)
local pos=Position(32283,32211,9)
local i=item(9004,429,pos)
local p=actor(1,pos)
local ss,rr=spawns,removed
tiles["32284:32210:9"]={busy=true}
assert(events.stepin.onStepIn(p,i,pos,pos) and spawns==ss)
tiles={}
failAt=ss+2
assert(events.stepin.onStepIn(p,i,pos,pos) and spawns==ss+2 and removed==rr+1)
assert(next(monsters)==nil)
misplaceAt=spawns+1
assert(events.stepin.onStepIn(p,i,pos,pos) and removed==rr+2)
assert(next(monsters)==nil)
assert(events.stepin.onStepIn(p,i,pos,pos))
actors[1]=nil
flush()
assert(next(monsters)==nil and #pending==0)
p=actor(1,pos);p.instance=2;ss=spawns
assert(events.stepin.onStepIn(p,i,pos,pos) and spawns==ss)
p.instance=0
assert(events.stepin.onStepIn(p,item(9004,410,pos),pos,pos) and spawns==ss)

local gate=Position(32282,32211,9)
local di=item(4214,1646,gate)
local west=Position(32281,32211,9)
p=actor(1,west)
tiles[key(pos)]={creatures={actor(2,pos)}}
assert(action.onUse(p,di,gate,nil,gate) and key(p.pos)==key(west))
tiles={}
assert(action.onUse(p,di,gate,nil,gate) and key(p.pos)==key(pos))
assert(action.onUse(p,di,gate,nil,gate) and key(p.pos)==key(west))
p.pos=Position(32281,32210,9)
assert(not action.onUse(p,di,gate,nil,gate))
print("60 pad lifecycle cases, 6 movement edge cases, 4 gate cases, and Alvo registration data passed")

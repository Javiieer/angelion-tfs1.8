-- Offline callback test doubles; no native gate claim.
-- Run: lua check_rook_carlos_border.lua migration/lua/rook_carlos_border.lua
local STAGE,LOG,TRADE=819110686,1350865139,1483689099
local Y,Z=32252,6
local registered,config=nil,{}
Position=function(x,y,z)return{x=x,y=y,z=z}end
local function key(p)return table.concat({p.x,p.y,p.z},',')end
ITEM_ATTRIBUTE_UNIQUEID=5;CONST_ME_NONE=0;CONST_PROP_BLOCKSOLID=1
local function ground(id,aid,uid)
 return {getId=function()return id end,getActionId=function()return aid or 0 end,
   hasAttribute=function(_,a)return a==ITEM_ATTRIBUTE_UNIQUEID and uid==true end}
end
for x=32073,32076 do
 for dy=-1,1 do config[key(Position(x,Y+dy,Z))]={id=dy==0 and 7886 or 486} end
end
Tile=function(pos)
 local row=config[key(pos)];if not row then return nil end
 return {getHouse=function()return row.house end,getGround=function()return ground(row.id,row.aid,row.uid)end, getCreatureCount=function()return row.occupied and 1 or 0 end,hasProperty=function(_,_)return row.blocked==true end}
end
local town={getId=function()return 6 end,getName=function()return 'Rookgaard'end,getTemplePosition=function()return Position(32097,32219,7)end}
Town=function(id)return id==6 and town or nil end
MoveEvent=function()
 local t={}
 function t:type(v)assert(v=='stepin')end
 function t:position(...)self.positions={...}end
 function t:register()registered=self;return true end
 return t
end
assert(loadfile(arg[1]))()
assert(#registered.positions==4)
for i,p in ipairs(registered.positions) do assert(p.x==32072+i and p.y==Y and p.z==Z)end
local function actor(stage,log,trade,opts)
 opts=opts or {}
 local p={s={[STAGE]=stage,[LOG]=log,[TRADE]=trade},moves={},tutorials={},cancel={},id=math.random(1000,100000)}
 function p:getGroup()return {getAccess=function()return opts.staff or false end}end
 function p:getVocation()return {getId=function()return opts.vocation or 0 end}end
 function p:getStorageValue(id)return self.s[id] or -1 end
 function p:setStorageValue(id,v)if not opts.failwrite then self.s[id]=v end end
 function p:getTown()return {getId=function()return opts.town or 6 end}end
 function p:setTown()error('unnecessary town rewrite')end
 function p:getId()return self.id end
 function p:getPosition()return self.pos end
 function p:teleportTo(pos,_,effect)
  assert(effect==CONST_ME_NONE);self.moves[#self.moves+1]=key(pos)
  local old=self.pos;self.pos=pos
  if pos.y==Y then
   assert(registered.onStepIn({getPlayer=function()return self end},nil,pos,old))
  end
  return true
 end
 function p:sendCancelMessage(v)self.cancel[#self.cancel+1]=v end
 function p:sendTutorial(id)assert(id==14);self.tutorials[#self.tutorials+1]=id end
 return p
end
local function invoke(p,x,fromx,dy,z)
 p.pos=Position(x,Y,Z)
 return registered.onStepIn({getPlayer=function()return p end},nil,p.pos,Position(fromx,Y+dy,z or Z))
end
for x=32073,32076 do
 -- New/incomplete actors entering from the south are rejected and only
 -- returned to the exact adjacent source position; no XP/coin/town/quest grant.
 for _,s in ipairs({{-1,-1,-1},{5,5,-1},{6,6,1},{7,6,0},{8,7,1},{8,9,0},{9,7,0}}) do
  local p=actor(table.unpack(s));assert(not invoke(p,x,x,1));assert(p:getStorageValue(LOG)==s[2] and #p.tutorials==0 and #p.moves==1 and p.moves[1]==key(Position(x,Y+1,Z)))
 end
 local p=actor(8,7,0)
 assert(invoke(p,x,x,1));assert(p:getStorageValue(LOG)==8 and #p.tutorials==1 and #p.moves==0)
 assert(invoke(p,x,x,1));assert(#p.tutorials==1 and #p.moves==0)
 assert(not invoke(p,x,x,-1));assert(#p.moves==1 and p.moves[1]==key(Position(x,Y-1,Z)))
 local e=actor(5,5,-1);assert(invoke(e,x,x,-1));assert(e:getStorageValue(LOG)==5 and #e.tutorials==0)
 for nx=math.max(32073,x-1),math.min(32076,x+1) do
  local a=actor(8,7,0);assert(invoke(a,x,nx,1));assert(a:getStorageValue(LOG)==8 and #a.tutorials==1)
  if nx~=x then
   assert(invoke(p,x,nx,0));assert(#p.tutorials==1)
   local stale=actor(7,6,0);assert(not invoke(stale,x,nx,0));assert(stale:getStorageValue(LOG)==6 and #stale.tutorials==0 and #stale.moves==1 and stale.pos.x==nx and stale.pos.y==Y)
  end
 end
 local w=actor(8,7,0,{town=15});assert(not invoke(w,x,x,1));assert(w:getStorageValue(LOG)==7 and #w.moves==1 and #w.tutorials==0)
 local f=actor(8,7,0,{failwrite=true});assert(not invoke(f,x,x,1));assert(f:getStorageValue(LOG)==7 and #f.tutorials==0 and #f.moves==1)
 local u=actor(8,7,0);assert(not invoke(u,x,x,3));assert(#u.moves==0 and u:getStorageValue(LOG)==7 and #u.tutorials==0)
 assert(not invoke(u,x,x,1,7));assert(#u.moves==0 and u:getStorageValue(LOG)==7)
 local gate=config[key(Position(x,Y,Z))]
 for _,altered in ipairs({{id=486},{id=7886,aid=50089},{id=7886,uid=true},{id=7886,house=true}}) do
  config[key(Position(x,Y,Z))]=altered
  local b=actor(8,7,0);assert(not invoke(b,x,x,1));assert(b:getStorageValue(LOG)==7 and #b.moves==1 and #b.tutorials==0)
 end
 config[key(Position(x,Y,Z))]=gate
 local from=config[key(Position(x,Y+1,Z))]
 config[key(Position(x,Y+1,Z))]={id=7886}
 local badOrigin=actor(8,7,0);assert(not invoke(badOrigin,x,x,1));assert(#badOrigin.moves==0 and badOrigin:getStorageValue(LOG)==7)
 config[key(Position(x,Y+1,Z))]=from
 for _,obstructed in ipairs({{id=486,occupied=true},{id=486,blocked=true}}) do
  config[key(Position(x,Y+1,Z))]=obstructed
  local blocked=actor(5,5,-1);assert(not invoke(blocked,x,x,1));assert(#blocked.moves==0 and blocked:getStorageValue(LOG)==5 and #blocked.tutorials==0)
 end
 config[key(Position(x,Y+1,Z))]=from
 local side=actor(8,7,0);assert(not invoke(side,x,32072,0));assert(#side.moves==0 and side:getStorageValue(LOG)==7)
end
assert(invoke(actor(-1,-1,-1,{staff=true}),32073,32073,1))
assert(invoke(actor(-1,-1,-1,{vocation=1}),32076,32076,1))
assert(registered.onStepIn({getPlayer=function()return nil end},nil,Position(32073,Y,Z),Position(32073,Y+1,Z)))
print('PASS: four exact registrations, early/unknown north denial, actual stage8/log7 transition only, tutorial14 once, reverse, lateral and diagonal, stale state, mismatched town, invalid ground/AID/UID/house, rollback only ordinary adjacent including recursive lateral, blocked/occupied origin no alternative, no town mutation.')

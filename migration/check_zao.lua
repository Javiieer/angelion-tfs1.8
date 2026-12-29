local code=...
local routes={
 [4830]={2772,{32992,31539,1},{32991,31539,1},{32991,31539,4}},
 [4831]={2773,{32992,31539,4},{32991,31539,4},{32991,31539,1}},
 [4832]={2773,{32994,31547,4},{32993,31547,4},{33061,31527,10}},
 [4833]={2773,{33062,31527,10},{33061,31527,10},{32993,31547,4}},
}
local mt={__eq=function(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end}
function Position(x,y,z) return setmetatable({x=x,y=y,z=z},mt) end
local function pos(p) return Position(table.unpack(p)) end
local function key(p) return p.x..":"..p.y..":"..p.z end
local world={};function Tile(p) return world[key(p)] end
CONST_PROP_BLOCKSOLID=1;RETURNVALUE_NOERROR=0
local function tile(p)
 local t={items={},count=0,blocked=false,query=0,top=nil}
 function t:getItems() return self.items end
 function t:getTopCreature() return self.top end
 function t:getCreatureCount() return self.count end
 function t:hasProperty(k) assert(k==CONST_PROP_BLOCKSOLID);return self.blocked end
 function t:queryAdd(c) assert(c:isPlayer());return self.query end
 world[key(p)]=t;return t
end
local function lever(id,aid,p)
 local o={id=id,aid=aid,p=p}
 function o:isItem() return true end
 function o:getId() return self.id end
 function o:getActionId() return self.aid end
 function o:getPosition() return self.p end
 return o
end
local function actor(p,player)
 local o={p=p,moves=0,player=player,fail=false}
 function o:isPlayer() return self.player end
 function o:getPosition() return self.p end
 function o:teleportTo(to,force)
  assert(force==nil,'no forced teleport')
  self.moves=self.moves+1
  if self.fail then return false end
  self.p=to;return true
 end
 return o
end
local function setup(aid)
 world={};local r=routes[aid];local lp,sp,dp=pos(r[2]),pos(r[3]),pos(r[4])
 local l,s,d=tile(lp),tile(sp),tile(dp);local it=lever(r[1],aid,lp);l.items={it}
 local op=actor(Position(lp.x,lp.y+1,lp.z),true);local helper=actor(sp,true);s.top=helper;s.count=1
 return assert(load(code))(),l,s,d,it,op,helper,sp,dp
end
local function unchanged(it,op,helper,sp,oldOp,cid,aid)
 assert(it.id==cid and it.aid==aid and op.p==oldOp and op.moves==0 and helper.p==sp)
end
local cases=0
for aid,r in pairs(routes) do
 local run,l,s,d,it,op,helper,sp,dp=setup(aid);local oldOp=op.p
 assert(run(op,it,nil,nil,nil)==true);assert(helper.p==dp and helper.moves==1 and op.p==oldOp and op.moves==0 and it.id==r[1] and it.aid==aid);cases=cases+1
 for _,fault in ipairs({'empty','monster','operator_on_platform','missing_source','missing_dest','occupied','blocked','query_reject','teleport_fails','bad_aid','bad_cid','bad_position','duplicate','spoof','missing_lever_tile'}) do
  run,l,s,d,it,op,helper,sp,dp=setup(aid);oldOp=op.p
  if fault=='empty' then s.top=nil;s.count=0
  elseif fault=='monster' then s.top=actor(sp,false)
  elseif fault=='operator_on_platform' then op.p=sp;oldOp=sp;s.top=op
  elseif fault=='missing_source' then world[key(sp)]=nil
  elseif fault=='missing_dest' then world[key(dp)]=nil
  elseif fault=='occupied' then d.count=1
  elseif fault=='blocked' then d.blocked=true
  elseif fault=='query_reject' then d.query=42
  elseif fault=='teleport_fails' then helper.fail=true
  elseif fault=='bad_aid' then it.aid=9999
  elseif fault=='bad_cid' then it.id=9999
  elseif fault=='bad_position' then it.p=Position(1,1,1)
  elseif fault=='duplicate' then l.items[2]=lever(r[1],aid,it.p)
  elseif fault=='spoof' then it=lever(r[1],aid,it.p)
  elseif fault=='missing_lever_tile' then world[key(it.p)]=nil end
  local cid,tag=it.id,it.aid;local ok=run(op,it,nil,nil,nil)
  local valid=not(fault=='bad_aid' or fault=='bad_cid' or fault=='bad_position' or fault=='duplicate' or fault=='spoof' or fault=='missing_lever_tile')
  assert(ok==valid,fault);unchanged(it,op,helper,sp,oldOp,cid,tag);assert(helper.moves==(fault=='teleport_fails' and 1 or 0),fault);cases=cases+1
 end
end
return cases

local code=...
local world,spoken,changes,fail,noop
local P={ [4000]={33276,32444,8},[4001]={33281,32442,8},[4002]={33286,32444,8},[4003]={33278,32450,8},[4004]={33284,32450,8},
 [4005]={33281,32447,8},[4006]={33273,32458,8},[4007]={33273,32459,8},[4008]={33273,32457,9}}
local closed={[4005]=7534,[4006]=2474,[4007]=2475,[4008]=7351}
local lookup=0
function Item(uid) lookup=lookup+1;return nil end
local mt={__eq=function(a,b)return a.x==b.x and a.y==b.y and a.z==b.z end}
function Position(x,y,z) if type(x)=='table' then return setmetatable({x=x.x,y=x.y,z=x.z},mt) end return setmetatable({x=x,y=y,z=z},mt) end
local function pt(u)return Position(table.unpack(P[u])) end
local function key(p)return p.x..':'..p.y..':'..p.z end
local function obj(u,id,p)
 local o={uid=u,id=id,p=p,aid=0,count=1,isitem=true}
 function o:isItem()return self.isitem end
 function o:getUniqueId()return self.uid end
 function o:getId()return self.id end
 function o:getActionId()return self.aid end
 function o:getCount()return self.count end
 function o:getPosition()return self.p end
 function o:transform(id)changes[#changes+1]={self.uid,id};if fail==self.uid then return false end;if noop~=self.uid then self.id=id end;return true end
 table.insert(world[key(p)],o);return o
end
function Tile(p)local a=world[key(p)];if not a then return nil end;return {getThingCount=function()return #a end,getThing=function(_,k)return a[k+1] end}end
TALKTYPE_MONSTER_SAY=19
local player={say=function(_,msg,typ,ghost,targets,p)assert(typ==19 and ghost==false and #targets==0);spoken[#spoken+1]={msg,p};return true end}
local function fresh(pattern)
 world,spoken,changes,fail,noop={},{},{},nil,nil
 local a={}
 for u=4000,4008 do local p=pt(u);world[key(p)]={};a[u]=obj(u,closed[u] or 2063,p)end
 if pattern then for _,u in ipairs({4000,4003,4004})do a[u].id=2062 end end
 local foreign=obj(0,999,pt(4006))
 return assert(load(code))(),a,foreign
end
local function dial(m,a)return m.kosheiDial(player,a[4005],pt(4005))end
local function reset(m,a)return m.kosheiReset(player,a[4008],pt(4008))end
local function untouched(a)assert(a[4006].id==2474 and a[4007].id==2475)end
local cases=0
do local m,a,foreign=fresh(false);assert(dial(m,a) and spoken[1][1]=='CRANK' and spoken[1][2]==pt(4005) and #changes==0);untouched(a);cases=cases+1 end
do local m,a,foreign=fresh(true);assert(dial(m,a) and a[4006].id==167 and a[4007].id==163 and spoken[1][1]=='CLICK' and spoken[1][2]==Position(33275,32451,8));assert(#changes==2);assert(dial(m,a) and #changes==2);assert(reset(m,a));untouched(a);for u=4000,4004 do assert(a[u].id==2063)end;assert(#changes==7 and foreign.id==999);assert(reset(m,a) and #changes==7);cases=cases+1 end
for _,u in ipairs({4000,4002,4005,4006,4007,4008}) do
 for _,fault in ipairs({'missing','wronguid','wrongid','duplicateuid','foreign','aid','count'}) do
  local m,a=fresh(true);local o=a[u]
  if fault=='missing' then world[key(o.p)]={}
  elseif fault=='wronguid' then o.uid=123
  elseif fault=='wrongid' then o.id=9999
  elseif fault=='duplicateuid' then obj(u,o.id,o.p)
  elseif fault=='foreign' then obj(123,o.id,o.p)
  elseif fault=='aid' then o.aid=22
  elseif fault=='count' then o.count=2 end
  assert(dial(m,a)==false and #changes==0 and #spoken==0,u..fault)
  assert(reset(m,a)==false and #changes==0,u..fault)
  cases=cases+1
 end
end
do local m,a=fresh(true);assert(m.kosheiDial(player,a[4005],pt(4004))==false and #changes==0);assert(m.kosheiReset(player,a[4008],pt(4006))==false and #changes==0);cases=cases+1 end
do local m,a=fresh(true);fail=4007;assert(dial(m,a)==false);untouched(a);assert(#spoken==0);cases=cases+1 end
do local m,a=fresh(true);noop=4007;assert(dial(m,a)==false);untouched(a);assert(#spoken==0);cases=cases+1 end
assert(lookup==0);return cases

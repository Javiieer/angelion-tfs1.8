local inCode,outCode=...
local plateP,stairsP,world,transforms,fail,noop
local mt={__eq=function(a,b)return a.x==b.x and a.y==b.y and a.z==b.z end}
function Position(x,y,z) if type(x)=='table' then return setmetatable({x=x.x,y=x.y,z=x.z},mt)end return setmetatable({x=x,y=y,z=z},mt)end
plateP=Position(32225,32268,9);stairsP=Position(32225,32282,9)
local function key(p)return p.x..':'..p.y..':'..p.z end
function Tile(p)return world[key(p)] end
local function item(id,p,uid,aid)
 local v={id=id,p=p,uid=uid,aid=aid or 0,attrs={marker='kept'}}
 function v:getId()return self.id end
 function v:getPosition()return self.p end
 function v:getUniqueId()return self.uid end
 function v:getActionId()return self.aid end
 function v:transform(new)transforms=transforms+1;if fail then return false end;if not noop then self.id=new end;return true end
 return v
end
local function player(id,pos,isPlayer)
 local v={id=id,p=pos,pl=isPlayer~=false}
 function v:getId()return self.id end
 function v:isPlayer()return self.pl end
 function v:getPosition()return self.p end
 return v
end
local function tile(ground)
 local t={ground=ground,creatures={},decor={id=9999}}
 function t:getGround()return self.ground end
 function t:getCreatures()return self.creatures end
 function t:getCreatureCount()return #self.creatures end
 return t
end
local function fresh()
 transforms,fail,noop=0,false,false
 local a=item(431,plateP,10055)
 local b=item(429,stairsP,65536)
 local pt,st=tile(a),tile(b);world={[key(plateP)]=pt,[key(stairsP)]=st}
 local actor=player(100,plateP);pt.creatures={actor}
 return assert(load(inCode))(),assert(load(outCode))(),actor,a,b,pt,st
end
local function enter(fn,p,a) return fn(p,a,plateP) end
local function leave(fn,p,a) p.p=Position(32225,32267,9);return fn(p,a,plateP) end
local cases=0
do local A,B,p,a,b,pt,st=fresh();assert(enter(A,p,a) and b.id==4825 and transforms==1 and b.attrs.marker=='kept');assert(enter(A,p,a) and transforms==1);assert(leave(B,p,a) and b.id==429 and transforms==2);assert(leave(B,p,a) and transforms==2);p.p=plateP;assert(enter(A,p,a) and leave(B,p,a) and transforms==4 and b.id==429 and st.decor.id==9999);cases=cases+1 end
do local A,B,p,a,b,pt=fresh();assert(enter(A,p,a));local other=player(101,plateP);pt.creatures={p,other};assert(leave(B,p,a) and b.id==4825 and transforms==1);pt.creatures={other};assert(leave(B,other,a) and b.id==429 and transforms==2);cases=cases+1 end
do local A,B,p,a,b,pt=fresh();assert(enter(A,p,a));pt.creatures={player(102,plateP,false)};assert(leave(B,p,a) and b.id==429);cases=cases+1 end
for _,fault in ipairs({'baduid','badid','badposition','wrongEventPosition','notplayer','wrongActorPosition','wrongGround','missingPlate','missingStairs','foreignGround','foreignGroundUid','foreignGroundAid','occupiedTarget','missingTargetGround','transformFail','transformNoop'}) do
 local A,B,p,a,b,pt,st=fresh();local position=plateP
 if fault=='baduid' then a.uid=1
 elseif fault=='badid' then a.id=432
 elseif fault=='badposition' then a.p=stairsP
 elseif fault=='wrongEventPosition' then position=stairsP
 elseif fault=='notplayer' then p.pl=false
 elseif fault=='wrongActorPosition' then p.p=stairsP
 elseif fault=='wrongGround' then pt.ground=item(431,plateP,10055)
 elseif fault=='missingPlate' then world[key(plateP)]=nil
 elseif fault=='missingStairs' then world[key(stairsP)]=nil
 elseif fault=='foreignGround' then b.id=999
 elseif fault=='foreignGroundUid' then b.uid=55
 elseif fault=='foreignGroundAid' then b.aid=9
 elseif fault=='occupiedTarget' then st.creatures={player(9,stairsP)}
 elseif fault=='missingTargetGround' then st.ground=nil
 elseif fault=='transformFail' then fail=true
 elseif fault=='transformNoop' then noop=true end
 local ok=A(p,a,position)
 assert(b.id~=4825,fault)
 if fault=='transformFail' or fault=='transformNoop' then assert(transforms==1 and not ok,fault)else assert(transforms==0,fault)end
 cases=cases+1
end
do local A,B,p,a,b,pt,st=fresh();assert(enter(A,p,a));b.uid=7;assert(leave(B,p,a) and b.id==4825 and transforms==1);cases=cases+1 end
do local A,B,p,a,b,pt,st=fresh();assert(enter(A,p,a));st.creatures={player(102,stairsP)};assert(leave(B,p,a) and b.id==4825 and transforms==1);cases=cases+1 end
return cases

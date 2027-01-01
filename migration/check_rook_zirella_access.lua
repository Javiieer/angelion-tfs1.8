-- Offline callback contract; actual native proof is separate.
local STAGE,LOG,SHOVEL,ROPE=908774037,1406724280,515763662,867140593
ITEM_ATTRIBUTE_UNIQUEID=1; RETURNVALUE_NOERROR=0; CONTAINER_POSITION=65535; CONST_ME_NONE=0; MESSAGE_EVENT_ADVANCE=1
Position=function(x,y,z)return{x=x,y=y,z=z}end
local function key(p)return string.format("%d,%d,%d",p.x,p.y,p.z)end
local doorP=Position(32058,32266,7)
local outside=Position(32058,32267,7)
local inside=Position(32058,32265,7)
local shovelP=Position(32059,32265,7)
local ropeP=Position(32067,32264,8)
local pileP=Position(32070,32266,7)
local pileStand=Position(32070,32267,7)
local spot=Position(32070,32266,8)
local ropeStand=Position(32069,32265,8)
local ropeChestStand=Position(32068,32265,8)
local inv=Position(65535,5,0)
local tiles={}
local function newItem(id,pos)
 local self={id=id,pos=pos,aid=0,uid=false,movable=false,decays=0}
 function self:getId() return self.id end
 function self:getPosition() return self.pos end
 function self:getActionId() return self.aid end
 function self:hasAttribute(a) return a==ITEM_ATTRIBUTE_UNIQUEID and self.uid end
 function self:getType()return {isMovable=function()return self.movable end}end
 function self:transform(v) if self.failTransform then return false end;self.id=v;return true end
 function self:decay()self.decays=self.decays+1 end
 function self:isItem()return true end
 return self
end
local function addTile(pos,ground,items)
 local self={ground=newItem(ground,pos),items=items or {},occupants=0,blocked=false,house=false}
 tiles[key(pos)]=self
 function self:getGround()return self.ground end
 function self:getHouse()return self.house and {} or nil end
 function self:getCreatureCount()return self.occupants end
 function self:getItems()return self.items end
 function self:getItemById(n)for _,i in ipairs(self.items)do if i.id==n then return i end end end
 function self:queryAdd()return self.blocked and 1 or RETURNVALUE_NOERROR end
 function self:isWalkable()return not self.blocked end
 function self:isRopeSpot()return self.ground.id==386 end
 return self
end
Tile=function(p)return tiles[key(p)] end
local door=newItem(6898,doorP);local dt=addTile(doorP,408,{door})
local outsideT=addTile(outside,103);addTile(inside,408)
local shovelChest=newItem(7757,shovelP);local carpet=newItem(5594,shovelP)
local st=addTile(shovelP,408,{carpet,shovelChest})
local ropeChest=newItem(7757,ropeP);local rt=addTile(ropeP,352,{ropeChest})
local pt=addTile(pileP,7749);local upstairs=addTile(pileStand,4515);local spotT=addTile(spot,386)
local player={pos=outside,storage={},inventory={},voc=0,staff=false,denied=0,teleports=0}
function player:getPosition()return self.pos end
function player:getVocation()return{getId=function()return self.voc end}end
function player:getGroup()return{getAccess=function()return self.staff end}end
function player:getStorageValue(k)return self.storage[k] or -1 end
function player:setStorageValue(k,v)if not self.failStore then self.storage[k]=v end end
function player:getPlayer()return self end
function player:getItemCount(i)return self.inventory[i] or 0 end
function player:sendCancelMessage()self.denied=self.denied+1 end
function player:sendTextMessage()end
function player:teleportTo(p)self.pos=p;self.teleports=self.teleports+1;return true end
function player:addItem(id,n,drop)
 assert(n==1 and drop==false)
 if self.full then return nil end
 self.inventory[id]=(self.inventory[id] or 0)+1
 local x=newItem(id,inv);function x:remove(n)player.inventory[id]=player.inventory[id]-n;return true end
 return x
end
local genericShovel, nativeRope=0,0
onUseShovel=function(...)genericShovel=genericShovel+1;return "native shovel"end
onUseRope=function(...)nativeRope=nativeRope+1;player.pos=pileStand;return true end
local m=dofile(arg[1] or "migration/lua/rook_zirella_access.lua")
local other=Position(32060,32266,7)
assert(m.useDoor(player,door,other)==nil and m.stepDoor(player,door,other,outside)==nil and m.closeDoor(player,door,other)==nil)
assert(m.shovel(player,newItem(3457,inv),inv,nil,other,false)=="native shovel" and genericShovel==1)
assert(m.rope(player,newItem(7884,inv),inv,nil,other,false)==false and nativeRope==0)
assert(m.useDoor(player,door,doorP) and door.id==6898) -- early
player.storage[STAGE]=8;player.storage[LOG]=7;assert(m.useDoor(player,door,doorP) and door.id==6898)
player.storage[LOG]=8;player.voc=1;assert(m.useDoor(player,door,doorP) and door.id==6898)
player.voc=0;player.staff=true;assert(m.useDoor(player,door,doorP) and door.id==6898)
player.staff=false;door.uid=true;assert(m.useDoor(player,door,doorP) and door.id==6898)
door.uid=false;door.aid=1;assert(m.useDoor(player,door,doorP) and door.id==6898)
door.aid=0;dt.occupants=1;assert(m.useDoor(player,door,doorP) and door.id==6898)
dt.occupants=0;assert(m.useDoor(player,door,doorP) and door.id==6899 and player.teleports==0)
player.pos=doorP;dt.occupants=1;assert(m.stepDoor(player,door,doorP,outside) and player.teleports==0)
-- Other player cannot pass through open door; exact original tile only.
player.storage[STAGE]=7;assert(not m.stepDoor(player,door,doorP,outside) and key(player.pos)==key(outside) and player.teleports==1)
player.pos=doorP;outsideT.blocked=true;assert(not m.stepDoor(player,door,doorP,outside) and player.teleports==1)
outsideT.blocked=false;outsideT.occupants=1;assert(not m.stepDoor(player,door,doorP,outside) and player.teleports==1)
outsideT.occupants=0;assert(not m.stepDoor(player,door,doorP,Position(1,1,7)) and player.teleports==1)
player.storage[STAGE]=8;dt.occupants=0;player.pos=inside
local loose=newItem(3003,doorP);loose.movable=true;dt.items={door,loose};assert(m.closeDoor(player,door,doorP) and door.id==6899)
dt.items={door};assert(m.closeDoor(player,door,doorP) and door.id==6898)
-- Chest only actual item, exact interior staging, requested stage/log; full capacity no ground fallback.
assert(m.chest(player,carpet,shovelP)==false)
player.pos=outside;assert(m.chest(player,shovelChest,shovelP) and player:getItemCount(7883)==0)
player.pos=inside;player.full=true;assert(m.chest(player,shovelChest,shovelP) and player:getStorageValue(SHOVEL)==-1)
player.full=false;player.failStore=true;assert(m.chest(player,shovelChest,shovelP) and player:getItemCount(7883)==0 and player:getStorageValue(SHOVEL)==-1)
player.failStore=false;assert(m.chest(player,shovelChest,shovelP) and player:getItemCount(7883)==1 and player:getStorageValue(SHOVEL)==1)
assert(m.chest(player,shovelChest,shovelP) and player:getItemCount(7883)==1)
player.pos=pileStand;local shovel=newItem(7883,inv)
assert(m.shovel(player,newItem(3457,inv),inv,pt.ground,pileP,false) and pt.ground.id==7749)
assert(m.shovel(player,shovel,inv,pt.ground,pileP,false) and pt.ground.id==7755 and pt.ground.decays==1)
assert(not m.shovel(player,shovel,inv,pt.ground,pileP,false) and pt.ground.decays==1)
player.pos=ropeChestStand;player.storage[SHOVEL]=-1;assert(m.chest(player,ropeChest,ropeP) and player:getItemCount(7884)==0)
player.storage[SHOVEL]=1;player.full=true;assert(m.chest(player,ropeChest,ropeP) and player:getStorageValue(ROPE)==-1)
player.full=false;assert(m.chest(player,ropeChest,ropeP) and player:getItemCount(7884)==1 and player:getStorageValue(ROPE)==1)
assert(m.chest(player,ropeChest,ropeP) and player:getItemCount(7884)==1)
player.pos=ropeStand;local rope=newItem(7884,inv)
upstairs.blocked=true;assert(not m.rope(player,rope,inv,spotT.ground,spot,false) and nativeRope==0)
upstairs.blocked=false;upstairs.ground.id=103;assert(not m.rope(player,rope,inv,spotT.ground,spot,false) and nativeRope==0)
upstairs.ground.id=4515;assert(m.rope(player,rope,inv,spotT.ground,spot,false) and nativeRope==1 and key(player.pos)==key(pileStand))
assert(player.storage[STAGE]==8 and player.storage[LOG]==8 and player.inventory[7883]==1 and player.inventory[7884]==1)
print("PASS: exact door/rollback/close, stage/vocation/staff, no arbitrary relocation, carried-only capacity/claim/repeat, shovel transform+decay, native rope, unrelated fallback")

-- Match the pinned native Action:position(Position) binding (not array overload).
local registered={}
Action=function()
 local a={positions={},ids={}}
 function a:position(pos) assert(type(pos)=="table" and type(pos.x)=="number" and type(pos.y)=="number" and type(pos.z)=="number");self.positions[#self.positions+1]=key(pos);return true end
 function a:id(id)self.ids[#self.ids+1]=id;return true end
 function a:register()registered[#registered+1]=self;return true end
 return a
end
local oldDofile=dofile
dofile=function(path)if path=="data/angelion/rook_zirella_access.lua" then return m end;return oldDofile(path)end
oldDofile(arg[2] or "migration/lua/rook_zirella_access_actions.lua")
assert(#registered==2 and #registered[1].positions==2 and registered[1].positions[1]==key(shovelP) and registered[1].positions[2]==key(ropeP) and registered[2].ids[1]==7884)
print("PASS: individual native position registrations and tutorial rope ID")

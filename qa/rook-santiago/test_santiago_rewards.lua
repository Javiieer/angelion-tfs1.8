local rewards = assert(loadfile(assert(arg[1])))()
RETURNVALUE_NOERROR, CONST_SLOT_ARMOR = 1, 4
local keys={stage=100,log=101}
local point={x=32034,y=32276,z=5}
local chest={getId=function() return 7757 end,getPosition=function() return point end}
local wrong={getId=function() return 7757 end,getPosition=function() return {x=32033,y=32275,z=7} end}
local p={s={}, stock={}, xp=0}
local destroyed, made, failedCreate, failedFill=0,0,false,false
function Game_createItem(id, count)
	assert(id==2853 and count==1)
	if failedCreate then return nil end
	made=made+1
	return {
		addItem=function(self,i,c) assert(i==3562 and c==1); if not failedFill then self.coat=i;return true end end,
		remove=function() destroyed=destroyed+1 end,
	}
end
Game={createItem=Game_createItem}
function p:getStorageValue(k) return self.s[k] or -1 end
function p:setStorageValue(k,v) self.s[k]=v end
function p:addItemEx(bag, drop)
	assert(drop==false and bag.coat==3562)
	if self.full then return 2 end
	self.bag=bag
	return 1
end
function p:getSlotItem(slot)
	assert(slot==CONST_SLOT_ARMOR)
	if self.armor then return {getId=function() return self.armor end} end
end
function p:addItem(id, count, drop)
	assert(drop==false and count==1)
	if self.full then return nil end
	self.stock[id]=(self.stock[id] or 0)+count
	return true
end
function p:getItemCount(id) return self.stock[id] or 0 end
function p:removeItem(id,n)
	if self.failRemove or self:getItemCount(id)<n then return false end
	self.stock[id]=self.stock[id]-n
	return true
end
function p:addExperience(e) self.xp=self.xp+e end
assert(rewards.claimChest(p,wrong,keys)=="not_tutorial_chest")
assert(rewards.claimChest(p,chest,keys)=="talk_to_santiago")
assert(made==0)
p.s[100]=2
failedCreate=true
assert(rewards.claimChest(p,chest,keys)=="unavailable" and p.s[100]==2)
failedCreate=false
failedFill=true
assert(rewards.claimChest(p,chest,keys)=="unavailable" and destroyed==1 and p.s[100]==2)
failedFill=false
p.full=true
assert(rewards.claimChest(p,chest,keys)=="no_space" and p.s[100]==2 and destroyed==2 and not p.bag)
p.full=false
assert(rewards.claimChest(p,chest,keys)=="received" and p.s[100]==3 and p.s[101]==3 and p.bag)
assert(rewards.claimChest(p,chest,keys)=="already_claimed" and made==3)
assert(rewards.claimWeapon(p,keys)=="wear_coat")
p.armor=3563
assert(rewards.claimWeapon(p,keys)=="wear_coat")
p.armor=3562
p.full=true
assert(rewards.claimWeapon(p,keys)=="no_space" and p.s[100]==3)
p.full=false
assert(rewards.claimWeapon(p,keys)=="received" and p.s[100]==5 and p.s[101]==4 and p.stock[3270]==1)
assert(rewards.claimWeapon(p,keys)=="not_ready" and p.stock[3270]==1)
p.stock[7882]=2
assert(rewards.turnInLegs(p,keys)=="missing_legs" and p.stock[7882]==2 and p.xp==0)
p.stock[7882]=4
p.failRemove=true
assert(rewards.turnInLegs(p,keys)=="missing_legs" and p.stock[7882]==4 and p.xp==0)
p.failRemove=false
assert(rewards.turnInLegs(p,keys)=="received" and p.stock[7882]==1 and p.xp==100 and p.s[100]==7 and p.s[101]==5)
assert(rewards.turnInLegs(p,keys)=="not_ready" and p.stock[7882]==1 and p.xp==100)
p.s[100]=10
p.full=true
assert(rewards.claimFish(p,keys)=="no_space" and p.s[100]==10)
p.full=false
assert(rewards.claimFish(p,keys)=="received" and p.stock[3578]==1 and p.s[100]==11 and p.s[101]==9)
local relog=setmetatable({s=p.s,stock=p.stock},{__index=p})
assert(rewards.claimFish(relog,keys)=="not_ready" and p.stock[3578]==1)
assert(rewards.claimChest(relog,chest,keys)=="already_claimed")
print("PASS: Santiago reward scenarios (Lua doubles, not an Astra session)")

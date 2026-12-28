local dir = assert(arg[1])
local raw = assert(loadfile(dir .. "/data/lib/angelion/qa/santiago_rewards.lua"))()
dofile = function(name)
	assert(name=="data/lib/angelion/qa/santiago_rewards.lua")
	return raw
end
RETURNVALUE_NOERROR, CONST_SLOT_ARMOR = 1, 4
CALLBACK_GREET, CALLBACK_MESSAGE_DEFAULT, CALLBACK_REMOVE_INTERACTION = 1,2,3
MESSAGE_GREET,MESSAGE_FAREWELL,MESSAGE_WALKAWAY = 4,5,6
CONST_ME_TUTORIALARROW, CONST_ME_GIFT_WRAPS, CONST_ME_MORTAREA = 7,8,9
local q={SantiagoNpcGreetStorage=101,SantiagoQuestLog=102}
Storage = {Quest={U8_2={TheBeginningQuest=q}}}
local callbacks = {}
KeywordHandler={new=function() return {} end}
FocusModule={new=function() return {} end}
local p={s={}, items={}, health=150, xp=0}
local handler={
	setCallback=function(_,k,f) callbacks[k]=f end,
	setMessage=function() end,
	say=function() end,
	addModule=function() end,
	removeInteraction=function(_,npc,creature) callbacks[CALLBACK_REMOVE_INTERACTION](npc,creature) end,
	resetNpc=function() end,
	checkInteraction=function() return true end,
}
NpcHandler={new=function() return handler end}
table.contains=function(t,v) for _,x in ipairs(t) do if x==v then return true end end return false end
MsgContains=function(m,n) return m==n end
Position=function(x,y,z) return {x=x,y=y,z=z,sendMagicEffect=function() end} end
Player=function(p) return p end
local npc={getPosition=function() return Position(0,0,0) end}
Game={
	createNpcType=function(name) assert(name=="Santiago");return {register=function() end} end,
	createItem=function(id) assert(id==2853);return {addItem=function(_,i) assert(i==3562);return true end} end,
}
function p:getStorageValue(k) return self.s[k] or -1 end
function p:setStorageValue(k,v) self.s[k]=v end
function p:getId() return 17 end
function p:getPosition() return Position(32032,32274,6) end
function p:sendTutorial() end
function p:getSlotItem() return self.armor and {getId=function() return self.armor end} or nil end
function p:addItemEx(_,drop) assert(drop==false);self.items[3562]=1;return RETURNVALUE_NOERROR end
function p:addItem(id,n,drop) assert(drop==false);if not self.full then self.items[id]=(self.items[id] or 0)+n;return true end end
function p:getItemCount(i) return self.items[i] or 0 end
function p:removeItem(i,n) assert(self.items[i]>=n);self.items[i]=self.items[i]-n;return true end
function p:addExperience(x) self.xp=self.xp+x end
function p:getHealth() return self.health end
function p:addHealth(change) self.health=self.health+change end
function p:addMapMark() self.mapmark=true end
local chest={getId=function() return 7757 end,getPosition=function() return Position(32034,32276,5) end}
assert(loadfile(dir .. "/data/npc/crystalserver/quests/santiago.lua"))()
local function greet() return callbacks[CALLBACK_GREET](npc,p) end
local function say(w) return callbacks[CALLBACK_MESSAGE_DEFAULT](npc,p,1,w) end
local function stage(n) assert(p.s[101]==n, ("%s != %d"):format(tostring(p.s[101]),n)) end
greet(); stage(1); say("yes"); say("yes"); stage(2)
assert(raw.claimChest(p,chest,{stage=101,log=102})=="received");stage(3)
greet();p.armor=3563;say("yes");say("action");assert(not p.items[3270]);stage(3)
p.armor=3562;say("yes");p.full=true;say("action");stage(3)
p.full=false;say("action");stage(5);assert(p.items[3270]==1)
assert(greet()==false);p.items[7882]=4;assert(greet());stage(7);assert(p.xp==100 and p.items[7882]==1)
callbacks[CALLBACK_REMOVE_INTERACTION](npc,p);greet();say("right");stage(8);assert(p.xp==100)
say("hurt");stage(9);p.health=4;say("okay");assert(p.health==1);stage(10)
p.full=true;say("yes");stage(10);assert(not p.items[3578])
p.full=false;say("yes");stage(11);assert(p.items[3578]==1)
say("easy");stage(12)
callbacks[CALLBACK_REMOVE_INTERACTION](npc,p);greet();say("zirella");stage(13)
assert(p.xp==100 and p.items[3578]==1 and p.mapmark)
print("PASS: Santiago dialogue from greet through chest, club, three legs, heal and Zirella handoff (Lua fixture).")

local script,module = assert(arg[1]),assert(arg[2])
local src = assert(loadfile(module))()
local realDofile=dofile
dofile=function(path) assert(path=="data/lib/angelion/qa/santiago_rewards.lua"); return src end
local action,event
Action=function()
	action={aid=function(self,n) self.selector=n end,register=function() return true end}
	return action
end
GlobalEvent=function()
	event={type=function(self,t) assert(t=="startup") end,register=function() return true end}
	return event
end
Position=function(x,y,z) return {x=x,y=y,z=z} end
local pos=Position(32034,32276,5)
local chest={aid=0,getId=function() return 7757 end,getPosition=function() return pos end}
function chest:getActionId() return self.aid end
function chest:hasAttribute() return self.unique end
function chest:setActionId(n) self.aid=n; self.changed=(self.changed or 0)+1;return true end
Tile=function(p)
	assert(p.x==pos.x and p.y==pos.y and p.z==pos.z)
	return {getItemById=function(_,id) assert(id==7757);return chest end}
end
local warnings={}
logWarning=function(m) warnings[#warnings+1]=m end
assert(loadfile(script))()
assert(action.selector==62436)
assert(event.onStartup() and chest.aid==0 and #warnings==1)
Storage={Quest={U8_2={TheBeginningQuest={SantiagoNpcGreetStorage=101,SantiagoQuestLog=102}}}}
chest.aid=74
assert(event.onStartup() and chest.aid==74 and #warnings==2)
chest.aid=0; chest.unique=true
assert(event.onStartup() and chest.aid==0 and #warnings==3)
chest.unique=false
assert(event.onStartup() and chest.aid==62436 and chest.changed==1)
assert(event.onStartup() and chest.changed==1 and #warnings==3)
local p={getStorageValue=function() return -1 end,sendCancelMessage=function(self,m) self.message=m end}
assert(action.onUse(p,chest) and p.message=="Talk to Santiago first.")
local other={getId=chest.getId,getPosition=function() return Position(32033,32275,7) end}
assert(action.onUse(p,other)==false)
dofile=realDofile
print("PASS: exact chest binding, missing storage, existing selectors, repeat startup and adjacent chest")

local event
VOCATION={ID={NONE=0,SORCERER=1,DRUID=2,PALADIN=3,KNIGHT=4,MASTER_SORCERER=5,ELDER_DRUID=6,ROYAL_PALADIN=7,ELITE_KNIGHT=8,MONK=9,EXALTED_MONK=10}}
configManager={getBoolean=function() return true end}
configKeys={MONK_VOCATION_ENABLED=1}
function CreatureEvent(name)
 assert(name=='FirstItems')
 return {register=function(self) event=self end}
end
dofile(assert(arg[1]))
local function player(v,last,town,level,x,y,z)
 local p={awards={},nested={}}
 function p:getVocation() return {getId=function() return v end} end
 function p:getLastLoginSaved() return last end
 function p:getTown() return town and {getId=function() return town end} end
 function p:getLevel() return level end
 function p:getPosition() return {x=x,y=y,z=z} end
 function p:addItem(id)
  self.awards[#self.awards+1]=id
  return {addItem=function(_,id2) self.nested[#self.nested+1]=id2 end}
 end
 return p
end
local p=player(0,0,6,1,31975,32277,7)
assert(event.onLogin(p) and #p.awards==0 and #p.nested==0)
p=player(0,100,6,1,31976,32277,7)
assert(event.onLogin(p) and #p.awards==0)
for _,x in ipairs({{0,0,6,1,31976,32277,7},{0,0,2,1,31975,32277,7},
 {0,0,6,2,31975,32277,7},{1,0,6,1,31975,32277,7}}) do
 p=player(table.unpack(x));assert(event.onLogin(p) and #p.awards>0 and #p.nested>0)
end
print('PASS: beach reaches empty inventory; relog and four non-target cases unchanged')

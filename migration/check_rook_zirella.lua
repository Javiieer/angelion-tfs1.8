-- Run from repository root: lua migration/check_rook_zirella.lua migration/lua/rook_zirella.lua
-- Offline doubles; native evidence is separate.
local states, speeches, focused = {}, {}, {}
local H
Angelion18 = {environment=function() return _G end}
KeywordHandler={new=function() return {} end}
NpcHandler={new=function()
 H={callbacks={}, messages={}}
 function H:setCallback(k,v) self.callbacks[k]=v end
 function H:setMessage(k,v) self.messages[k]=v end
 function H:addModule(_) end
 function H:say(msg,cid) speeches[#speeches+1]={msg,cid} end
 function H:isFocused(cid) return focused[cid] end
 return H
end}
NpcSystem={parseParameters=function() end}
FocusModule={new=function() return {} end}
CALLBACK_ONRELEASEFOCUS=19; CALLBACK_GREET=5; CALLBACK_MESSAGE_DEFAULT=7
MESSAGE_GREET=1; MESSAGE_FAREWELL=2; MESSAGE_WALKAWAY=3
CONST_ME_TUTORIALARROW=56; CONST_ME_GIFT_WRAPS=28
Position=function() return {sendMagicEffect=function() end} end
Player=function(cid)
 local p=states[cid]; if not p then return nil end
 return {
  getStorageValue=function(_,k) return p[k] or -1 end,
  setStorageValue=function(_,k,v) p[k]=v end,
  addExperience=function(_,x) p.exp=p.exp+x end,
  getPosition=function() return Position() end,
 }
end
local st,lg=908774037,1406724280
for i=1,3 do states[i]={exp=0} end
assert(loadfile(arg[1]))()
local function dialogue(i,word) H.callbacks[7](i,1,word) end
local function greet(i) focused[i]=true; assert(H.callbacks[5](i)) end
local function leave(i) focused[i]=nil; assert(H.callbacks[19](i)) end
local function check(i,s,l) assert((states[i][st] or -1)==s and (states[i][lg] or -1)==l) end
greet(1); dialogue(1,"yesterday"); check(1,-1,-1)
dialogue(1,"quest"); check(1,-1,-1); dialogue(1,"yes"); check(1,1,1)
greet(2); dialogue(2,"quest"); check(2,-1,-1)
leave(1); dialogue(1,"help"); check(1,1,1)
greet(1); dialogue(1,"help"); check(1,2,2)
dialogue(1,"dead trees"); check(1,3,3)
dialogue(1,"branches"); check(1,4,4)
dialogue(1,"pushing"); check(1,5,5)
dialogue(1,"cart"); check(1,6,6)
assert(type(speeches[#speeches][1])=="table" and #speeches[#speeches][1]==4)
dialogue(1,"yes"); check(1,6,6); assert(states[1].exp==0)
assert(type(speeches[#speeches][1])=="table" and #speeches[#speeches][1]==3)
-- Stage7 is an external action fixture only, not a native map claim.
states[1][st]=7; states[1][lg]=7; leave(1); greet(1)
dialogue(1,"quest"); check(1,7,7); assert(states[1].exp==0)
dialogue(1,"yes"); check(1,8,8); assert(states[1].exp==50)
dialogue(1,"yes"); check(1,8,8); assert(states[1].exp==50)
leave(1); greet(1); dialogue(1,"yes"); assert(states[1].exp==50)
dialogue(2,"yes"); check(2,1,1)
states[2][st]=6; states[2][lg]=6
dialogue(2,"help"); check(2,6,6); assert(states[2].exp==0)
dialogue(3,"yes"); check(3,-1,-1)
print("PASS: 3 participants, initial consent, exact keyword progression 1..6, multipart, focus isolation, stale-state denial, stage7 external fixture, reward once, no unfocused write")

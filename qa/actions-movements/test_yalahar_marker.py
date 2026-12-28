"""Targeted real callback mocks for the Yalahar army progression gap."""
import unittest
from pathlib import Path
from lupa.lua55 import LuaRuntime
ROOT=Path(__file__).parent
SOURCE=(ROOT/'data/scripts/movements/angelion_qa_stage2_story_flags.lua').read_text('utf8')
STUB=r'''
TALKTYPE_MONSTER_SAY=19
local events={}
function MoveEvent()
 local e={}
 function e:type(kind) assert(kind=="stepin");return true end
 function e:aid(aid)self.aidId=aid end
 function e:register() assert(not events[self.aidId]);events[self.aidId]=self;return true end
 return e
end
local markerPos={x=32780,y=31161,z=14}
local function make(seed)
 local p={values={},writes={},sayings={}}
 for k,v in pairs(seed or {}) do p.values[k]=v end
 function p:getPlayer() return self end
 function p:getStorageValue(key)
  local v=self.values[key];if v==nil then return -1 end;return v
 end
 function p:setStorageValue(key,value)
  self.values[key]=value;self.writes[#self.writes+1]={key,value}
 end
 function p:say(text,kind)
  assert(kind==TALKTYPE_MONSTER_SAY);self.sayings[#self.sayings+1]=text
 end
 return p
end
function seed(faction,legacy)
 local own,opposite,clearance
 if faction==3 then own,opposite,clearance=102503,102502,102505
 else own,opposite,clearance=102502,102503,102504 end
 local p=make({[102500]=faction,[102501]=faction,[58260]=1,[own]=2,[clearance]=1,[10510]=legacy or -1})
 return p,own,opposite,clearance
end
local function item(aid,cid)
 return {getActionId=function() return aid end,getId=function() return cid end}
end
function trigger(p,aid,cid,pos,eventAid)
 return events[eventAid or 58262].onStepIn(p,item(aid or 58262,cid or 7739),pos or markerPos,{x=32780,y=31162,z=14})
end
function countWrites(p,key)
 local count=0
 for _,w in ipairs(p.writes) do if w[1]==key then count=count+1 end end
 return count
end
function originalMarker(p,n)
 assert(p:getStorageValue(10510)==1)
 assert(#p.sayings==n)
 if n==1 then assert(p.sayings[1]=="It seems by defating Azerus you have stopped this army from entering your world! Better leave this gastly place forever.") end
end
function validWrites(p,own,legacy)
 for _,w in ipairs(p.writes) do
  assert(w[1]==own or (legacy and w[1]==10510), "unexpected key "..w[1])
 end
end
'''
class YalaharMarker(unittest.TestCase):
    def checked(self,code):
        l=LuaRuntime()
        l.execute(STUB)
        l.execute(SOURCE)
        l.execute(code)

    def test_both_factions_advance_and_repeated_step_idempotent(self):
        self.checked('''
for _,faction in ipairs({3,4}) do
 local p,own,opposite,clearance=seed(faction)
 assert(trigger(p) and p:getStorageValue(own)==3)
 assert(p:getStorageValue(opposite)==-1 and p:getStorageValue(clearance)==1)
 assert(p:getStorageValue(58260)==1 and p:getStorageValue(102500)==faction and p:getStorageValue(102501)==faction)
 originalMarker(p,1);validWrites(p,own,true)
 assert(countWrites(p,own)==1 and countWrites(p,10510)==1)
 assert(trigger(p));originalMarker(p,1);assert(#p.writes==2)
end''')

    def test_existing_legacy_marker_reconciles_only_on_physical_step(self):
        self.checked('''
for _,faction in ipairs({3,4}) do
 local p,own=seed(faction,1)
 assert(p:getStorageValue(own)==2 and #p.writes==0)
 assert(trigger(p,58262,7739,{x=32780,y=31162,z=14}))
 assert(p:getStorageValue(own)==2 and #p.writes==0)
 assert(trigger(p));assert(p:getStorageValue(own)==3)
 originalMarker(p,0);validWrites(p,own,false)
 assert(countWrites(p,own)==1 and countWrites(p,10510)==0)
end''')

    def test_invalid_faction_or_wrong_clearance_or_missing_permission(self):
        self.checked('''
for _,faction in ipairs({3,4}) do
 for _,case in ipairs({{102500,-1},{102500,2},{102501,-1},{102501,2},{58260,-1},{58260,0},{58260,2}}) do
 local p,own=seed(faction)
 p.values[case[1]]=case[2]
 assert(trigger(p));assert(p:getStorageValue(own)==2 and countWrites(p,own)==0)
 originalMarker(p,1);assert(#p.writes==1 and p.writes[1][1]==10510)
 end
 local p,own=seed(faction)
 p.values[102501]=7-faction
 assert(trigger(p));assert(p:getStorageValue(own)==2 and #p.writes==1)
 for _,v in ipairs({-1,0,2}) do
 local p,own,opposite,clearance=seed(faction)
 p.values[clearance]=v;p.values[faction==3 and 102504 or 102505]=1
 assert(trigger(p));assert(p:getStorageValue(own)==2 and #p.writes==1)
 end
end''')

    def test_ambiguous_opposite_stage_and_completed_stage_preserved(self):
        self.checked('''
for _,faction in ipairs({3,4}) do
 for _,v in ipairs({1,2,3,4}) do
 local p,own,opposite=seed(faction);p.values[opposite]=v
 assert(trigger(p));assert(p:getStorageValue(own)==2 and p:getStorageValue(opposite)==v and #p.writes==1)
 end
 for _,v in ipairs({-1,0,1,3,4,5}) do
 local p,own=seed(faction);p.values[own]=v
 assert(trigger(p));assert(p:getStorageValue(own)==v and #p.writes==1)
 end
 local p,own,opposite=seed(faction);p.values[opposite]=0
 assert(trigger(p));assert(p:getStorageValue(own)==3 and p:getStorageValue(opposite)==0)
end''')

    def test_wrong_marker_item_position_nonplayer_and_other_legacy_value(self):
        self.checked('''
for _,faction in ipairs({3,4}) do
 local p,own=seed(faction)
 assert(trigger(p,1,7739));assert(trigger(p,58262,1))
 assert(trigger(p,58262,7739,{x=32781,y=31161,z=14}))
 assert(trigger(p,58262,7739,{x=32780,y=31161,z=13}))
 assert(#p.writes==0 and p:getStorageValue(own)==2 and p:getStorageValue(10510)==-1)
 assert(trigger({getPlayer=function()return nil end}))
 for _,v in ipairs({0,2,4}) do
 local p,own=seed(faction,v);assert(trigger(p));assert(#p.writes==0 and p:getStorageValue(own)==2)
 end
end''')

    def test_other_marker_and_reward_clearance_are_untouched(self):
        self.checked('''
local p,own,opposite,clearance=seed(3)
 p.values[102504]=77
 assert(trigger(p,62325,353,{x=33082,y=31532,z=7},62325))
 assert(p:getStorageValue(7343)==1 and p:getStorageValue(own)==2 and p:getStorageValue(10510)==-1)
 assert(#p.writes==1 and #p.sayings==1 and p.sayings[1]=="You have found the passage through the mountains and can report about your success.")
 assert(trigger(p,62325,353,{x=33082,y=31533,z=7},62325))
 assert(#p.writes==1)
 assert(trigger(p));assert(p:getStorageValue(own)==3 and p:getStorageValue(102504)==77 and p:getStorageValue(clearance)==1)
 local q,k=seed(4);q.values[102505]=45
 assert(trigger(q));assert(q:getStorageValue(k)==3 and q:getStorageValue(102504)==1 and q:getStorageValue(102505)==45)
''')

if __name__=='__main__':unittest.main()

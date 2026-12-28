-- Lua fixture for the opt-in XML Seymour, using numeric callback IDs.
local path = assert(arg[1], "Usage: lua migration/test_seymour.lua SCRIPT")
local callbacks, players, said = {}, {}, {}
local h = {
    isFocused=function(_,cid) return cid ~= 999 end,
    say=function(_,text,cid) said[cid]=text end,
    setCallback=function(_,id,f) callbacks[id]=f end,
    addModule=function() end,
    onCreatureDisappear=function() end,
}
local function player(id, boxes)
    local p={boxes=boxes, helmets=0}
    function p:getItemCount(item) assert(item==2856); return self.boxes end
    function p:exchangeItemsExact(a,b,c,d)
        assert(a==2856 and b==1 and c==3374 and d==1)
        if self.full or self.boxes<1 then return false end
        self.boxes=self.boxes-1; self.helmets=self.helmets+1; return true
    end
    players[id]=p
    return p
end
Player=function(cid) return players[cid] end
NpcHandler={new=function() return h end}
KeywordHandler={new=function() return {} end}
NpcSystem={parseParameters=function(x) assert(x==h) end}
FocusModule={new=function() return {} end}
Angelion18={client=function(id) return assert(({[1990]=2856,[2480]=3374})[id]) end}
CALLBACK_GREET, CALLBACK_FAREWELL, CALLBACK_MESSAGE_DEFAULT = 1, 2, 3

dofile(path)
local function say(cid,text) return callbacks[3](cid,4,text) end
local a,b=player(1,2),player(2,0)
assert(not say(999,'present box'))
assert(not say(1,'yes'))
assert(say(1,' Present Box '))
assert(not say(2,'yes'))
assert(say(2,'present box') and say(2,'yes') and said[2]:find("don't have",1,true))
assert(b.helmets==0)
a.full=true
assert(say(1,'yes') and a.boxes==2 and a.helmets==0)
assert(said[1]:find('Make room',1,true))
a.full=false
assert(say(1,'yes') and a.boxes==1 and a.helmets==1)
assert(not say(1,'yes') and a.boxes==1 and a.helmets==1)
assert(say(1,'present box') and say(1,'no') and not say(1,'yes'))
assert(say(1,'present box') and callbacks[2](1) and not say(1,'yes'))
assert(say(1,'present box') and callbacks[1](1) and not say(1,'yes'))
assert(say(1,'present box'))
onCreatureDisappear({getId=function() return 1 end})
assert(not say(1,'yes'))
assert(say(1,'present box') and say(1,'yes') and a.boxes==0 and a.helmets==2)
print("PASS: exact inventory exchange, no box, full retry, no duplicate yes, and per-player dialogue cleanup")

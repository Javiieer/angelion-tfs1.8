local script = ...
local actors, focus, messages, yes, reset_count, keywords
Angelion18 = {
    environment = function() return setmetatable({}, {__index = _G}) end,
    client = function(id) return ({[2787]=3723, [2319]=3206})[id] end,
}
MESSAGE_GREET = 1
StdModule = {say = function() end}
NpcSystem = {parseParameters = function() end}
FocusModule = {new = function() return {} end}
KeywordHandler = {new = function()
    local h = {}
    function h:addKeyword(keys, cb, params)
        assert(#keys == 1)
        keywords[keys[1]] = params.text
        local node = {}
        function node:addChildKeyword(child, f, p)
            if child[1] == 'yes' then assert(p.reset and p.onlyFocus); yes = f
            else assert(child[1] == 'no' and p.text == 'Ok then.' and p.reset) end
        end
        return node
    end
    return h
end}
NpcHandler = {new = function()
    local h = {}
    function h:isFocused(id) return focus[id] end
    function h:setMessage(k, text) assert(k == MESSAGE_GREET and text:find('white mushroom',1,true)) end
    function h:say(text, id)
        -- The compatibility wrapper maps absent focus to a nonrecipient.
        if id and focus[id] then messages[id][#messages[id]+1] = text end
    end
    function h:resetNpc(id) assert(focus[id]); reset_count[id] = reset_count[id]+1 end
    function h:addModule() end
    function h:onCreatureAppear() end; function h:onCreatureDisappear() end
    function h:onCreatureSay() end; function h:onThink() end
    return h
end}
local proto = {}
function proto:isPlayer() return self.valid end
function proto:getItemCount(id) assert(id == 3723); return self.mushroom end
function proto:exchangeItemsExact(i,n,j,c)
    assert(i==3723 and n==1 and j==3206 and c==1 and self.mushroom>=1)
    self.calls = self.calls+1
    if self.cap<450 or self.refuse then return false end
    self.mushroom=self.mushroom-1; self.fetish=self.fetish+1; self.cap=self.cap-450
    return true
end
function Player(id) return actors[id] end
local function reload()
    actors,focus,messages,yes,reset_count,keywords={},{},{},nil,{},{}
    assert(load(script))()
    assert(yes and keywords.trade=='Do you want give me a White Mushroom for a Dragonfetish?')
    assert(keywords['white mushroom']:find('I need them to stay alive.',1,true))
end
local function fixture(id,m,f,cap)
    local p=setmetatable({mushroom=m,fetish=f,cap=cap,valid=true,calls=0},{__index=proto})
    actors[id]=p;focus[id]=true;messages[id]={};reset_count[id]=0
    return p
end
local function state(p,m,f,c) assert(p.mushroom==m and p.fetish==f and p.calls==c) end
local function answer(id,text) assert(messages[id][#messages[id]]==text) end
local cases=0
reload();local p=fixture(1,1,0,450);assert(yes(1));state(p,0,1,1);answer(1,'Here you go.');assert(reset_count[1]==1);cases=cases+1
reload();p=fixture(1,0,0,1000);assert(yes(1));state(p,0,0,0);answer(1,'You do not have the White Mushroom!');assert(reset_count[1]==1);cases=cases+1
reload();p=fixture(1,1,4,449);assert(yes(1));state(p,1,4,1);answer(1,'You do not have enough room or capacity.');assert(reset_count[1]==1);cases=cases+1
reload();p=fixture(1,2,0,900);assert(yes(1));assert(yes(1));state(p,0,2,2);assert(reset_count[1]==2);cases=cases+1
reload();p=fixture(1,1,0,1000);focus[1]=false;assert(yes(1)==false);state(p,1,0,0);assert(reset_count[1]==0 and #messages[1]==0);cases=cases+1
reload();p=fixture(1,1,0,1000);p.valid=false;assert(yes(1)==false);state(p,1,0,0);assert(reset_count[1]==0 and #messages[1]==0);cases=cases+1
reload();p=fixture(1,1,3,1000);p.refuse=true;assert(yes(1));state(p,1,3,1);p.refuse=false;assert(yes(1));state(p,0,4,2);assert(reset_count[1]==2);cases=cases+1
return cases

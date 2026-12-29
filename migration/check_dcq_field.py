"""Focused Dreamer element puzzle contracts on generated real callbacks.
Use alongside check_angelion.py; all fixtures here are in-memory Lua mocks.
"""
from pathlib import Path
import sys
from lupa.lua55 import LuaRuntime

def check(profile):
    profile=Path(profile)
    if (profile/'data').is_dir():profile=profile/'data'
    a=profile/'angelion'
    m=(a/'mechanisms.lua').read_text()
    assert 'number==51061 and n==2223 then parts=matchDreamerElements(spec[2])' in m
    assert 'p[1]==32884 and p[2]==32270 and p[3]==14 and p[4]==1492' in m
    assert 'tile:getItemById(21465) or tile:getItemById(2118)' in m
    lua=LuaRuntime()
    g=lua.globals()
    for name,path in {'items':'items.lua','mechanisms':'mechanisms.lua','binder':'bind.lua','puzzle':'Use/dcq/switch5.lua','cross':'StepIn/dcq/go2.lua'}.items():
        g[name+'_source']=(a/path).read_text()
    lua.execute(r'''
local legacy=assert(load(items_source))()
Angelion18={client=function(sid)return assert(legacy[sid],sid) end}
function Position(x,y,z)
    if type(x)=='table' then return {x=x.x or x[1],y=x.y or x[2],z=x.z or x[3]} end
    return {x=x,y=y,z=z}
end
local function key(p)return p.x..','..p.y..','..p.z end
local world,handlers={},{}
function Tile(p)return world[key(p)] end
local function make(id,tile,aid)
    local it={id=id,aid=aid or 0,uid=0,gone=false}
    function it:getId()return self.id end
    function it:getActionId()return self.aid end
    function it:getUniqueId()return self.uid end
    function it:setActionId(n)self.aid=n;return true end
    function it:remove()assert(not self.gone);self.gone=true;return true end
    function it:transform(n)self.id=n;return true end
    tile.items[#tile.items+1]=it
    return it
end
local function newtile(pos,ground)
    local t={items={},occupied=false}
    world[key(pos)]=t;make(ground,t)
    function t:getItemById(id)
        for _,v in ipairs(self.items)do if not v.gone and v.id==id then return v end end
    end
    function t:getCreatureCount()return self.occupied and 1 or 0 end
    return t
end
local fail_create=false
Game={createItem=function(id,count,pos)
    assert(count==1)
    if fail_create and id==1949 then return nil end
    local tile=Tile(pos);if tile then return make(id,tile) end
end}
-- Only the movement mock has a position carrying the actual effect method.
local makepos=Position
function Position(...)local p=makepos(...);p.sendMagicEffect=function()end;return p end
local player={pos=nil,ntele=0}
function player:isPlayer()return true end
function player:teleportTo(pos)self.pos=pos;self.ntele=self.ntele+1;return true end
local function event()
    local e={}
    function e:aid(n)self.n=n end
    function e:type(k)self.kind=k end
    function e:register()handlers[self.n]=assert(self.onUse or self.onStepIn);return true end
    return e
end
Action=event;MoveEvent=event
Angelion18.mech=assert(load(mechanisms_source))()
local bind=assert(load(binder_source))()
local P=Position(32873,32263,14)
local Q=Position(32881,32270,14)
local D=Position(32920,32296,13)
bind('Use','aid',51061,{{{32873,32263,14},2772}},assert(load(puzzle_source))())
bind('StepIn','aid',2223,{{{32881,32270,14},1949}},assert(load(cross_source))())
local W=Position(32878,32270,14)
local R=Position(32881,32273,14)
local F=Position(32884,32270,14)
local L=Position(32881,32267,14)
local WRONG=Position(32884,32269,14)
local MOS={Position(32874,32263,14),Position(32875,32263,14),Position(32874,32264,14),Position(32875,32264,14)}
local lever,stone,tiles,offer
local function setup(field,ring,missing)
    world={};fail_create=false;player.pos=nil;player.ntele=0
    lever=make(2772,newtile(P,499),51061)
    stone=make(1842,newtile(Q,431))
    newtile(D,470);newtile(WRONG,422)
    offer={}
    local specs={{W,2886},{R,ring},{F,field},{L,3052}}
    for i,pair in ipairs(specs)do
        local t=newtile(pair[1],431)
        if i~=missing and pair[2] then offer[i]=make(pair[2],t) end
    end
    tiles={}
    for i,p in ipairs(MOS)do tiles[i]=make(2093+i,newtile(p,429)) end
end
local function alive_signature()
    local all={}
    for k,t in pairs(world)do
        local items={}
        for _,v in ipairs(t.items)do if not v.gone then items[#items+1]=v.id..':'..v.aid..':'..v.uid end end
        all[#all+1]=k..'='..table.concat(items,';')
    end
    table.sort(all);return table.concat(all,'|')
end
local function native_use(p)return handlers[51061](player,lever,p or P) end
local function no_partial(label,expect_wrong_position)
    local before=alive_signature()
    local result=native_use(expect_wrong_position and WRONG or nil)
    if expect_wrong_position then assert(result==false,label) else assert(result==true,label) end
    assert(alive_signature()==before,label..' mutated an offering/portal/stone/mosaic')
    assert(lever.id==2772 and not Tile(Q):getItemById(1949),label)
end
local function test_success(field,ring,label)
    setup(field,ring)
    local items={table.unpack(offer)}
    assert(native_use()==true,label)
    local portal=assert(Tile(Q):getItemById(1949),label)
    assert(portal.aid==2223 and lever.id==2773 and stone.gone,label)
    for i=1,4 do assert(items[i].gone,label..' offering '..i..' not consumed') end
    for i=1,4 do assert(tiles[i].id==2097+i,label..' mosaic') end
    assert(handlers[2223](player,portal,Q)==true,label)
    assert(player.ntele==1 and key(player.pos)==key(D) and portal.gone,label)
    assert(Tile(Q):getItemById(1842) and not Tile(Q):getItemById(1949),label)
    for i=1,4 do assert(tiles[i].id==2093+i,label..' restored mosaic') end
end
-- Actual native 21465; native PvP equivalent 2118 is source-derived, not a
-- live PvP test. Original mapped donor 2123 remains accepted.
test_success(21465,6300,'native no-PvP');
test_success(2118,6299,'native PvP source-equivalent');
test_success(2123,6299,'original donor persistent');
-- Missing/wrong/decayed fields and wrong ring must not consume any of the
-- other offerings or transform stone, mosaic, lever or portal.
setup(nil,6300);no_partial('missing field')
setup(2119,6300);no_partial('decayed field')
setup(2122,6300);no_partial('wrong elemental field')
setup(21465,3052);no_partial('wrong death ring')
for i=1,4 do setup(21465,6300,i);no_partial('missing offering '..i) end
setup(nil,6300);make(21465,Tile(WRONG));no_partial('valid field on wrong plate')
setup(21465,6300);no_partial('wrong lever coordinate',true)
setup(21465,6300);Tile(Q).occupied=true;no_partial('occupied portal')
setup(21465,6300);stone:remove();no_partial('missing stone')
setup(21465,6300);tiles[2]:remove();no_partial('missing mosaic')
setup(21465,6300);fail_create=true;no_partial('portal creation failure')
setup(21465,6300);assert(native_use());local existing=assert(Tile(Q):getItemById(1949))
assert(native_use());assert(lever.id==2772) -- reset
local second={make(2886,Tile(W)),make(6300,Tile(R)),make(21465,Tile(F)),make(3052,Tile(L))}
local before=alive_signature();assert(native_use());assert(alive_signature()==before and Tile(Q):getItemById(1949)==existing)
for _,v in ipairs(second)do assert(not v.gone)end
print('DCQ field 3 variants + 13 strict negative/missing/occupied/creation guards + unique portal PASS (mock only)')
''')
if __name__=='__main__':check(sys.argv[1])

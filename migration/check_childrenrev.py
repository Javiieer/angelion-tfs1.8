from pathlib import Path
import sys
from lupa.lua55 import LuaRuntime

data = Path(sys.argv[1]) / 'data'
lines = (data / 'scripts/angelion/events.lua').read_text('utf8').splitlines()
handlers = [s for s in lines if 'dofile("data/angelion/StepIn/childrenrev.lua")' in s]
bindings = [s for s in lines if s.startswith('bind("StepIn", "aid", 3932,')]
assert len(handlers) == len(bindings) == 1
lua = LuaRuntime()
lua.globals().source = lambda name: (data.parent / name).read_text('utf8')
lua.execute("""
local event, storage, result, effect
function dofile(name) return assert(load(source(name)))() end
function MoveEvent()
    event = {type=function(_, k) assert(k == 'stepin') end,
             aid=function(_, id) assert(id == 3932) end, register=function() return true end}
    return event
end
Angelion18 = {thing=function(i) return {actionid=i:getActionId()} end,
              environment=function() return _G end}
function getPlayerStorageValue(cid,k) assert(cid==7 and k==39721) return storage end
function doTeleportThing(cid,p,push)
    assert(cid==7 and not result)
    result = table.concat({p.x,p.y,p.z,push and 1 or 0},',')
end
function getCreaturePosition(cid) assert(cid==7) return result end
function doSendMagicEffect(pos,n) assert(pos==result and n==47) effect=effect+1 end
TRUE=true
local bind=dofile('data/angelion/bind.lua')
local callbacks={}
""" + handlers[0] + '\n' + bindings[0] + """
local function check(x,y,z,value,expected,aid,monster)
    storage,result,effect=value,nil,0
    local actor={isPlayer=function() return not monster end,getId=function() return 7 end}
    local item={getId=function() return 1959 end,getActionId=function() return aid or 3932 end}
    assert(event.onStepIn(actor,item,{x=x,y=y,z=z}))
    assert(result==expected and effect==(expected and 1 or 0),tostring(result)..' vs '..tostring(expected))
end
check(33356,31124,7,1,'33261,31078,8,0')
check(33356,31124,7,-1,'33356,31126,7,1')
check(33356,31124,7,2,'33356,31126,7,1')
check(33261,31077,8,1,'33356,31125,7,0')
check(33261,31077,8,-1,'33356,31125,7,0')
check(33261,31077,7,1,nil)
check(33261,31077,8,1,nil,3931)
check(33261,31077,8,1,nil,3932,true)
""")
print('OK Children of the Revolution, 8 registered callback checks')

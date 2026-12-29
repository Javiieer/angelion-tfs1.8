"""Check donor sealed-door body and plain-USE target adapter against native compat."""
import argparse
import hashlib
import json
import re
from pathlib import Path
from zipfile import ZipFile
from lupa import LuaRuntime

def test(root, generated):
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
        donor = z.read('data/actions/scripts/door.lua').decode('utf8')
    assert hashlib.sha256(donor.encode()).hexdigest() == 'df4b0c5cf3af38440777a66a55a8c2fe438361bdc3fe66410a7c0c62ff570974'
    code = (generated/'data/angelion/Use/door.lua').read_text()
    body = code.split('local _ENV = Angelion18.environment()\n', 1)[1].rsplit('\nreturn function(player, item, pos, target, dest)', 1)[0]
    assert body.strip() == donor.strip(), 'Donor body changed'
    assert code.count('Angelion18.thing(item), pos, nil, dest') == 1
    assert 'Angelion18.thing(target)' not in code
    assert donor.count('itemEx') == 1, 'donor started using the target'
    anchors = [r for r in json.loads((generated/'report.json').read_text())['events']
               if r['file'] == 'data/actions/scripts/door.lua']
    assert len(anchors) == 1 and anchors[0]['kind']=='Use' and anchors[0]['selector']=='aid' and anchors[0]['number']==45535 and anchors[0]['anchors']==[[[32786,32328,6],1642]], anchors
    ids = {int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(generated/'data/angelion/items.lua').read_text())}
    assert ids[1223]==1642 and ids[1224]==1643
    compat = (root/'data/lib/compat/compat.lua').read_text()
    push_thing = re.search(r'(?ms)^function pushThing\(thing\).*?^end$',compat)[0]
    lua = LuaRuntime()
    lua.execute(push_thing)
    lua.execute(r'''
local env=setmetatable({}, {__index=_G})
local function key(p)return p.x..':'..p.y..':'..p.z end
ItemType=function()return {hasSubType=function()return false end}end
MESSAGE_INFO_DESCR=22
Angelion18={environment=function()return env end,thing=function(obj)
    local t=pushThing(obj)
    if t.itemid>1 then assert(t.itemid==1642);t.itemid=1223 end
    return t
end}
function setup(flags,transform,movement)
    F=flags;TF=transform;MF=movement;Q={};T={};M={};N={}
end
env.getPlayerStorageValue=function(cid,k)assert(cid==17);Q[#Q+1]=k;return F[k] or -1 end
env.doTransformItem=function(uid,sid)assert(uid==701 and sid==1224);T[#T+1]=sid;return TF end
env.doTeleportThing=function(cid,p,push)assert(cid==17 and push==true);M[#M+1]=key(p);return MF end
env.doPlayerSendTextMessage=function(cid,msg,text)
    assert(cid==17 and msg==22 and text=="It seems this door is sealed against unwanted intruders.")
    N[#N+1]=text;return true
end
local player={getId=function()return 17 end}
function invoke(action)
    local item={isItem=function()return true end,getUniqueId=function()return 701 end,
        getId=function()return 1642 end,getActionId=function()return 45535 end}
    return action(player,item,{x=32786,y=32328,z=6},{uid=0,itemid=0,actionid=0,type=0},{x=32786,y=32328,z=6})
end
''')
    bad=code.replace('Angelion18.thing(item), pos, nil, dest','Angelion18.thing(item), pos, Angelion18.thing(target), dest')
    lua.globals().action=lua.execute(bad)
    for flags in ({},{10000:1,10001:0,10009:1},{10008:1}):
        lua.globals().setup(lua.table_from(flags),True,True)
        try:
            lua.globals().invoke(lua.globals().action)
        except Exception as exc:
            assert 'isItem' in str(exc),exc
        else:
            raise AssertionError('baseline zero-Thing target error was not reproduced')
        lua.execute('assert(#Q==0 and #T==0 and #M==0 and #N==0)')
    lua.globals().action=lua.execute(code)
    for flags in ({},{10000:1,10001:0,10009:1},{10001:-2,10008:0}):
        lua.globals().setup(lua.table_from(flags),True,True)
        assert lua.globals().invoke(lua.globals().action) is True
        lua.execute('assert(#Q==8 and Q[1]==10001 and Q[8]==10008 and #T==0 and #M==0 and #N==1)')
    for flag in range(10001,10009):
        lua.globals().setup(lua.table_from({flag:1}),True,True)
        assert lua.globals().invoke(lua.globals().action) is True
        lua.execute(f'''assert(#Q=={flag-10000} and Q[#Q]=={flag} and #T==1 and T[1]==1224
            and #M==1 and M[1]=='32786:32328:6' and #N==0)''')
    # Short-circuit first valid flag and no false success when transform or teleport fails.
    for transform,movement,count in ((False,True,0),(True,False,1)):
        lua.globals().setup(lua.table_from({10001:1,10008:4}),transform,movement)
        assert lua.globals().invoke(lua.globals().action) is False
        lua.execute(f'assert(#Q==1 and Q[1]==10001 and #T==1 and #M=={count} and #N==0)')
    print('Sealed door: exact donor body, 3 targetless baseline errors, 3 denies, 8 independent positive flags, first-match short circuit, original mapped door+position, transform/teleport failure PASS')

def test_step(root, generated):
    # Independently reconstruct donor dispatch and native-ID mapping, then
    # exercise the real generated migration step hook with inert objects.
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
        walkback=z.read('data/movements/scripts/walkback.lua').decode()
        movements=z.read('data/movements/movements.xml').decode()
        actions=z.read('data/actions/actions.xml').decode()
    assert re.search(r'<action actionid="45535" event="script" value="door.lua"\s*/>',actions)
    assert re.search(r'<movevent type="StepIn" itemid="1224" event="script" value="walkback.lua"\s*/>',movements)
    assert re.search(r'<movevent type="StepOut" itemid="1224" event="script" value="closingdoor.lua"\s*/>',movements)
    assert 'getTileInfo(position).creatures <= 1' in walkback
    hook=(generated/'data/scripts/movements/others/closing_door.lua').read_text()
    assert hook.count('angelionDoors.step(creature,item,position,fromPosition)')==1
    assert 'player:getStorageValue(item.actionid) ~= -1' in hook
    step_code=(generated/'data/angelion/quest_doors.lua').read_text()
    assert step_code.count('local sealed=stepSealedDoor(creature,item,p,from)')==1
    lua=LuaRuntime()
    lua.execute(r"""
    MESSAGE_EVENT_ADVANCE=19;CONST_ME_NONE=0;CONTAINER_POSITION=65535;TILESTATE_PROTECTIONZONE=1
    dofile=function(path) assert(path=="data/angelion/orders.lua");return {authorized=function()error("unrelated order gate")end} end
    local function key(p) return p.x..","..p.y..","..p.z end
    local P={x=32786,y=32328,z=6};local F={x=32785,y=32328,z=6}
    function defaults(flags)
        S={flags=flags, id=1643,aid=45535,uid=70000, x=32786,y=32328,z=6, actual=P,
           house=false,pz=false,locked=false,count=1,exists=true,fromExists=true,isPlayer=true}
        Q={};T={};N={}
    end
    local player={
        getStorageValue=function(_,k)Q[#Q+1]=k;return S.flags[k] or -1 end,
        isPzLocked=function()return S.locked end,
        sendTextMessage=function(_,kind,msg)assert(kind==MESSAGE_EVENT_ADVANCE and msg=="The door seems to be sealed against unwanted intruders.");N[#N+1]=msg end,
        teleportTo=function(_,p,push,fx)assert(key(p)==key(F) and push and fx==CONST_ME_NONE);T[#T+1]=key(p);return true end
    }
    local creature={getPlayer=function()if S.isPlayer then return player end end}
    local item={
        getId=function()return S.id end,getActionId=function()return S.aid end,getUniqueId=function()return S.uid end,
        getPosition=function()return S.actual end
    }
    Tile=function(p)
        if key(p)==key(F) then if not S.fromExists then return nil end;return {} end
        if not S.exists then return nil end
        return {getHouse=function()return S.house end,hasFlag=function(_,flag)assert(flag==TILESTATE_PROTECTIONZONE);return S.pz end,
            getCreatureCount=function()return S.count end}
    end
    function invoke(module,kind)
        local p={x=S.x,y=S.y,z=S.z}
        if kind=="use" then return module.use(player,item,p) end
        return module.step(creature,item,p,F)
    end
    """)
    lua.globals().module=lua.execute(step_code)
    def setup(flags,**changes):
        lua.globals().defaults(lua.table_from(flags))
        for k,v in changes.items():lua.globals().S[k]=v
    def call(kind='step'):
        return lua.globals().invoke(lua.globals().module,kind)
    for flag in range(10001,10009):
        setup({flag:1})
        assert call() is True
        lua.execute(f'assert(#Q=={flag-10000} and Q[#Q]=={flag} and #T==0 and #N==0)')
    for flags in ({},{10000:2,10001:0,10009:1},{45535:1},{10008:-1}):
        setup(flags);assert call() is False
        lua.execute('assert(#Q==8 and Q[1]==10001 and Q[8]==10008 and #T==1 and #N==1)')
    for changes in ({'uid':65535},{'uid':1},{'house':True},{'pz':True,'locked':True},
                    {'count':0},{'count':2},{'exists':False},
                    {'actual':lua.table_from({'x':32785,'y':32328,'z':6})}):
        setup({10008:1},**changes);assert call() is False
        lua.execute('assert(#Q==0 and #T==1 and #N==1)')
    setup({10008:1},pz=True,locked=False);assert call() is True
    setup({},fromExists=False);assert call() is False
    lua.execute('assert(#N==1 and #T==0)')
    for changes in ({'aid':45534},{'id':1642},{'x':32787},{'isPlayer':False}):
        setup({10008:1},**changes);assert call() is None
        lua.execute('assert(#Q==0 and #T==0 and #N==0)')
    # The existing native item Use hook does not handle this XML-owned action;
    # neither does the source-specific StepIn hook affect other anchors.
    setup({10008:1},id=1642);assert call('use') is None
    setup({10008:1},aid=100,id=7041,x=32134,y=31095,z=6,count=2)
    assert call() is True
    lua.execute('assert(#Q==0 and #T==0 and #N==0)')
    print('Sealed door StepIn: donor XML/walkback, 8 independent grants, 4 storage denials including bogus AID storage, 8 identity/house/PZ/occupancy guards, unlocked PZ, missing from, exact scope and generic fallback PASS')

if __name__ == '__main__':
    p=argparse.ArgumentParser();p.add_argument('generated',type=Path)
    root=Path(__file__).resolve().parent.parent;generated=p.parse_args().generated
    test(root,generated)
    test_step(root,generated)

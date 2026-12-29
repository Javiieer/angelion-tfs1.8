"""Verify exact donor Zao elevator routes and safe plain USE target handling."""
import argparse
import re
from pathlib import Path
from zipfile import ZipFile
from lupa import LuaRuntime

def test(root, generated):
    rel='zaoquest.lua'
    with ZipFile(root/'artifacts/datapack-original.zip') as donor:
        original=donor.read('data/actions/scripts/'+rel).decode('utf8')
    code=(generated/'data/angelion/Use'/rel).read_text()
    body=code.split('local _ENV = Angelion18.environment()\n',1)[1].rsplit('\nreturn function(player, item, pos, target, dest)',1)[0]
    assert body.strip()==original.strip(), 'donor body changed'
    assert code.count('Angelion18.thing(item), pos, nil, dest')==1
    assert 'Angelion18.thing(target)' not in code
    compat=(root/'data/lib/compat/compat.lua').read_text()
    push_thing=re.search(r'(?ms)^function pushThing\(thing\).*?^end$',compat)[0]
    lua=LuaRuntime()
    lua.execute(push_thing)
    lua.execute(r'''
    local env=setmetatable({}, {__index=_G})
    Angelion18={environment=function()return env end,thing=pushThing}
    ItemType=function()return {hasSubType=function()return false end}end
    CONST_ME_POFF=3
    local function key(p)return p.x..':'..p.y..':'..p.z end
    function setup(source, uid)
        S=source; U=uid; Q={}; T={}; F={}; P={}
    end
    env.getTopCreature=function(pos) Q[#Q+1]=key(pos); return {uid=(key(pos)==S and U or 0)} end
    env.doTeleportThing=function(uid,dest)
        T[#T+1]={uid=uid,dest=key(dest)}
        if uid~=0 then P[uid]=key(dest);return true end
        return false
    end
    env.getCreaturePosition=function(cid) assert(cid==17);return {x=7,y=8,z=9}end
    env.doSendMagicEffect=function(pos,fx)assert(key(pos)=='7:8:9' and fx==3);F[#F+1]=key(pos)end
    local player={getId=function()return 17 end}
    function invoke(action,aid,id,x,y,z)
        local item={isItem=function()return true end,getUniqueId=function()return 1 end,
            getId=function()return id end,getActionId=function()return aid end}
        return action(player,item,{x=x,y=y,z=z},{uid=0,itemid=0,actionid=0,type=0},{})
    end
    ''')
    bad=code.replace('Angelion18.thing(item), pos, nil, dest','Angelion18.thing(item), pos, Angelion18.thing(target), dest')
    for aid,cid,z,src,dst in (
        (4330,9844,6,'33019:31533:6','33018:31533:4'),
        (4331,9845,4,'33018:31533:4','33019:31533:6')):
        lua.globals().setup(src,42)
        lua.globals().action=lua.execute(bad)
        try:
            lua.globals().invoke(lua.globals().action,aid,cid,33018,31533,z)
        except Exception as exc:
            assert 'isItem' in str(exc),exc
        else:
            raise AssertionError('legacy targetless failure not reproduced')
        # Donor uses top creature, not necessarily the operator. Empty tile retains
        # the existing uid0 no-op attempt; the engine is responsible for movement.
        lua.globals().action=lua.execute(code)
        for uid in (17,42,0):
            lua.globals().setup(src,uid)
            assert lua.globals().invoke(lua.globals().action,aid,cid,33018,31533,z) is True
            lua.execute(f"""assert(#Q==1 and Q[1]=='{src}' and #T==1 and T[1].uid=={uid}
              and T[1].dest=='{dst}' and #F==1 and P[0]==nil)""")
            if uid:
                lua.execute(f"assert(P[{uid}]=='{dst}')")
            else:
                lua.execute('assert(next(P)==nil)')
    lua.globals().setup('33019:31533:6',17)
    assert lua.globals().invoke(lua.globals().action,4332,9844,33018,31533,6) is True
    lua.execute('assert(#Q==0 and #T==0 and #F==0 and next(P)==nil)')
    print('Zao quest: source-body identity, both zero-Thing legacy failures, exact bidirectional donor top-creature routes, distinct operator, empty source and unrelated AID PASS')

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('generated',type=Path)
    a=p.parse_args()
    test(Path(__file__).resolve().parent.parent,a.generated)

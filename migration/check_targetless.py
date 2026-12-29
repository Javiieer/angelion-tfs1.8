"""Check targetless physical USE adapters against the generated migration profile."""
import argparse
import re
from pathlib import Path
from zipfile import ZipFile

from lupa import LuaRuntime


def test(root, generated):
    # Extract the actual compatibility conversion; don't mock away the failure.
    compat = (root / 'data/lib/compat/compat.lua').read_text()
    push_thing = re.search(r'(?ms)^function pushThing\(thing\).*?^end$', compat)[0]
    lua = LuaRuntime()
    lua.execute(push_thing)
    lua.execute(r'''
    local env=setmetatable({}, {__index=_G})
    Angelion18={environment=function() return env end, thing=pushThing}
    function setup()
        S={}; say=0; msg=0; fx=0
    end
    env.getPlayerStorageValue=function(cid,k) assert(cid==17);return S[k] or -1 end
    env.setPlayerStorageValue=function(cid,k,v) assert(cid==17);S[k]=v end
    env.doPlayerSetStorageValue=env.setPlayerStorageValue
    env.doCreatureSay=function(cid) assert(cid==17);say=say+1 end
    env.doPlayerSendTextMessage=function(cid) assert(cid==17);msg=msg+1 end
    env.doSendMagicEffect=function(pos) assert(pos.x==32982 and pos.y==31431 and pos.z==1);fx=fx+1 end
    ItemType=function()return {hasSubType=function()return false end}end
    local player={getId=function()return 17 end}
    function invoke(callback, uid, aid, id, x, y, z)
        local item={isItem=function()return true end,getUniqueId=function()return uid end,
            getId=function()return id end,getActionId=function()return aid end}
        return callback(player,item,{x=x,y=y,z=z},{uid=0,itemid=0,actionid=0,type=0},{})
    end
    ''')
    anchors = {
        'bookcase.lua': (1,39550,10194,33281,31219,7),
        'unna/cryst.lua': (24153,0,7807,32982,31431,1),
    }
    with ZipFile(root/'artifacts/datapack-original.zip') as donor:
        for rel, anchor in anchors.items():
            original = donor.read('data/actions/scripts/'+rel).decode('utf8')
            code = (generated/'data/angelion/Use'/rel).read_text()
            # No logic substitutions, other wrapper changes, or donor target usage.
            body = code.split('local _ENV = Angelion18.environment()\n',1)[1].rsplit('\nreturn function(player, item, pos, target, dest)',1)[0]
            original_body = original.replace('-- completed', '').strip()
            assert body.strip() == original_body, rel
            assert code.count('Angelion18.thing(item), pos, nil, dest') == 1, rel
            assert 'Angelion18.thing(target)' not in code, rel
            legacy = code.replace('Angelion18.thing(item), pos, nil, dest', 'Angelion18.thing(item), pos, Angelion18.thing(target), dest')
            lua.globals().action = lua.execute(legacy)
            lua.globals().setup()
            try:
                lua.globals().invoke(lua.globals().action,*anchor)
            except Exception as exc:
                assert 'isItem' in str(exc), (rel,exc)
            else:
                raise AssertionError('legacy null-Thing regression not reproduced: '+rel)
            lua.globals().action = lua.execute(code)
            lua.globals().setup()
            lua.globals().use = lambda: lua.globals().invoke(lua.globals().action,*anchor)
            if rel == 'bookcase.lua':
                lua.execute('''
                use(); assert(S[93802]==nil and msg==1 and say==0)
                S[93800]=1;use();assert(S[93802]==1 and say==1)
                use();assert(S[93802]==1 and say==1 and msg==2)
                S[93802]=5;use();assert(S[93802]==5 and say==1 and msg==3)
                ''')
            else:
                lua.execute('''
                for _,v in ipairs({-1,13}) do
                    S[17935]=v;assert(use()==true and S[17935]==v and fx==0)
                end
                S[17935]=14;assert(use()==true and S[17935]==15 and fx==1 and say==1)
                assert(use()==true and S[17935]==15 and fx==1 and say==1)
                S[17935]=17;assert(use()==true and S[17935]==17 and fx==1 and say==1)
                ''')
    print('Targetless USE: AID39550 and UID24153, legacy failure, precondition, exact transition, repeat, later-stage preservation PASS')


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('generated',type=Path)
    args=ap.parse_args()
    test(Path(__file__).resolve().parents[1], args.generated)

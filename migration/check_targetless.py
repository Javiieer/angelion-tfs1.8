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
    # The existing donor adaptation of isInRange is retained; only target conversion changes.
    path=generated/'data/angelion/Use/unna/skull.lua'
    code=path.read_text()
    assert code.count('Angelion18.thing(item), pos, nil, dest')==1
    assert 'Angelion18.thing(target)' not in code
    with ZipFile(root/'artifacts/datapack-original.zip') as donor:
        src=donor.read('data/actions/scripts/unna/skull.lua').decode()
    pat=r'pos\s*=\s*\{x\s*=\s*(\d+),\s*y\s*=\s*(\d+),\s*z\s*=\s*(\d+)\}'
    points=re.findall(pat,src)
    assert len(points)==11 and points==re.findall(pat,code)
    lua.execute(r"""
    local current
    function setpos(x,y,z)current={x=x,y=y,z=z}end
    getCreaturePosition=function(cid)assert(cid==17);return current end
    Position=function(p)
        return {isInRange=function(self,a,b)
            return a.x<=p.x and p.x<=b.x and a.y<=p.y and p.y<=b.y and a.z==p.z and p.z==b.z
        end}
    end
    """)
    lua.globals().setup()
    lua.globals().setpos(*map(int,points[0]))
    lua.globals().action=lua.execute(code.replace('Angelion18.thing(item), pos, nil, dest','Angelion18.thing(item), pos, Angelion18.thing(target), dest'))
    try:
        lua.globals().invoke(lua.globals().action,1,24151,10159,65535,64,0)
    except Exception as exc:
        assert 'isItem' in str(exc),exc
    else:
        raise AssertionError('skull legacy regression not reproduced')
    lua.globals().action=lua.execute(code)
    def use():
        assert lua.globals().invoke(lua.globals().action,1,24151,10159,65535,64,0)
    lua.execute('S[17935]=4');use();lua.execute('assert(S[18501]==nil and say==0)')
    lua.execute('S[17935]=5');lua.globals().setpos(1,1,7);use();lua.execute('assert(S[17935]==5 and say==0)')
    for k,(x,y,z) in enumerate(points,1):
        lua.globals().setpos(int(x)+5,int(y)-5,int(z));use()
        lua.execute(f'assert(S[{18500+k}]==1 and say=={k} and S[17935]=={6 if k==11 else 5})')
        use();lua.execute(f'assert(say=={k})')
    lua.execute('for k=18501,18511 do assert(S[k]==1) end')
    print('Unnatural skull: donor boxes, native null target regression, wrong stage/outside, 11 unique views, repeat and stage6 PASS')
    print('Targetless USE: AID39550 and UID24153, legacy failure, precondition, exact transition, repeat, later-stage preservation PASS')


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('generated',type=Path)
    args=ap.parse_args()
    test(Path(__file__).resolve().parents[1], args.generated)

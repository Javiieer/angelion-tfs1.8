"""Regression for the single targetless adapter of the 14 Yalahar district use gates."""
import argparse, hashlib, json, re
from pathlib import Path
from zipfile import ZipFile
from lupa import LuaRuntime

def test(root, generated):
    script = 'data/actions/scripts/other/yalahar_brama.lua'
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
        raw=z.read(script)
    assert hashlib.sha256(raw).hexdigest()=='230cc9dc7fbd65c339162312cc09f918509390cbed4cccaddb1a73a7c9b3c14a'
    donor=raw.decode('utf-8-sig')
    code=(generated/'data/angelion/Use/other/yalahar_brama.lua').read_text()
    assert donor.strip() in code and donor.count('itemEx')==1
    good='Angelion18.thing(item), pos, nil, dest'
    bad='Angelion18.thing(item), pos, Angelion18.thing(target), dest'
    assert code.count(good)==1 and bad not in code
    assert not any(k in donor for k in ('StorageValue','doRemoveItem','doCreateItem'))
    bindings=json.loads((generated/'report.json').read_text())['events']
    byaid={x['number']:x for x in bindings if x['file']==script and x['kind']=='Use' and x['selector']=='aid'}
    expected={
        51151:(9531,8615,(32734,31199,5),(32729,31201,5)),
        51152:(9531,8615,(32729,31199,5),(32734,31201,5)),
        51153:(9534,8618,(32743,31164,5),(32745,31161,5)),
        51154:(9534,8618,(32743,31161,5),(32745,31164,5)),
        51155:(9531,8615,(32775,31145,5),(32777,31141,5)),
        51156:(9531,8615,(32775,31141,5),(32777,31145,5)),
        51157:(9534,8618,(32775,31118,7),(32773,31116,7)),
        51158:(9534,8618,(32778,31118,7),(32780,31116,7)),
        51159:(9531,8615,(32869,31203,5),(32874,31201,5)),
        51160:(9531,8615,(32874,31203,5),(32869,31201,5)),
        51161:(9534,8618,(32857,31248,5),(32855,31251,5)),
        51162:(9534,8618,(32853,31251,5),(32855,31248,5)),
        51163:(9534,8618,(32832,31266,5),(32834,31269,5)),
        51164:(9534,8618,(32832,31269,5),(32834,31266,5))}
    assert set(byaid)==set(expected)
    mapping={int(a):int(b) for a,b in re.findall(r'\[(\d+)\] = (\d+)',(generated/'data/angelion/items.lua').read_text())}
    for aid,(sid,cid,anchor,dest) in expected.items():
        assert mapping[sid]==cid and byaid[aid]['anchors']==[[list(anchor),cid]]
    compat=(root/'data/lib/compat/compat.lua').read_text()
    push_thing=re.search(r'(?ms)^function pushThing\(thing\).*?^end$',compat)[0]
    lua=LuaRuntime();lua.execute(push_thing)
    lua.execute(r'''
local env=setmetatable({}, {__index=_G})
local function key(p)return p.x..':'..p.y..':'..p.z end
ItemType=function()return {hasSubType=function()return false end}end
TRUE=true;CONST_ME_TELEPORT=10;CONST_ME_POFF=3
Angelion18={environment=function()return env end,thing=function(obj)
    local t=pushThing(obj)
    local legacy={[8615]=9531,[8618]=9534}
    t.itemid=legacy[t.itemid] or t.itemid
    return t
end}
function setup()T={};FX={} end
env.doTeleportThing=function(cid,p,push)assert(cid==17 and push==true);T[#T+1]=key(p);return true end
env.doSendMagicEffect=function(p,typ)FX[#FX+1]={key(p),typ};return true end
local player={getId=function()return 17 end,isPlayer=function()return true end}
Action=function()
    ACTION={aid=function(self,num)self.tag=num end,register=function()return true end};return ACTION
end
function attach(bind,aid,cid,x,y,z,action)
    bind('Use','aid',aid,{{{x,y,z},cid}},action)
    assert(ACTION.tag==aid)
end
function invoke(aid,cid,x,y,z)
    local item={isItem=function()return true end,getUniqueId=function()return 701 end,
        getId=function()return cid end,getActionId=function()return aid end}
    local pos={x=x,y=y,z=z}
    return ACTION.onUse(player,item,pos,{uid=0,itemid=0,actionid=0,type=0},pos)
end
''')
    bind=lua.execute((generated/'data/angelion/bind.lua').read_text())
    baseline=lua.execute(code.replace(good,bad));candidate=lua.execute(code)
    for aid,(sid,cid,anchor,dest) in expected.items():
        lua.globals().setup();lua.globals().attach(bind,aid,cid,*anchor,baseline)
        try:lua.globals().invoke(aid,cid,*anchor)
        except Exception as e:assert 'isItem' in str(e),e
        else:raise AssertionError(f'{aid}: baseline does not reproduce targetless error')
        lua.execute('assert(#T==0 and #FX==0)')
        lua.globals().setup();lua.globals().attach(bind,aid,cid,*anchor,candidate)
        assert lua.globals().invoke(aid,cid,*anchor) is True
        observed=':'.join(map(str,dest));source=':'.join(map(str,anchor))
        # Preserve original donor effects, including the historical 51164 effect position.
        effect='32855:31248:5' if aid==51164 else observed
        lua.execute(f"assert(#T==1 and T[1]=='{observed}' and #FX==2 and FX[1][1]=='{effect}' and FX[1][2]==10 and FX[2][1]=='{source}' and FX[2][2]==3)")
        other=8618 if cid==8615 else 8615
        for wrong_aid,wrong_cid,wrong_pos in ((aid,other,anchor),(aid+100, cid,anchor),(aid,cid,(anchor[0]+1,*anchor[1:]))):
            lua.globals().setup()
            assert lua.globals().invoke(wrong_aid,wrong_cid,*wrong_pos) is False
            lua.execute('assert(#T==0 and #FX==0)')
    print('Brama: 14 targetless baseline errors, exact 14 donor destinations and effects, 42 unexpected CID/AID/position denials PASS')

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('generated',type=Path)
    test(Path(__file__).resolve().parent.parent,p.parse_args().generated)

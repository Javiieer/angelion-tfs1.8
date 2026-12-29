"""Verify all 48 donor altar branches and exact gating/route behavior."""
import argparse,json,hashlib,re
from pathlib import Path
from zipfile import ZipFile
from lupa import LuaRuntime
RELS=tuple(f'alters/alterstp{s}.lua' for s in ('ab','ankrahmun','carlin','darashia','edron','kazo','lb','ph','svar','thais','venore','yala'))
COND_TAIL=' and getPlayerLevel(cid) >= 30 and isPremium(cid) == TRUE'
REQUIREMENTS={2:(6,'Druids'),1:(5,'Sorcerers')}
MOCK=r'''
local env=setmetatable({}, {__index=_G})
TRUE=true; TALKTYPE_ORANGE_1=39
Angelion18={environment=function()return setmetatable({}, {__index=env}) end,thing=function(item)return item end}
local function key(p)return p.x..":"..p.y..":"..p.z end
local initial={x=32000,y=32000,z=7}
local p={getId=function()return 17 end}
function setup(v,l,premium,d)
    V=v; L=l; P=premium; D=d; CURRENT={x=initial.x,y=initial.y,z=initial.z}
    T={}; S={}; M={}; F={}; N={}
end
env.getPlayerVocation=function(cid)assert(cid==17);return V end
env.getPlayerLevel=function(cid)assert(cid==17);return L end
env.isPremium=function(cid)assert(cid==17);return P end
env.getPlayerLookDir=function(cid)assert(cid==17);return D end
env.getCreaturePosition=function(cid)assert(cid==17);return CURRENT end
env.doTeleportThing=function(cid,dest)
    assert(cid==17);T[#T+1]=key(dest);CURRENT={x=dest.x,y=dest.y,z=dest.z};return true
end
env.doSendMagicEffect=function(pos,effect)assert(effect==10);F[#F+1]=key(pos);return true end
env.setPlayerStorageValue=function(cid,k,value)assert(cid==17 and value==1);S[#S+1]={k,value};return true end
env.doCreatureSay=function(cid,msg,kind)assert(cid==17 and kind==TALKTYPE_ORANGE_1);N[#N+1]=msg;return true end
env.doMoveCreature=function(cid,d)
    assert(cid==17 and d>=0 and d<=3);M[#M+1]=d
    local delta=({[0]={0,-1},{1,0},{0,1},{-1,0}})[d]
    CURRENT={x=CURRENT.x+delta[1],y=CURRENT.y+delta[2],z=CURRENT.z};return true
end
function invoke(action,aid) return action(p,{actionid=aid},initial,nil) end
function assertAccepted(dest,k)
    assert(#T==1 and T[1]==dest and #S==1 and S[1][1]==k and S[1][2]==1)
    assert(#F==1 and F[1]==dest and #N==0 and #M==0)
    assert(key(CURRENT)==dest)
end
function assertDenied(msg,d)
    local rev=(d+2)%4
    local delta=({[0]={0,-1},{1,0},{0,1},{-1,0}})[rev]
    local final=key({x=initial.x+2*delta[1],y=initial.y+2*delta[2],z=initial.z})
    assert(#T==0 and #S==0 and #N==1 and N[1]==msg and #M==2 and M[1]==rev and M[2]==rev)
    assert(#F==1 and F[1]==final and key(CURRENT)==final)
end
function assertNoAction()
    assert(#T==0 and #S==0 and #N==0 and #M==0 and #F==0)
end
'''
def test(root,generated):
    report=json.load((generated/'report.json').open())
    active=[r for r in report['events'] if r['kind']=='StepIn' and r['selector']=='aid' and r['status']=='RevScript' and r['file'].startswith('data/movements/scripts/alters/alterstp')]
    assert len(active)==48 and {r['number'] for r in active}==set(range(7801,7849))
    lua=LuaRuntime();lua.execute(MOCK)
    checked=baseline=foreign=0
    marked=[]
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
        for rel in RELS:
            path='data/movements/scripts/'+rel
            donor=z.read(path).decode()
            p=generated/'data/angelion/StepIn'/rel;code=p.read_text()
            body=code.split('local _ENV = Angelion18.environment()\n',1)[1].rsplit('\nreturn function(player, item, pos, target, dest)',1)[0]
            expected=donor
            for base,(promoted,label) in REQUIREMENTS.items():
                old=f'getPlayerVocation(cid) == {base} or getPlayerVocation(cid) == {promoted}'
                assert donor.count(old+COND_TAIL)==2 and donor.count(f'Only Premium {label} of level 30 or higher are able to enter this portal')==2,rel
                expected=expected.replace(old+COND_TAIL,'('+old+')'+COND_TAIL)
            # The generator already strips comments for the compatibility adapter.
            expected=re.sub(r'--[^\n]*','',expected)
            assert body.strip()==expected.strip(),(rel,'change outside exact vocation grouping')
            locations={name:':'.join((x,y,z)) for name,x,y,z in re.findall(r'local\s+(ice|earth|fire|energy)\s*=\s*\{x=(\d+),\s*y=(\d+),\s*z=(\d+)\}',donor)}
            assert locations=={'ice':'32193:31419:2','earth':'32974:32224:7','fire':'32909:32338:15','energy':'33060:32711:5'},rel
            # Split original donor into independent AID blocks, read the
            # destinations, storage and exact denial messages from donor.
            blocks=re.split(r'(?:if|elseif)\s+item\.actionid\s*==\s*(\d+)\s*then',donor)
            assert len(blocks)==9,rel
            source_rows=[r for r in active if r['file']==path]
            assert len(source_rows)==4 and {r['number'] for r in source_rows}=={int(x) for x in blocks[1::2]}
            candidate=lua.execute(code)
            # Reconstruct historical body independently; every function
            # wrapper after the donor is unchanged by this migration.
            old_code='local _ENV = Angelion18.environment()\n'+donor+'\nreturn function(player,item,pos,target,dest) return onStepIn(player:getId(), Angelion18.thing(item), pos, target) end'
            old_action=lua.execute(old_code)
            for aid_s,block in zip(blocks[1::2],blocks[2::2]):
                aid=int(aid_s);match=re.search(r'getPlayerVocation\(cid\) == (\d+) or getPlayerVocation\(cid\) == (\d+) and getPlayerLevel\(cid\) >= 30 and isPremium\(cid\) == TRUE',block)
                base,promoted=map(int,match.groups());assert REQUIREMENTS[base][0]==promoted
                dst=re.search(r'doTeleportThing\(cid,\s*(ice|earth|fire|energy)\)',block)[1];dest=locations[dst]
                storage=int(re.search(r'setPlayerStorageValue\(cid,\s*(\d+),\s*1\)',block)[1]);marked.append((aid,storage,dest))
                msg=re.search(r'doCreatureSay\(cid,\s*"([^"]+)"',block)[1]
                assert msg==f'Only Premium {REQUIREMENTS[base][1]} of level 30 or higher are able to enter this portal'
                # Both donor bugs must reproduce for each AID before the fix.
                for level,premium in ((29,True),(30,False),(29,False)):
                    lua.globals().setup(base,level,premium,0);lua.globals().invoke(old_action,aid)
                    lua.globals().assertAccepted(dest,storage);baseline+=1
                # Every base/promoted/unrelated/no-vocation, premium state,
                # boundary level and facing direction is independently tested.
                for vocation in range(9):
                    for level in (29,30,31):
                        for premium in (False,True):
                            for direction in range(4):
                                lua.globals().setup(vocation,level,premium,direction)
                                lua.globals().invoke(candidate,aid)
                                try:
                                    if vocation in (base,promoted) and level>=30 and premium:
                                        lua.globals().assertAccepted(dest,storage)
                                    else:
                                        lua.globals().assertDenied(msg,direction)
                                except Exception as exc:
                                    g=lua.globals()
                                    raise AssertionError((rel,aid,vocation,level,premium,direction,dict(g.T),dict(g.S),dict(g.M),dict(g.F),dict(g.N))) from exc
                                checked+=1
            # A foreign AID cannot be routed or rewarded by this source.
            for foreign_aid in (0,7799,7849):
                lua.globals().setup(2,30,True,0);lua.globals().invoke(candidate,foreign_aid);lua.globals().assertNoAction();foreign+=1
    assert len(marked)==48 and len({a for a,_,_ in marked})==48 and {s for _,s,_ in marked}==set(range(15111,15159))
    assert baseline==144 and checked==10368 and foreign==36
    print(f'Altar gates: {len(marked)} exact donor AID destinations/storages, {baseline} ungrouped baseline bypasses, {checked} corrected vocation/level/premium/direction cases, {foreign} unrelated AIDs PASS')
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('generated',type=Path)
    test(Path(__file__).resolve().parent.parent,p.parse_args().generated)

"""Translate only routes supported by Giorox Lua, XML and physical map anchors."""
import re
import xml.etree.ElementTree as ET

from angelion import HEADER, INDEX, LUA, lua_table
from mechanisms import coordinates

POI='pitsofinferno/'
FILES={'inq.lua', POI+'teleports.lua', POI+'magicwallentrance.lua', POI+'magicwallexit.lua',
       'paradox_movements/paradox_exit.lua', *(POI+f'tpmiddle{i}.lua' for i in range(1,4))}


def install(port):
    def source(rel):
        return port.source('data/movements/scripts/'+rel)

    bosses=port.source('data/creaturescripts/scripts/Inquisition.lua')
    events=ET.fromstring(port.source('data/creaturescripts/creaturescripts.xml'))
    assert any(e.get('type')=='kill' and e.get('script')=='Inquisition.lua' for e in events)
    assert 'timeToRemove = 120' in bosses and 'teleportId = 9773' in bosses
    assert port.ids[9773]==8859 and port.ids[1387]==1949 and port.ids[1970]==2836
    donor=port.source('data/items/items.xml')
    assert '<item id="9773" article="a" name="magic forcefield">' in donor
    assert 'item.uid == 10560' not in port.source('data/actions/scripts/quests/poirewards.lua')
    assert '10560' not in INDEX['uid']
    assert [[31950,31045,7],5736] in INDEX['aid']['1001']
    assert INDEX['uid']['6076']==[[[33104,31724,11],2772]]
    assert INDEX['aid']['6079']==[[[32320,32258,9],5104]]
    portals={}
    for name,pos,aid in re.findall(r'\["(\w+)"\]\s*=\s*\{\s*pos=(\{[^}]+\}),\s*aid=(\d+)',bosses):
        point,=coordinates(pos)
        assert portals.setdefault(int(aid),point)==point
    assert set(portals)==set(range(1001,1007))
    routes={}

    def add(n,dest,**opts):
        assert n not in routes
        routes[n]=dict(dest=dest,**opts)

    code=source('inq.lua')
    assert 'storage=56123' in code
    for n,pos,level,text in re.findall(
            r'\[(\d+)\]\s*=\s*\{pos=(\{[^}]+\}), (?:value=(\d+), )?text="([^"]+)"',code):
        n=int(n)
        point,=coordinates(pos)
        spec=dict(text=text,effect=10)
        if level:
            spec['minimum' if 2001<=n<=2005 else 'grant']=int(level)
        add(n,point,**spec)
    assert set(routes)==set(portals)|set(range(2001,2006))|set(range(3000,3011))
    code=source(POI+'teleports.lua')
    poles={var:coordinates(pos)[0] for var,pos in re.findall(r'local (pole\d+) = (\{[^}]+\})',code)}
    links=re.findall(r'item.actionid == (\d+) then\s+doTeleportThing\(cid,(pole\d+)\)',code)
    assert len(links)==17
    missing=[]
    for value,name in links:
        if value not in INDEX['aid']:
            missing.append(int(value))
            continue
        add(int(value),poles[name])
    assert missing==[28821,28822,28826]
    for i in range(1,4):
        code=source(POI+f'tpmiddle{i}.lua')
        point,=coordinates(code)
        assert f'item.uid == {10250+i}' in code and 'doSendMagicEffect(playerpos,4)' in code
        add(10250+i,point,originEffect=4)
    for n,rel in [(10201,'magicwallentrance'),(10202,'magicwallexit')]:
        code=source(POI+rel+'.lua')
        point,=coordinates(code)
        assert 'doTeleportThing(cid, pos, TRUE)' in code
        if n==10201:
            assert 'local tibleId = 1970' in code and 'getPlayerItemCount(cid, tibleId) >= 1' in code
        add(n,point,effect=10,push=True,**({'book':port.ids[1970]} if n==10201 else {}))
    point,=coordinates(source('paradox_movements/paradox_exit.lua'))
    add(13004,point)
    for n,spec in routes.items():
        group='uid' if 10251<=n<=10253 else 'aid'
        spec['selector']=group
        if n in portals:
            spec.update(temporary=True,cid=port.ids[9773])
        else:
            types={cid for _,cid in INDEX[group][str(n)]}
            spec['cid'],=types
    assert len(routes)==42
    port.output('angelion/quest_routes.lua',HEADER+'local routes='+lua_table(routes)+'\n'+
                (LUA/'quest_routes.lua').read_text('utf8'))
    return routes,portals


def check_map_routes(buf,report):
    """Inspect the relevant tile areas in the already decompressed 8.60 map."""
    import struct
    from collections import defaultdict
    from convert_otbm_clientid import TOKEN, unesc, esc, read16, tileslots
    from angelion import ROOT
    import json

    routes={int(k):v for k,v in report['quest_routes'].items()}
    points={tuple(v['dest']) for v in routes.values()}
    expected={}
    for n,spec in routes.items():
        row,=[e for e in report['events'] if e['number']==n and e['kind']=='StepIn'
              and e['selector']==spec['selector']]
        assert row['status']=='RevScript' and row['anchors']
        for p,cid in row['anchors']:
            assert cid==spec['cid'] and tuple(p) not in expected
            points.add(tuple(p))
            expected[tuple(p)]=(n,spec)
    assert len(expected)==60
    assert all(str(n) not in INDEX['aid'] and n not in routes for n in (28821,28822,28826))
    for aid in (11002,11004,11005):
        points.update(tuple(p) for p,c in INDEX['aid'][str(aid)] if c==2772)
    points.update((x,31900,z) for x in range(32476,32482) for z in (4,6))
    points.update([(32478,31903,3),(32479,31903,3),(32479,31904,3),(32478,31904,4),(32476,31904,6)])
    fixtures=json.loads((ROOT/'docs/tiles-qa.json').read_text('utf8'))
    groups=defaultdict(dict)
    for x,y,z in points:
        groups[x//256*256,y//256*256,z][x%256,y%256]=(x,y,z)
    seen=set()
    for area,offsets in groups.items():
        header=b'\xfe\x04'+esc(struct.pack('<HHB',*area))
        for m in re.finditer(re.escape(header),buf):
            end=buf.find(b'\xfe\x04',m.end())
            for tile in re.finditer(b'\xfe\x05',buf[m.end():end]):
                start=m.end()+tile.start()
                p=offsets.get(tuple(unesc(buf[start+2:start+6])[:2]))
                if not p:
                    continue
                assert p not in seen,p
                seen.add(p)
                node=TOKEN.match(buf,start)
                props=unesc(node[2])
                ids=[read16(props,i) for i in tileslots(5,props)]
                items=[]
                while buf[node.end():node.end()+2]==b'\xfe\x06':
                    node=TOKEN.match(buf,node.end())
                    item=unesc(node[2])
                    items.append(item)
                    ids.append(read16(item))
                    node=TOKEN.match(buf,node.end())
                    assert node[1] is None
                assert ids==fixtures[','.join(map(str,p))],(p,ids)
                if p not in expected:
                    continue
                n,spec=expected[p]
                if spec.get('temporary'):
                    assert spec['cid'] not in ids
                else:
                    prefix=struct.pack('<HBH',spec['cid'],5 if spec['selector']=='uid' else 4,n)
                    assert sum(i.startswith(prefix) for i in items)==1,(p,n,items)
    assert points==seen,points-seen
    print('OK R7 OTBM',len(seen),'tiles and 60 registered starts, including six temporary portals')

"""Offline checks for the R3 reserve and incomplete sources."""
from collections import Counter
import json
import re
import struct
from lupa.lua55 import LuaRuntime
from angelion import ROOT
from convert_otbm_clientid import unesc, esc


def check_map(buf,doors):
    # This fixture has plain, untagged machine parts. Compare each tile's area and offset,
    # not just the number of items. OTBM repeats area headers within the same 256x256 block.
    def location(offset):
        tile=buf.rfind(b'\xfe\x05',0,offset+2)
        area=buf.rfind(b'\xfe\x04',0,offset)
        assert 0<area<tile<=offset
        x,y,z=struct.unpack('<HHB',unesc(buf[area+2:area+12])[:5])
        dx,dy=unesc(buf[tile+2:tile+6])[:2]
        return x+dx,y+dy,z

    from orders import check_map as check_orders
    check_orders(buf,location)
    from recovered import LIGHTHOUSE, ROOMS, BANUTA
    from angelion import INDEX

    def exactly(node,point):
        start=buf.find(node)
        assert start>=0 and location(start)==tuple(point) and buf.find(node,start+1)<0, point

    for uid,pos,gift,_ in LIGHTHOUSE.values():
        chest=esc(struct.pack('<HBHBH',2472,4,2000,5,uid))
        exactly(b'\xfe\x06'+chest+b'\xfe\x06'+esc(struct.pack('<H',gift))+b'\xff\xff',pos)
    for uid,inside,outside in ROOMS.values():
        exactly(b'\xfe\x06'+esc(struct.pack('<HBHHB',1949,8,*outside))+b'\xff',inside)
    for kind,keys,attr in [('uid',[x[0] for x in ROOMS.values()],5),('aid',BANUTA,4)]:
        for number in keys:
            (pos,cid),=INDEX[kind][str(number)]
            assert cid==1949
            exactly(b'\xfe\x06'+esc(struct.pack('<HBH',cid,attr,number))+b'\x08'+bytes(5)+b'\xff',pos)
    for pos,cid in INDEX['aid']['62378']:
        exactly(b'\xfe\x06'+esc(struct.pack('<HBH',cid,4,62378))+b'\xff',pos)

    # Original tile payloads for Paradox and POI mechanisms, including the
    # empty landing squares. Encode x/y offsets just like other OTBM fields.
    for (x,y,z),payload in {
        (32497,31887,7):'096700fe06e911fffe06320e05f92affff',
        (32481,31904,5):'0301000000099901fe06d40a04fb2affff',
        (32479,31900,5):'09af01ff', (32476,31900,5):'fe06af0104fc2affff',
        (32478,31904,5):'0301000000099901ff',
        (32906,32287,12):'fe06af0105aecaffff', (32854,32321,11):'095f01ff',
        (32826,32273,12):'fe06af0105d738ffff',
        (32767,32358,15):'fe066101048441ffff', (32754,32365,15):'095f01ff',
        (32749,32382,15):'096101fe06100a048541ffff', (32725,32381,15):'099901ff',
        (32741,32382,15):'096101fe06100a048641ffff', (32827,32241,12):'099a01ff',
    }.items():
        node=b'\xfe\x05'+esc(bytes([x%256,y%256]))+bytes.fromhex(payload)
        assert sum(location(m.start())==(x,y,z) for m in re.finditer(re.escape(node),buf))==1,(x,y,z)
    # Four empty, untagged chests stand on the original effect tiles.
    for x in range(32477,32481):
        node=b'\xfe\x05'+bytes([x%256,31900%256])+bytes.fromhex('0301000000099901fe061109fffe06a809ffff')
        assert sum(location(m.start())==(x,31900,1) for m in re.finditer(re.escape(node),buf))==1
    # These doors have a single unescaped AID and no other item attributes.
    expected=Counter((tuple(map(int,k.split(','))),cid,aid) for k,(aid,cid,*_) in doors.items() if aid)
    actual=Counter()
    candidates={(cid,aid) for _,cid,aid in expected}
    for match in re.finditer(rb'\xfe\x06..\x04..\xff',buf,re.S):
        cid,_,aid=struct.unpack('<HBH',match[0][2:7])
        if (cid,aid) not in candidates:
            continue
        record=(location(match.start()),cid,aid)
        if record in expected:
            actual[record]+=1
    assert actual==expected and len(actual)==111
    # Independent reverse check: find every quest door beside a 3501 mailbox,
    # including doors without any action ID.
    boxes={location(m.start()) for m in re.finditer(b'\xfe\x06\xad\x0d',buf)}
    verified={(32147,31122,11),(32101,31263,7),(31921,32651,8)}
    assert verified<={location(m.start()) for m in re.finditer(b'\xfe\x06\xb4\x0d\xff',buf)}
    boxes.update(verified)
    native=(ROOT/'data/lib/core/doors.lua').read_text('utf8').split('QuestDoorTable = {',1)[1].partition('\n}')[0]
    types={int(n) for n in re.findall(r'(?:closedDoor|openDoor) = (\d+)',native)}
    nodes=b'|'.join(re.escape(esc(struct.pack('<H',n))) for n in types)
    adjacent={}
    for m in re.finditer(b'\xfe\x06(?:'+nodes+b')',buf):
        x,y,z=location(m.start())
        for box in ((x+1,y,z),(x-1,y,z),(x,y+1,z),(x,y-1,z)):
            if box not in boxes:
                continue
            key=f'{x},{y},{z}'
            aid,cid,_,target=doors[key]
            payload=struct.pack('<H',cid)+(struct.pack('<BH',4,aid) if aid else b'')
            assert buf.startswith(b'\xfe\x06'+esc(payload)+b'\xff',m.start())
            assert tuple(target)==box and key not in adjacent
            adjacent[key]=target
    assert adjacent=={k:v[3] for k,v in doors.items() if len(v)==4} and len(adjacent)==20
    actual=Counter()
    for node in re.finditer(rb'\xfe\x06[\x4a-\x51]\x03\xff',buf):
        actual[(*location(node.start()),struct.unpack('<H',node[0][2:4])[0])]+=1
    expected=Counter()
    for x,y,z,cid in json.loads((ROOT/'migration/machines.json').read_text('utf8')):
        expected[x,y,z,cid]+=1
        vertical=cid in (844,848)
        expected[x+int(not vertical),y+int(vertical),z,cid+1]+=1
    assert expected==actual and len(actual)==182
    for x,y,tail in [(32098,32204,b'\x60\x01\xfe\x06\xd5\x0a\xff'),
                     (32104,32204,b'\x60\x01\xfe\x06\xd5\x0a\xff')]+[
                         (x,32205,b'\x8a\x16') for x in range(32099,32102)]:
        target=b'\xfe\x05'+bytes([x%256,y%256,9])+tail+b'\xff'
        assert sum(location(m.start())==(x,y,8) for m in re.finditer(re.escape(target),buf))==1


def check(out,report):
    batch=report['batch_r4']
    assert len(batch)==108
    tutorial={'aid':{62436,62437,62438,62439},'uid':{50085,50093,50094}}
    assert not any(e['number'] in tutorial.get(e['selector'],()) for e in report['events'])
    native=json.loads((ROOT/'docs/registry-1.8.json').read_text('utf8'))['use']
    assert not set(map(str,(8040,5304,5747,8267,8268,9569))).intersection(native)
    assert sum(bool(e.get('coveredBy')) for e in report['events'])==7
    def original(path):
        return report['batch_r5'].get(path,{}).get('before',report['files'][path])
    counts=Counter(original(p) for p in batch)
    assert counts['Compilado sin anclaje']==23 and counts['Anclaje recuperado']==2 and counts['Compilado sin XML']==17
    assert counts['Sin XML activo']==4 and counts['Parcial']==1 and counts['Biblioteca sin código']==6
    assert all((out/e['reserve']).is_file() for e in report['events'] if e.get('reserve'))
    for path in batch:
        status=original(path)
        assert (out/'reserve'/path).is_file()==(status in {'Sin XML activo','Compilado sin XML'}),path
    shop=(out/'reserve/data/npc/scripts/Sell/food.lua').read_text('utf8')
    assert "{'grape'}, 3592," in shop and "{'strawberry'}, 3591," in shop
    david='data/npc/crystalserver/quests/a_strange_fellow.lua'
    assert not (out/david).exists()
    npc=LuaRuntime()
    npc.globals().davidSource=(ROOT/david).read_text('utf8')
    npc.execute((ROOT/'migration/check_david.lua').read_text('utf8'),name='check_david.lua')
    vm=LuaRuntime()
    vm.globals().source=lambda p:(out/p).read_text('utf8')
    vm.globals().pairsToTest=vm.table_from(json.loads((ROOT/'migration/machines.json').read_text('utf8')),recursive=True)
    vm.globals().spellsToTest=vm.table_from(sorted('reserve/'+p for p in batch if '/spells/scripts/' in p))
    vm.globals().modulesToTest=vm.table_from(sorted(
        p.relative_to(out).as_posix() for p in (out/'reserve').rglob('*.lua')
        if not {'npc','spells'}.intersection(p.relative_to(out).parts)))
    vm.globals().commandsToTest=vm.table_from({r['value']:r['native'] for r in report['native'] if r['value'] in ('!serverinfo','!uptime') and r.get('native')})
    vm.execute((ROOT/'migration/check_r4.lua').read_text('utf8'),name='check_r4.lua')

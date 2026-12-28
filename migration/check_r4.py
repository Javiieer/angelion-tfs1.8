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

    # Four empty, untagged chests stand on the original effect tiles.
    for x in range(32477,32481):
        node=b'\xfe\x05'+bytes([x%256,31900%256])+bytes.fromhex('0301000000099901fe061109fffe06a809ffff')
        assert sum(location(m.start())==(x,31900,1) for m in re.finditer(re.escape(node),buf))==1
    # These doors have a single unescaped AID and no other item attributes.
    expected=Counter((tuple(map(int,k.split(','))),cid,aid) for k,(aid,cid,_) in doors.items())
    actual=Counter()
    candidates={(cid,aid) for _,cid,aid in expected}
    for match in re.finditer(rb'\xfe\x06..\x04..\xff',buf,re.S):
        cid,_,aid=struct.unpack('<HBH',match[0][2:7])
        if (cid,aid) not in candidates:
            continue
        record=(location(match.start()),cid,aid)
        if record in expected:
            actual[record]+=1
    assert actual==expected and len(actual)==110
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

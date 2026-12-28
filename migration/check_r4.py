"""Offline checks for the R3 reserve and incomplete sources."""
from collections import Counter
import json
import re
import struct
from lupa.lua55 import LuaRuntime
from angelion import ROOT
from convert_otbm_clientid import unesc


def check_map(buf):
    # This fixture has plain, untagged machine parts. Compare each tile's area and offset,
    # not just the number of items. OTBM repeats area headers within the same 256x256 block.
    def location(offset):
        tile=buf.rfind(b'\xfe\x05',0,offset+2)
        area=buf.rfind(b'\xfe\x04',0,offset)
        assert 0<area<tile<=offset
        x,y,z=struct.unpack('<HHB',unesc(buf[area+2:area+12])[:5])
        dx,dy=unesc(buf[tile+2:tile+6])[:2]
        return x+dx,y+dy,z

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
    counts=Counter(report['files'][p] for p in batch)
    assert counts['Compilado sin anclaje']==30 and counts['Compilado sin XML']==17
    assert counts['Sin XML activo']==4 and counts['Parcial']==1 and counts['Biblioteca sin código']==6
    assert all((out/e['reserve']).is_file() for e in report['events'] if e.get('reserve'))
    for path in batch:
        status=report['files'][path]
        assert (out/'reserve'/path).is_file()==(status in {'Sin XML activo','Compilado sin XML'}),path
    shop=(out/'reserve/data/npc/scripts/Sell/food.lua').read_text('utf8')
    assert "{'grape'}, 3592," in shop and "{'strawberry'}, 3591," in shop
    vm=LuaRuntime()
    vm.globals().source=lambda p:(out/p).read_text('utf8')
    vm.globals().pairsToTest=vm.table_from(json.loads((ROOT/'migration/machines.json').read_text('utf8')),recursive=True)
    vm.globals().spellsToTest=vm.table_from(sorted('reserve/'+p for p in batch if '/spells/scripts/' in p))
    vm.globals().modulesToTest=vm.table_from(sorted(
        p.relative_to(out).as_posix() for p in (out/'reserve').rglob('*.lua')
        if not {'npc','spells'}.intersection(p.relative_to(out).parts)))
    vm.globals().commandsToTest=vm.table_from({r['value']:r['native'] for r in report['native'] if r['value'] in ('!serverinfo','!uptime') and r.get('native')})
    vm.execute((ROOT/'migration/check_r4.lua').read_text('utf8'),name='check_r4.lua')

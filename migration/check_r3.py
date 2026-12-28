"""Exercise the generated R3 profile in separate Lua states."""
from collections import Counter
import xml.etree.ElementTree as ET
from lupa.lua55 import LuaRuntime
from angelion import ROOT, INDEX
import lzma
import struct


def check_chests():
    from check_r4 import check_map
    # Pin the three unescaped item nodes in the shipped map, alongside its position index.
    otbm = lzma.decompress((ROOT/'artifacts/Angelion-ClientID.otbm.xz').read_bytes())
    check_map(otbm)
    for uid, pos, cid, gift in (
        (64111, [32130,32066,12], 2473, 3483),
        (64111, [32174,32149,11], 4240, 3300),
        (62382, [32455,31968,14], 2472, 3397),
    ):
        assert [pos,cid] in INDEX['uid'][str(uid)]
        chest = struct.pack('<HBHBH',cid,4,2000,5,uid)
        reward = struct.pack('<H',gift)
        assert otbm.count(b'\xfe\x06'+chest+b'\xfe\x06'+reward+b'\xff\xff') == 1, uid
    assert INDEX['aid']['42535'] == [[[32455,31967,14],1644]]


def check(out, report):
    check_chests()
    for npc in ('Sam','Rose','Kroox'):
        xml = ET.parse(out/'data/npc'/f'{npc}.xml').getroot()
        assert xml.get('script') == f'angelion/{npc}.lua'
        assert xml.find("./parameters/parameter[@key='module_shop']") is not None, npc
    assert len(report['aliases'])==39
    for src, default in report['aliases'].items():
        assert report['files'][default]=='NPC XML'
        assert not (out/'reserve'/src).exists()
    classified = [r for r in report['events'] if r.get('itemName') is not None]
    assert len(classified)==346
    assert Counter(r['kind'] for r in classified)==Counter(Equip=144,DeEquip=134,StepIn=34,AddItem=34)
    assert all(r.get('native') or r.get('installed') or r['status']=='Conflicto nativo' for r in classified)
    assert not any(r.get('installed') for r in classified if r['kind']=='AddItem')
    native_doors=(ROOT/'data/lib/core/doors.lua').read_text('utf8')
    for pair in ('closedDoor = 1644, openDoor = 1645','lockedDoor = 6799, closedDoor = 6795, openDoor = 6796',
                 'lockedDoor = 6801, closedDoor = 6797, openDoor = 6798'):
        assert pair in native_doors
    vm = LuaRuntime()
    vm.globals().source = lambda rel: (out/rel).read_text('utf8')
    vm.execute("function dofile(rel) return assert(load(source(rel),'@'..rel))() end")
    vm.execute((ROOT/'migration/check_r3.lua').read_text('utf8'), name='check_r3.lua')
    # Of the 39 data changes in main through b02aacc, only doors.lua may be extended.
    doors='data/scripts/actions/others/doors.lua'
    original=(ROOT/doors).read_text('utf8')
    extended=(out/doors).read_text('utf8')
    assert original.count('keyDoor:register()')==1
    assert extended.strip()==original.replace('keyDoor:register()', 'keyDoor:id(9113, 9172)\nkeyDoor:register()').strip()
    for action in ('foolish_contract','waldo_corpse','santa_letterbag'):
        assert not (out/f'data/scripts/actions/quests/angelion_{action}.lua').exists()
    assert not any(e.get('installed') and e.get('client') in (127,3217) and e['kind']=='Use'
                   for e in report['events'])
    integration=LuaRuntime()
    integration.globals().source=lambda path: ((out/path) if (out/path).is_file() else (ROOT/path)).read_text('utf8')
    integration.execute("function dofile(path) return assert(load(source(path),'@'..path))() end")
    integration.execute((ROOT/'migration/check_main.lua').read_text('utf8'),name='check_main.lua')
    seymour=LuaRuntime()
    seymour.globals().arg=seymour.table_from([(out/'data/npc/scripts/angelion/Seymour.lua').as_posix()])
    seymour.execute((ROOT/'migration/test_seymour.lua').read_text('utf8'),name='test_seymour.lua')
    for name, module in [('blightwalker_bridge','blightwalker_bridge'),('pythius_restore','pythius')]:
        test = LuaRuntime()
        test.globals().arg = test.table_from([(out/'data/angelion'/f'{module}.lua').as_posix()])
        test.execute((ROOT/'migration'/f'test_{name}.lua').read_text('utf8'), name=name)

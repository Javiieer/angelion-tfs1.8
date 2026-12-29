"""Check compiled overlay, registrations, map and callbacks with Lua 5.5."""
import json
from pathlib import Path
import runpy
import sys
import xml.etree.ElementTree as ET

from lupa.lua55 import LuaRuntime
from angelion import ROOT, STAGE, lua_table


def check(out):
    report = json.loads((out/'report.json').read_text('utf8'))
    assert len(report['files']) == 1219 and len(report['missions']) == 23
    assert not report['missing'], report['missing']
    for file in (out/'data/npc').glob('*.xml'):
        script = ET.parse(file).getroot().get('script')
        assert (out/'data/npc/scripts'/script).is_file()
    for npc in ET.parse(ROOT/'artifacts/spawn.xml').iter('npc'):
        assert (out/'data/npc'/(npc.get('name')+'.xml')).is_file(), npc.get('name')
    from previous_qa import check as check_previous
    check_previous(out, report['events'])
    compiler = LuaRuntime()
    for path in list((out/'data').rglob('*.lua'))+list((out/'reserve').rglob('*.lua')):
        compiler.compile(path.read_text('utf8'), name=path.name)
    stage = STAGE.parents[1]
    prev = runpy.run_path(str(stage/'test_actions_stage.py'))
    meta = json.loads((stage/'actions-stage2-evidence.json').read_text('utf8'))
    rewards = [[r['uid'], *r['anchor'], r['storage'], r['client_prize'], r['count']] for r in meta['rewards']]
    steps = [[m['aid'], m['client_item'], m['storage'], m['points']] for m in meta['step_flags']]
    LuaRuntime().execute(prev['STUB']+'\n'+'\n'.join((out/p.relative_to(stage)).read_text('utf8')
                         for p in STAGE.rglob('*.lua'))+'\nlocal rewards='+lua_table(rewards)+
                         '\nlocal movements='+lua_table(steps)+'\n'+prev['CHECK'])
    rows = [r for r in report['events'] if r['status']=='RevScript']
    assert len(rows) == len({(r['kind'],r['selector'],r['number']) for r in rows})
    towns = json.loads((ROOT/'docs/map-structure.json').read_text('utf8'))['towns']
    runtime = LuaRuntime()
    from mechanisms import WALLS, PUZZLES, PORTALS, GATES, BRIDGES
    runtime.globals().load_source = lambda path: ((ROOT/'migration' if path in ('check_mechanisms.lua','check_routes.lua') else out)/path).read_text('utf8')
    test_tiles = json.loads((ROOT/'docs/tiles-qa.json').read_text('utf8'))
    # The OTBM scan is raw. Native TFS item.cpp/mapcache.cpp convert magic wall
    # 2129 to persistent 2128. Model only the three Banshee and four Fanfare
    # wall cells that native QA confirmed; other raw cells are unchanged.
    for position in ('32259,31890,10', '32259,31891,10', '32266,31860,11',
                     '32186,31626,8', '32187,31626,8', '32188,31626,8', '32189,31626,8'):
        ids = test_tiles[position]
        assert ids.count(2129) == 1 and 2128 not in ids, (position, ids)
        test_tiles[position] = [2128 if item_id == 2129 else item_id for item_id in ids]
    runtime.globals().testTiles = runtime.table_from(test_tiles, recursive=True)
    runtime.execute('testBridges='+lua_table(BRIDGES)+'\ntestGates='+lua_table(GATES)+'\ntestWalls='+lua_table(WALLS)+'\ntestPuzzles='+lua_table(PUZZLES)+'\ntestPortals='+lua_table(PORTALS))
    runtime.execute("function dofile(path) return assert(load(load_source(path),'@'..path))() end")
    bosses={'Ushuriel','Zugurosh','Madareth','Latrivan','Golgordan','Annihilon','Hellgorak'}
    spawns={}
    for area in ET.parse(ROOT/'artifacts/spawn.xml').iter('spawn'):
        for monster in area.findall('monster'):
            name=monster.get('name')
            if name in bosses:
                assert name not in spawns
                spawns[name]=[int(area.get('center'+a))+int(monster.get(a)) for a in 'xy']+[int(area.get('centerz'))]
    assert spawns.keys()==bosses and spawns['Golgordan']==[33236,31728,11] and spawns['Latrivan']==[33228,31728,11]
    runtime.execute('testSpawns='+lua_table(spawns))
    runtime.execute('questRoutes='+lua_table({int(k):v for k,v in report['quest_routes'].items()}))
    runtime.execute('entries='+lua_table(rows)+'\ntowns='+lua_table({k:p for k, _, p in towns}))
    hooks=runtime.execute((ROOT/'migration/check_angelion.lua').read_text('utf8')+
                          '\nreturn {handlers=handlers,creatures=creatures,player=player}')
    itemkeys={r['kind'].lower()+str(r['client']):True for r in report['events'] if r['status']=='RevScript por ítem'}
    native = json.loads((ROOT/'docs/registry-1.8.json').read_text('utf8'))
    for event in report['events']:
        if event['status'] == 'RevScript por ítem':
            kind = event['kind'].lower()
            assert str(event['client']) not in native.get(kind, {}), event
    hooks['items']=runtime.execute((ROOT/'migration/check_extra.lua').read_text('utf8')+'\nreturn seen',runtime.table_from(itemkeys))
    runtime.execute((ROOT/'migration/check_orders.lua').read_text('utf8'),hooks,name='check_orders.lua')
    from check_r3 import check as check_r3
    check_r3(out, report)
    from check_r4 import check as check_r4
    check_r4(out, report)
    from batch_r5 import HELD, PARTIAL
    final=report['batch_r5']
    assert len(final)==48 and sum(r['after'] in HELD for r in final.values())==40
    assert sum(r['after'] in PARTIAL for r in final.values())==4
    assert {r.get('selector') for r in final.values() if r.get('native')}=={'906','306','exori gran vis','exori gran frigo'}
    r5=LuaRuntime()
    r5.globals().source=lambda path: (out/path if (out/path).is_file() else ROOT/path).read_text('utf8')
    r5.execute((ROOT/'migration/check_r5.lua').read_text('utf8'),name='check_r5.lua')
    print('OK', len(rows), 'generated bindings, 40 reused from PRs 7/9/10, 24 from PR 1')


if __name__ == '__main__':
    check(Path(sys.argv[1]))

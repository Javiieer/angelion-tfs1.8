"""Amber: original item mapping, exact generated callback and focused exchange checks.

This source-only test verifies the Lua callback and generator. A native
inventory/persistence regression is a separate test, not inferred from mocks.
"""
import argparse
import ast
import hashlib
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

HERE = Path(__file__).resolve().parent
REL = 'npc/scripts/angelion/Amber.lua'
HEADER = '-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'
DONOR_SHA = '1b504b140de8cf632ccf069f9d4f109a37444a979fe736d8aae1a3ae7efe04ac'
BASELINE_SHA = '4a87a81c8da0b0a241bf345646db18c20f9131bd3c581a20106521762de66962'
CANDIDATE_SHA = '9418b15bec857a56c24380f2a2a78b472a108c1d4cb38598a4b188bf20a9fc52'
PREVIOUS_SHA = '99ae4944253f5223e0d836f0ceb24665f2ed3623f9aefe74df9f21b04052abdb'

def sha(data):
    return hashlib.sha256(data).hexdigest()

def manifest(root):
    return {str(p.relative_to(root)): sha(p.read_bytes()) for p in root.rglob('*') if p.is_file()}

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo', type=Path, required=True)
    p.add_argument('--generated', type=Path, required=True)
    p.add_argument('--source', type=Path, default=HERE / 'angelion.py')
    p.add_argument('--target', type=Path, help='Carpeta data del motor limpio; default: repo/data')
    p.add_argument('--baseline', type=Path, help='Optional original generated profile before Amber change')
    a = p.parse_args()
    target = a.target or a.repo / 'data'
    sys.path.insert(0, str(a.repo / 'migration'))
    from convert_otbm_clientid import catalog

    generated = a.generated / 'data'
    name = 'data/npc/scripts/Amber.lua'
    mapping = {int(k): int(v) for k, v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)', (generated / 'angelion/items.lua').read_text())}
    with zipfile.ZipFile(a.repo / 'artifacts/datapack-original.zip') as z:
        raw = z.read(name)
        assert sha(raw) == DONOR_SHA
        donor = ET.fromstring(z.read('data/items/items.xml'))
        stock = ET.parse(target / 'items/items.xml').getroot()
        original = catalog(z.read('data/items/items.otb'), False)
        native = catalog((target / 'items/items.otb').read_bytes(), True)
        def identity(doc, n):
            node = doc.find(f"./item[@id='{n}']")
            return node.get('name'), int(node.find("attribute[@key='weight']").get('value'))
        assert identity(donor, 2325) == ("Amber's notebook", 1300)
        assert identity(stock, 3212) == ("monk's diary", 1300)
        assert identity(donor, 2406) == identity(stock, 3294) == ('short sword', 3500)
        for source_id, native_id in ((2325, 3212), (2406, 3294)):
            assert original[source_id][0] == native[native_id][0] == mapping[source_id] == native_id
            assert [k for k, v in mapping.items() if v == native_id] == [source_id]

        raw_code = raw.decode('utf-8-sig').replace('\r', '')
        export = '\n'.join(f'_G.{fn} = {fn}' for fn in (
            'onCreatureAppear', 'onCreatureDisappear', 'onCreatureSay', 'onThink'))
        baseline = (HEADER + 'local _ENV = Angelion18.environment()\n' + raw_code + '\n' + export).rstrip() + '\n'
        assert sha(baseline.encode()) == BASELINE_SHA

        tree = ast.parse(a.source.read_text())
        cls = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == 'Port')
        method = next(n for n in cls.body if isinstance(n, ast.FunctionDef) and n.name == 'npc_script')
        stub = ast.ClassDef(name='PortProbe', bases=[], keywords=[], body=[method], decorator_list=[])
        ns = {'re': re, 'Path': Path, 'LUA': a.source.parent / 'lua', 'HEADER': HEADER}
        exec(compile(ast.fix_missing_locations(ast.Module(body=[stub], type_ignores=[])), 'probe', 'exec'), ns)
        obj = ns['PortProbe']()
        obj.source = lambda n: z.read(n).decode('utf-8-sig').replace('\r', '')
        obj.convert = lambda n: str(mapping[n])
        candidate = obj.npc_script(name).rstrip() + '\n'
        assert candidate == (generated / REL).read_text()
        assert sha(candidate.encode()) == CANDIDATE_SHA

        donor_xml = ET.fromstring(z.read('data/npc/Amber.xml'))
        npc = ET.parse(generated / 'npc/Amber.xml').getroot()
        assert npc.get('name') == 'Amber' and npc.get('script') == 'angelion/Amber.lua'
        params = {node.get('key'): node.get('value') for node in npc.find('parameters')}
        assert params == {node.get('key'): node.get('value') for node in donor_xml.find('parameters')}
        assert params['keywords'] == 'adventures;raft'
        assert params['keyword_reply1'].startswith('I fought fierce monsters')
        assert params['keyword_reply2'].startswith('I left my raft')

    helper = (target / 'npc/lib/npc.lua').read_text()
    contains = helper[helper.index('function msgcontains('):helper.index('local npcShopExhaust =')]
    # Reconstruct only the prior rejected candidate by removing the exact
    # lifecycle fallthrough guard. No test stub may override the real
    # KeywordHandler/FocusModule/NpcHandler dispatch or simulated event queue.
    start = candidate.index('    -- FocusModule.onGreet may return nil')
    finish = candidate.index("    if msgcontains(msg, 'book')", start)
    previous = candidate[:start] + candidate[finish:]
    assert sha(previous.encode()) == PREVIOUS_SHA
    marker = '\t\tfunction NpcHandler:onCreatureSay(creature, messageType, message)'
    i = helper.index(marker)
    j = helper.index('\n\tend\n\n\tfunction NpcHandler:onCloseChannel', i)
    dispatch = helper[i:j]
    vm = LuaRuntime()
    vm.compile(baseline)
    vm.compile(previous)
    vm.compile(candidate)
    sources = {}
    for n in ('npcsystem','keywordhandler','npchandler','modules'):
        rel = f'data/npc/lib/npcsystem/{n}.lua'
        sources[rel] = (target / 'npc/lib/npcsystem' / f'{n}.lua').read_text()
    reproduced, passing = vm.execute((HERE / 'check_amber.lua').read_text(), baseline, previous,
        candidate, contains, vm.table_from(sources), dispatch, vm.table_from(params))
    assert (reproduced, passing) == (4, 20)

    if a.baseline:
        before, after = manifest(a.baseline / 'data'), manifest(generated)
        assert before.keys() == after.keys()
        assert [k for k in sorted(before) if before[k] != after[k]] == [REL]
        assert before[REL] == BASELINE_SHA and after[REL] == CANDIDATE_SHA
        assert (a.baseline / 'report.json').read_bytes() == (a.generated / 'report.json').read_bytes()

    print('PASS Amber:', reproduced, 'baseline/prior mock regressions;', passing,
          'focused exact exchange controls, XML lore and stock ClientID mapping unchanged;',
          'no native or mapped-binding coverage credit.', CANDIDATE_SHA)

if __name__ == '__main__':
    main()

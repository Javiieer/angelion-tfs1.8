"""Verify exact original Dragonlord mapping and focused atomic trade callback."""
import argparse, ast, hashlib, re, zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE = Path(__file__).resolve().parent

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo', type=Path, required=True)
    p.add_argument('--generated', type=Path, required=True)
    p.add_argument('--source', type=Path, default=HERE/'angelion.py')
    a = p.parse_args()
    tree = ast.parse(a.source.read_text())
    cls = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == 'Port')
    method = next(n for n in cls.body if isinstance(n, ast.FunctionDef) and n.name == 'npc_script')
    probe = ast.ClassDef(name='PortProbe', bases=[], keywords=[], body=[method], decorator_list=[])
    ns = {'re':re, 'Path':Path, 'LUA':HERE/'lua',
          'HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
    exec(compile(ast.fix_missing_locations(ast.Module(body=[probe], type_ignores=[])), 'probe', 'exec'), ns)
    name = 'data/npc/scripts/An Old Dragonlord.lua'
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
        raw = z.read(name)
        assert hashlib.sha256(raw).hexdigest() == '733a54516dcb1c677b075ef3dc297a16a2229d489844c8359c10aef2a1147ce2'
        obj = ns['PortProbe']()
        obj.source = lambda n: z.read(n).decode('utf-8-sig').replace('\r', '')
        script = obj.npc_script(name).rstrip()+'\n'
    assert script == (a.generated/'data/npc/scripts/angelion/An Old Dragonlord.lua').read_text()
    assert hashlib.sha256(script.encode()).hexdigest() == '98381b262dbc28b30ef43762fb85a27515b56ad4bf134d99c339a66518a7b006'
    vm = LuaRuntime()
    vm.compile(script)
    n = vm.execute((HERE/'check_old_dragonlord.lua').read_text(), script)
    assert n == 7, n
    print('PASS Dragonlord', n, 'focused replies, exact carried exchange and capacity rollback, original prompts')

if __name__ == '__main__':
    main()

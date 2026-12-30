"""Verify Elathriel's generated classic key sale against the original source."""
import argparse
import ast
import hashlib
import re
import zipfile
from pathlib import Path

from lupa.lua55 import LuaRuntime

HERE = Path(__file__).resolve().parent
HEADER = '-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', type=Path, required=True)
    parser.add_argument('--generated', type=Path, required=True)
    args = parser.parse_args()
    source = ast.parse((HERE / 'angelion.py').read_text())
    port = next(n for n in source.body if isinstance(n, ast.ClassDef) and n.name == 'Port')
    method = next(n for n in port.body if isinstance(n, ast.FunctionDef) and n.name == 'npc_script')
    probe = ast.ClassDef(name='PortProbe', bases=[], keywords=[], body=[method], decorator_list=[])
    scope = {'re': re, 'Path': Path, 'LUA': HERE / 'lua', 'HEADER': HEADER}
    exec(compile(ast.fix_missing_locations(ast.Module(body=[probe], type_ignores=[])), 'probe', 'exec'), scope)
    with zipfile.ZipFile(args.repo / 'artifacts/datapack-original.zip') as donor:
        obj = scope['PortProbe']()
        obj.source = lambda name: donor.read(name).decode('utf-8-sig').replace('\r', '')
        script = obj.npc_script('data/npc/scripts/Elathriel.lua').rstrip() + '\n'
        assert script == (args.generated / 'data/npc/scripts/angelion/Elathriel.lua').read_text()
        lua = LuaRuntime()
        lua.compile(script)
        count = lua.execute((HERE / 'check_elathriel.lua').read_text(), script)
        assert count == 26, count
    print('PASS Elathriel', count, 'classic key sale, exact change and rollback', hashlib.sha256(script.encode()).hexdigest())


if __name__ == '__main__':
    main()

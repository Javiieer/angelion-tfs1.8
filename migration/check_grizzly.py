"""Verify Grizzly's native-profile reward and unchanged 30-task table."""
import argparse, ast, hashlib, re, zipfile, xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE = Path(__file__).resolve().parent
HEADER = '-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', type=Path, required=True)
    parser.add_argument('--generated', type=Path, required=True)
    args = parser.parse_args()
    source = ast.parse((HERE/'angelion.py').read_text())
    port = next(n for n in source.body if isinstance(n, ast.ClassDef) and n.name == 'Port')
    method = next(n for n in port.body if isinstance(n, ast.FunctionDef) and n.name == 'npc_script')
    probe = ast.ClassDef(name='PortProbe', bases=[], keywords=[], body=[method], decorator_list=[])
    scope = {'re': re, 'Path': Path, 'LUA': HERE/'lua', 'HEADER': HEADER}
    exec(compile(ast.fix_missing_locations(ast.Module(body=[probe], type_ignores=[])), 'probe', 'exec'), scope)
    with zipfile.ZipFile(args.repo/'artifacts/datapack-original.zip') as donor:
        obj = scope['PortProbe']()
        obj.source = lambda name: donor.read(name).decode('utf-8-sig').replace('\r','')
        script = obj.npc_script('data/npc/scripts/killinginthenameof.lua').rstrip()+'\n'
    assert script == (args.generated/'data/npc/scripts/angelion/killinginthenameof.lua').read_text()
    table = (args.generated/'data/angelion/tasks.lua').read_text()
    assert len(re.findall(r'^  \[\d+\] =',table,re.M)) == 30
    money = [int(n) for n in re.findall(r'\["money"\] = (\d+)',table)]
    assert len(money) == 9 and max(money) == 5000
    xml = ET.parse(args.repo/'data/items/items.xml').getroot()
    for cid, worth in [(3031,1),(3035,100),(3043,10000)]:
        node = xml.find(f"./item[@id='{cid}']")
        assert node.find("./attribute[@key='weight']").get('value') == '10'
        assert node.find("./attribute[@key='worth']").get('value') == str(worth)
    lua = LuaRuntime()
    lua.compile(script)
    count = lua.execute((HERE/'check_grizzly.lua').read_text(),script,table)
    assert count == 78,count
    print('PASS Grizzly',count,'30 unchanged tasks, inventory-only rewards',hashlib.sha256(script.encode()).hexdigest())

if __name__ == '__main__':
    main()

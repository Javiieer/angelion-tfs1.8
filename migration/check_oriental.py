"""Classic Druid addon exact generator template and safe native state transition."""
import argparse,ast,re,zipfile,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--source',type=Path,default=HERE/'angelion.py');a=p.parse_args()
 tree=ast.parse(a.source.read_text());cls=next(n for n in tree.body if isinstance(n,ast.ClassDef) and n.name=='Port');method=next(n for n in cls.body if isinstance(n,ast.FunctionDef) and n.name=='npc_script')
 probe=ast.ClassDef(name='PortProbe',bases=[],keywords=[],body=[method],decorator_list=[]);ns={'re':re,'Path':Path,'LUA':HERE/'lua','HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
 exec(compile(ast.fix_missing_locations(ast.Module(body=[probe],type_ignores=[])),'probe','exec'),ns)


 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  obj=ns['PortProbe']();obj.source=lambda n:z.read(n).decode('utf-8-sig').replace('\r','')
  for pair,bit,key in [(('Ishina','Habdel'),1,22017),(('Razan','Miraia'),2,22018)]:
   assert z.read(f'data/npc/scripts/{pair[0]}.lua')==z.read(f'data/npc/scripts/{pair[1]}.lua')
   scripts=[obj.npc_script(f'data/npc/scripts/{npc}.lua').rstrip()+'\n' for npc in pair];assert scripts[0]==scripts[1]
   for npc,script in zip(pair,scripts):
    assert script==(a.generated/f'data/npc/scripts/angelion/{npc}.lua').read_text()
    assert f'local bit, claimed = {bit}, {key}' in script
    lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_oriental.lua').read_text(),script,bit,key);assert n==(26 if bit==1 else 38),n
    print('PASS',npc,n,'Oriental exact independent addon and receipt, premium/ownership/sibling, confirmation/shop isolation, all material rollback',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

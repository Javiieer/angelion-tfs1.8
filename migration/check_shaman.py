"""Classic Shaman addon exact generator template and safe native state transition."""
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
  for npc,key,bit,male,female,materials,word in (
      ('Chondur',22020,2,154,158,[(3002,5),(5014,1),(5810,5)],'staff'),
      ('Chondur',22021,1,154,158,[(3348,5),(3403,5)],'mask')):
   script=obj.npc_script(f'data/npc/scripts/{npc}.lua').rstrip()+'\n'
   assert script==(a.generated/f'data/npc/scripts/angelion/{npc}.lua').read_text()
   lua=LuaRuntime();lua.compile(script)
   types=lua.table_from([lua.table_from(row) for row in materials]);n=lua.execute((HERE/'check_shaman.lua').read_text(),script,bit,key,male,female,types,word)
   assert n==({22020:42,22021:36}[key]),n
   print('PASS',npc,key,n,'exact addon receipt/material, independent sibling, strict confirmation, locked base guard, rollback',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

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
  for npc,key,bit,male,female,materials,word in (
      ('Atrad',22027,2,152,156,[(5804,1),(5930,1)],'addon'),
      ('Erayo',22026,1,152,156,[(5909,50),(5910,50),(5911,50),(5912,50),(5913,50),(5914,50),(5886,10)],'addon'),
      ('Ariella',22034,2,151,155,[(6101,1),(6102,1),(6100,1),(6099,1)],'addon'),
      ('Duncan',22033,1,151,155,[(6126,100),(6097,100),(6098,100)],'addon')):
   script=obj.npc_script(f'data/npc/scripts/{npc}.lua').rstrip()+'\n'
   assert script==(a.generated/f'data/npc/scripts/angelion/{npc}.lua').read_text()
   lua=LuaRuntime();lua.compile(script)
   types=lua.table_from([lua.table_from(row) for row in materials]);n=lua.execute((HERE/'check_locked_outfit.lua').read_text(),script,bit,key,male,female,types,word)
   assert n==({'Atrad':35,'Erayo':55,'Ariella':44,'Duncan':40}[npc]),n
   print('PASS',npc,key,n,'exact addon receipt/material, independent sibling, strict confirmation, locked base guard, rollback',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

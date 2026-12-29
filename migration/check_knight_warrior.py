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
      ('Morgan',22007,1,131,139,[(5892,1),(5880,100)],'knight'),
      ('Morgan',22039,2,134,142,[(5887,1),(5880,100)],'warrior sword'),
      ('Gregor',22008,2,131,139,[(5893,100),(5924,1),(5885,1),(5887,1)],'addon'),
      ('Trisha',22038,1,134,142,[(5925,100),(5899,100),(5884,1),(5919,1)],'shoulder spike')):
   script=obj.npc_script(f'data/npc/scripts/{npc}.lua').rstrip()+'\n'
   assert script==(a.generated/f'data/npc/scripts/angelion/{npc}.lua').read_text()
   lua=LuaRuntime();lua.compile(script)
   types=lua.table_from([lua.table_from(row) for row in materials]);n=lua.execute((HERE/'check_knight_warrior.lua').read_text(),script,bit,key,male,female,types,word)
   assert n==(31 if npc=='Morgan' else 38 if npc=='Gregor' else 40),n
   print('PASS',npc,key,n,'exact addon receipt/material, independent sibling, strict confirmation, wrong spirit rejection, rollback',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

"""Classic Beggar addon exact generator template and safe native state transition."""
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
  for npc,key,bit,male,female,materials,word,price in (
      ('Simon the Beggar',22029,1,153,157,[(5883,100)],'addon',20000),
      ('Simon the Beggar',22030,2,153,157,[(6107,1)],'staff',0)):
   script=obj.npc_script(f'data/npc/scripts/{npc}.lua').rstrip()+'\n'
   assert script==(a.generated/f'data/npc/scripts/angelion/{npc}.lua').read_text()
   donor=obj.source(f'data/npc/scripts/{npc}.lua')
   def parts(t):
    x=t.index('function key(');y=t.index('\nnode1 = keywordHandler' if 'node1 = keywordHandler' in t else '\nnode4 = keywordHandler',x)
    j=t.index('node4 = keywordHandler');k=t.index('npcHandler:addModule(FocusModule',j)
    return t[x:y]+t[j:k]
   assert parts(donor)==parts(script) and hashlib.sha256(parts(script).encode()).hexdigest()=='20ca68af62c019210510bfcab72d320d526652d0b5b6e1ca6a580375692528aa'
   lore=donor[donor.index('function SimonBeggarStaffStorage'):donor.index('function BeggarFirst')]
   assert lore in script

   lua=LuaRuntime();lua.compile(script)
   types=lua.table_from([lua.table_from(row) for row in materials]);n=lua.execute((HERE/'check_beggar.lua').read_text(),script,bit,key,male,female,types,word,price)
   assert n==({22029:49,22030:35}[key]),n
   print('PASS',npc,key,n,'exact addon receipt/material, independent sibling, strict confirmation, locked base guard, rollback',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

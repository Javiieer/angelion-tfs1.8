"""Swolt source, exact stage and native stack exchange; ordinary shop source retained."""
import argparse,ast,re,zipfile,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--source',type=Path,default=HERE/'angelion.py');p.add_argument('--baseline',type=Path);a=p.parse_args()
 tree=ast.parse(a.source.read_text());cls=next(n for n in tree.body if isinstance(n,ast.ClassDef) and n.name=='Port');method=next(n for n in cls.body if isinstance(n,ast.FunctionDef) and n.name=='npc_script')
 probe=ast.ClassDef(name='PortProbe',bases=[],keywords=[],body=[method],decorator_list=[]);ns={'re':re,'Path':Path,'LUA':HERE/'lua','HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
 exec(compile(ast.fix_missing_locations(ast.Module(body=[probe],type_ignores=[])),'probe','exec'),ns)
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  obj=ns['PortProbe']();obj.source=lambda n:z.read(n).decode('utf-8-sig').replace('\r','')
  donor=obj.source('data/npc/scripts/Swolt.lua');script=obj.npc_script("data/npc/scripts/Swolt.lua").rstrip()+'\n'
  assert script==(a.generated/"data/npc/scripts/angelion/Swolt.lua").read_text()
  assert 'getPlayerStorageValue(cid, 85300) >= 4' in donor and 'doPlayerAddItem(cid, 11240, 10)' in donor
  assert script.count('player:getStorageValue(85300) >= 4')==2 and 'setStorageValue' not in script
  assert "player:exchangeItemsExact(rice, 1, balls, 10)" in script
  if a.baseline:
   old=(a.baseline/'data/npc/scripts/angelion/Swolt.lua').read_text()
   pattern=r'local items = \{.*?\n\s*openAngelionShop\(npcHandler, cid, items\)'
   assert re.search(pattern,old,re.S).group()==re.search(pattern,script,re.S).group()
   def man(r):return {str(f.relative_to(r)):hashlib.sha256(f.read_bytes()).hexdigest() for f in r.rglob('*') if f.is_file()}
   before=man(a.baseline/'data');after=man(a.generated/'data');assert before.keys()==after.keys() and len(after)==1397 and [k for k in sorted(before) if before[k]!=after[k]]==['npc/scripts/angelion/Swolt.lua']
   assert man(a.baseline/'reserve')==man(a.generated/'reserve') and (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
  lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_swolt_rice.lua').read_text(),script)
  assert n==20,n
  print('PASS Swolt',n,'exact one-to-ten stack exchange, stage gate and recheck, rollback, consent, actor isolation and preserved six shop offers',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

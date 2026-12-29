"""Donor-exact string order and player-scoped native queue controls."""
import argparse,ast,re,zipfile,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--source',type=Path,default=HERE/'angelion.py');p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
 tree=ast.parse(a.source.read_text());cls=next(n for n in tree.body if isinstance(n,ast.ClassDef) and n.name=='Port');method=next(n for n in cls.body if isinstance(n,ast.FunctionDef) and n.name=='npc_script')
 probe=ast.ClassDef(name='PortProbe',bases=[],keywords=[],body=[method],decorator_list=[]);ns={'re':re,'Path':Path,'HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
 exec(compile(ast.fix_missing_locations(ast.Module(body=[probe],type_ignores=[])),'probe','exec'),ns)
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  obj=ns['PortProbe']();obj.source=lambda n:z.read(n).decode('utf-8-sig').replace('\r','')
  for npc,count in [('lugri',4),('budrik',1)]:
   name=f'data/npc/scripts/{npc}.lua';donor=obj.source(name);script=obj.npc_script(name).rstrip()+'\n'
   assert script==(a.generated/'data/npc/scripts/angelion'/f'{npc}.lua').read_text(),npc
   assert not re.search(r'selfSay\(\{',script)
   arrays=re.findall(r'selfSay\((\{[^\n]+\}), cid\)',donor);assert len(arrays)==count
   runtime=LuaRuntime();runtime.compile(script);expected=runtime.eval('{'+','.join(arrays)+'}')
   result=runtime.execute((HERE/'check_independent_npcs.lua').read_text(),script,npc,expected)
   assert result==(9 if npc=='lugri' else 7),result
   print('PASS',npc,result,'exact dialogue/focus/grant/threshold/release controls',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

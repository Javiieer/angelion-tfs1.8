"""Portable native API mocks for Zalamon Children and Wrath crate."""
import argparse,ast,re,zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 ap=argparse.ArgumentParser(description=__doc__)
 ap.add_argument('--repo',type=Path,default=HERE.parent)
 ap.add_argument('--source',type=Path,default=HERE/'angelion.py')
 ap.add_argument('--generated',type=Path)
 args=ap.parse_args()
 tree=ast.parse(args.source.read_text(encoding='utf8'))
 cls=next(n for n in tree.body if isinstance(n,ast.ClassDef) and n.name=='Port')
 method=next(n for n in cls.body if isinstance(n,ast.FunctionDef) and n.name=='npc_script')
 probe=ast.ClassDef(name='PortProbe',bases=[],keywords=[],body=[method],decorator_list=[])
 ns={'re':re,'Path':Path,'LUA':args.source.parent/'lua','HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
 exec(compile(ast.fix_missing_locations(ast.Module(body=[probe],type_ignores=[])),'probe','exec'),ns)
 names=('Zalamon',)
 with zipfile.ZipFile(args.repo/'artifacts/datapack-original.zip') as z:
  p=ns['PortProbe']();p.source=lambda n:z.read(n).decode('utf-8-sig').replace('\r','')
  scripts=[p.npc_script(f'data/npc/scripts/{n}.lua').rstrip()+'\n' for n in names]
 if args.generated:
  for name,script in zip(names,scripts):assert (args.generated/'data/npc/scripts/angelion'/f'{name}.lua').read_text(encoding='utf8')==script,name
 rt=LuaRuntime()
 for script in scripts:rt.compile(script)
 n=rt.execute((HERE/'check_zalamon.lua').read_text(encoding='utf8'),*scripts);assert n==14,n
 print('PASS',n,'portable Zalamon Children progress, per-player cancel, exact crest, capacity/XP/replay')
 wrath=LuaRuntime().execute((HERE/'check_zalamon_wrath.lua').read_text(encoding='utf8'),scripts[0],'candidate');assert wrath==16,wrath
 print('PASS',wrath,'Wrath crate final confirmation, exact materials, capacity rollback, cancellation and map markers')
if __name__=='__main__':main()

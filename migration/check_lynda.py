"""Classic Mage addon exact generator template and safe native state transition."""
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
  script=obj.npc_script('data/npc/scripts/Lynda.lua').rstrip()+'\n'
 assert script==(a.generated/'data/npc/scripts/angelion/Lynda.lua').read_text()
 assert 'local claimed = 22663' in script
 lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_lynda.lua').read_text(),script);assert n==75,n
 print('PASS',n,'classic Mage premium/stock addon, exact confirm/material, repeated/cross-sex/legacy ownership, all 13 partial/failed removal and grant rollback, other addon bits retained',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

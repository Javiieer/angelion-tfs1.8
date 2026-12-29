"""Generator-exact Arkulius stage2 reward transaction checks."""
import argparse,ast,re,zipfile,hashlib
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--source',type=Path,default=HERE/'angelion.py');a=p.parse_args()
 tree=ast.parse(a.source.read_text());cls=next(n for n in tree.body if isinstance(n,ast.ClassDef) and n.name=='Port');methods=[n for n in cls.body if isinstance(n,ast.FunctionDef) and n.name in ('npc_script','convert')]
 probe=ast.ClassDef(name='PortProbe',bases=[],keywords=[],body=methods,decorator_list=[]);ns={'re':re,'Path':Path,'HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
 exec(compile(ast.fix_missing_locations(ast.Module(body=[probe],type_ignores=[])),'probe','exec'),ns)
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  obj=ns['PortProbe']();obj.source=lambda n:z.read(n).decode('utf-8-sig').replace('\r','');obj.ids={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(a.generated/'data/angelion/items.lua').read_text())};obj.messages=[]
  script=obj.npc_script('data/npc/scripts/Arkulius.lua').rstrip()+'\n'
 assert script==(a.generated/'data/npc/scripts/angelion/Arkulius.lua').read_text()
 assert 'doPlayerRemoveItem(cid, 8310, 1)' not in script and 'player:exchangeItemsExact(matter, 1, Angelion18.client(reward), 1)' in script
 lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_arkulius.lua').read_text(),script);assert n==31,n
 print('PASS',n,'exact Arkulius class rewards, native exchange failure, no reward floor fallback, stage and repeat/actor isolation',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

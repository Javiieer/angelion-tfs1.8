"""Generator exact Cael confirmation, stage and experience safeguards."""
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
  script=obj.npc_script('data/npc/scripts/Cael.lua').rstrip()+'\n';donor=obj.source('data/npc/scripts/Cael.lua')
 assert script==(a.generated/'data/npc/scripts/angelion/Cael.lua').read_text()
 assert 'elseif Topic[cid] == 1 and answer == "yes" then' in script
 # Later lore/source gate branches, additional cloth/crest exchanges and trade unchanged
 # except normal generator client-ID mapping. No claim about later native shop operation.
 for n in range(1,13):
  assert f'getPlayerStorageValue(cid, tomes) >= {n} then' in script and f'getPlayerStorageValue(cid, tomes) >= {n} then' in donor
 assert 'getPlayerStorageValue(cid, 85300) >= 6' in script and 'getPlayerStorageValue(cid, 85300) >= 6' in donor
 lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_cael.lua').read_text(),script);assert n==29,n
 print('PASS',n,'Cael explicit yes, cancel, stale focus, independent actors, 12-tome cap and 5000 XP extras, exact generated source',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

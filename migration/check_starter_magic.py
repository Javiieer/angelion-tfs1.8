"""All thirteen original magic starter reward writers, exact callback-only scope."""
import argparse,hashlib,re,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
NAMES={'Asima','Chuckles','Fenech','Frans','Frederik','Nelly','Rabaz','Rachel','Shiriel','Sigurd','Tandros','Topsy','Xodet'}
PAT=r'function creatureSayCallback\(cid, type, msg\).*?npcHandler:addModule\(FocusModule:new\(\)\)'
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--baseline',type=Path);a=p.parse_args()
 root=a.generated/'data';template=(HERE/'lua/starter_magic_claim.lua').read_text()
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  for n in NAMES:
   donor=z.read('data/npc/scripts/'+n+'.lua').decode('utf8','replace')
   blocks=re.findall(PAT,donor,re.S);count=2 if n=='Shiriel' else 1
   assert len(blocks)==count and all('getPlayerStorageValue(cid, 30002) == -1' in b and 'local items = {[1] = 2190, [2] = 2182, [5] = 2190, [6] = 2182}' in b and 'doPlayerAddItem(cid, items[getPlayerVocation(cid)], 1)' in b for b in blocks)
   new=(root/'npc/scripts/angelion'/f'{n}.lua').read_text()
   assert new.count(template)==count and 'setPlayerStorageValue(cid, 30002, 1)' not in new
   if a.baseline:
    old=(a.baseline/'data/npc/scripts/angelion'/f'{n}.lua').read_text()
    assert re.sub(PAT,lambda _:template,old,flags=re.S)==new,n
 all_writers={f.stem for f in (root/'npc/scripts/angelion').glob('*.lua') if 'player:setStorageValue(30002, 1)' in f.read_text()};assert all_writers==NAMES
 assert not any('setPlayerStorageValue(cid, 30002, 1)' in f.read_text() for f in (root/'npc/scripts/angelion').glob('*.lua'))
 if a.baseline:
  def man(r):return {str(f.relative_to(r)):hashlib.sha256(f.read_bytes()).hexdigest() for f in r.rglob('*') if f.is_file()}
  before=man(a.baseline/'data');after=man(root);assert before.keys()==after.keys() and len(after)==1397 and [k for k in sorted(before) if before[k]!=after[k]]==sorted('npc/scripts/angelion/'+n+'.lua' for n in NAMES)
  assert man(a.baseline/'reserve')==man(a.generated/'reserve') and (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 lua=LuaRuntime();lua.compile(template);n=lua.execute((HERE/'check_starter_magic.lua').read_text(),template)
 assert n==25,n
 print('PASS starter magic',n,'shared receipt, exact one-shot consent, vocation recheck, inventory-only grant/rollback, 13 NPC and 14 callbacks with all shops unchanged')
if __name__=='__main__':main()

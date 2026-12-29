"""Exact donor row identity repair: preserve prices, subtypes, order, callback and stock."""
import argparse,hashlib,re,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
NAMES={'Asima','Chuckles','Fenech','Frans','Frederik','Nelly','Rabaz','Rachel','Shiriel','Sigurd','Tandros','Topsy','Xodet'}
PAT=r"shopModule:addBuyableItem\(\{'(fire field|energy field)'\},\s*(\d+),\s*(\d+),\s*(\d+),\s*'([^']+)'\)"
FIX=r"(:addBuyableItem\(\{'energy field'\},\s*)3188(,\s*\d+,\s*\d+,\s*'energy field rune'\))"
def manifest(root):return {str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in root.rglob('*') if p.is_file()}
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--baseline',type=Path);a=p.parse_args()
 r=a.generated/'data';lua=LuaRuntime()
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  old=ET.fromstring(z.read('data/items/items.xml'))
  for name in sorted(NAMES):
   d=z.read('data/npc/scripts/'+name+'.lua').decode('utf8','replace'); rel=Path('npc/scripts/angelion')/(name+'.lua');g=(r/rel).read_text();o=re.findall(PAT,d);n=re.findall(PAT,g)
   assert len(o)==len(n)==(4 if name=='Shiriel' else 2)
   for v,w in zip(o,n):
    assert v[0]==w[0] and v[1]=='2301' and w[1]==('3164' if v[0]=='energy field' else '3188') and v[2:]==w[2:] and v[4]==v[0]+' rune',name
   assert re.search(r"addBuyableItemContainer\(\{'bp energy field'\},\s*\d+,\s*2277,",d)
   assert re.search(r"addBuyableItemContainer\(\{'bp energy field'\},\s*\d+,\s*3164,",g)
   if a.baseline:
    b=(a.baseline/'data'/rel).read_text();expected,count=re.subn(FIX,r'\g<1>3164\2',b)
    assert expected==g and count==(2 if name=='Shiriel' else 1),name
   lua.compile(g)
  def identity(i):
   x=old.find(f"./item[@id='{i}']");return x.get('name'),x.find("attribute[@key='weight']").get('value'),x.find("attribute[@key='runeSpellName']").get('value')
  assert identity(2301)==('fire field rune','70','adevo grav flam') and identity(2277)==('energy field rune','70','adevo grav vis')
 mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(r/'angelion/items.lua').read_text())}
 assert mapping[2301]==3188 and mapping[2277]==3164
 assert not any(re.search(FIX,f.read_text()) for f in (r/'npc/scripts/angelion').glob('*.lua'))
 if a.baseline:
  before,after=manifest(a.baseline/'data'),manifest(r)
  assert before.keys()==after.keys() and len(after)==1397 and {k for k in before if before[k]!=after[k]}=={'npc/scripts/angelion/'+n+'.lua' for n in NAMES}
  assert manifest(a.baseline/'reserve')==manifest(a.generated/'reserve') and (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 print('PASS field runes: 13 NPC, 14 exact donor rows, distinct fire/energy stock IDs, preserved prices/subtypes/backpacks and all other profile files')
if __name__=='__main__':main()

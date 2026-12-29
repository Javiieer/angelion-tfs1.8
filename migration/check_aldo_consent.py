"""Aldo native-proven repair preservation and exact one-shot dialogue consent."""
import argparse,hashlib,re,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
HERE=Path(__file__).resolve().parent
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--baseline',type=Path);a=p.parse_args()
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  donor=z.read('data/npc/scripts/Aldo.lua')
  assert all(x in donor for x in (b'getPlayerItemCount(cid, 10021)',b'doPlayerRemoveMoney(cid, 10000)',b'doTransformItem(item.uid, 6132)'))
 stock=ET.parse(a.repo/'data/items/items.xml').getroot()
 def attr(i,k):return stock.find(f"./item[@id='{i}']/attribute[@key='{k}']").get('value')
 assert attr(6529,'stopduration')=='1' and attr(6529,'transformequipto')=='3549' and attr(3549,'duration')=='14400' and attr(3549,'decayTo')=='6530'
 script=(a.generated/'data/npc/scripts/angelion/Aldo.lua').read_text()
 src=(HERE/'lua/bootmaker.lua').read_text()
 assert script=='-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\nlocal worn,repaired,duration=6530,6529,14400000\n'+src
 if a.baseline:
  old=(a.baseline/'data/npc/scripts/angelion/Aldo.lua').read_text()
  start='    local boots=player:getItemById(worn,true)'
  body=lambda s:s[s.index(start):s.index('\nend\n',s.index(start))]
  assert body(script)==body(old)
  def man(r):return {str(f.relative_to(r)):hashlib.sha256(f.read_bytes()).hexdigest() for f in r.rglob('*') if f.is_file()}
  before=man(a.baseline/'data');after=man(a.generated/'data');assert before.keys()==after.keys() and len(after)==1397 and [k for k in sorted(before) if before[k]!=after[k]]==['npc/scripts/angelion/Aldo.lua']
  assert man(a.baseline/'reserve')==man(a.generated/'reserve') and (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 lua=LuaRuntime();lua.compile(script);n=lua.execute((HERE/'check_aldo_consent.lua').read_text(),script)
 assert n==22,n
 print('PASS Aldo',n,'original preserved repair transform, duration, carried payment/refund, exact one-shot consent, focus and XML shop',hashlib.sha256(script.encode()).hexdigest())
if __name__=='__main__':main()

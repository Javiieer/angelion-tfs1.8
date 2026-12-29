"""Four original ordinary-cookie XML offers, their mapped identities, and exact preservation."""
import argparse, hashlib, re, xml.etree.ElementTree as ET, zipfile
from pathlib import Path
EXPECTED={'Lily':('shop_sellable',1),'Imalas':('shop_buyable',2),'Maria':('shop_buyable',5),'Urkalio':('shop_buyable',5)}
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--baseline',type=Path);a=p.parse_args()
 root=a.generated/'data'; xml=ET.parse(a.repo/'data/items/items.xml').getroot()
 def identity(doc,i):
  node=doc.find(f"./item[@id='{i}']");return node.get('name'),node.find("attribute[@key='weight']").get('value')
 assert identity(xml,3598)==('cookie','10')
 assert identity(xml,130)[0]=='exploding cookie'
 mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(root/'angelion/items.lua').read_text())}
 assert mapping[2687]==130 # unrelated global mapping untouched
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  donor=ET.fromstring(z.read('data/items/items.xml'));assert identity(donor,2687)==('cookie','10')
  found=[]
  for name in z.namelist():
   if not re.fullmatch(r'data/npc/[^/]+[.]xml',name):continue
   doc=ET.fromstring(z.read(name))
   for param in doc.iter('parameter'):
    side=param.get('key')
    if side not in ('shop_buyable','shop_sellable'):continue
    for offer in param.get('value','').split(';'):
     cols=offer.split(',')
     if len(cols)>=3 and cols[0]=='cookie' and cols[1]=='2687':
      npc=Path(name).stem
      if (root/'npc'/f'{npc}.xml').exists():found.append((npc,side,int(cols[2])))
  assert set(found)=={(npc,side,price) for npc,(side,price) in EXPECTED.items()},found
  for npc,(side,price) in EXPECTED.items():
   out=root/'npc'/f'{npc}.xml';doc=ET.parse(out).getroot()
   p=doc.find(f"parameters/parameter[@key='{side}']")
   assert p.get('value').split(';').count(f'cookie,3598,{price}')==1
   assert 'cookie,130,' not in out.read_text()
 all_cookie=[f.stem for f in (root/'npc').glob('*.xml') if 'cookie,3598,' in f.read_text()]
 assert set(all_cookie)==set(EXPECTED)
 if a.baseline:
  def man(r):return {str(f.relative_to(r)):hashlib.sha256(f.read_bytes()).hexdigest() for f in r.rglob('*') if f.is_file()}
  before=man(a.baseline/'data');after=man(root)
  assert before.keys()==after.keys() and [k for k in sorted(before) if before[k]!=after[k]]==sorted('npc/'+n+'.xml' for n in EXPECTED)
  for npc in EXPECTED:
   rel='npc/'+npc+'.xml';assert (a.baseline/'data'/rel).read_bytes().replace(b'cookie,130,',b'cookie,3598,')==(root/rel).read_bytes()
  assert man(a.baseline/'reserve')==man(a.generated/'reserve')
  assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 print('PASS exact four original cookie labels, prices, direction, food identity; unrelated global map preserved; all other generated files unchanged')
if __name__=='__main__':main()

"""Verify exact identity and scope of ten original named ordinary watch XML offers."""
import argparse,hashlib,re,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
NAMES={'Bashira','Gree Dee','Bertha','Gorn','Ahmet','Beatrice','Halif','Red Lilly'}
EXPECTED={(n,'shop_buyable',20) for n in NAMES}|{(n,'shop_sellable',6) for n in ('Beatrice','Halif')}
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--baseline',type=Path);a=p.parse_args()
 root=a.generated/'data';items=ET.parse(a.repo/'data/items/items.xml').getroot()
 def identity(doc,i):
  x=doc.find(f"./item[@id='{i}']");return x.get('name'),x.find("attribute[@key='weight']").get('value')
 assert identity(items,2906)==('watch','50') and identity(items,112)==('magical watch','50')
 assert [x.get('id') for x in items.findall('item') if x.get('name')=='watch']==['2906']
 mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(root/'angelion/items.lua').read_text())};assert mapping[2036]==112
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  donor=ET.fromstring(z.read('data/items/items.xml'));assert identity(donor,2036)==('watch','50')
  found=[]
  for name in z.namelist():
   if not re.fullmatch('data/npc/[^/]+[.]xml',name):continue
   npc=Path(name).stem
   if not (root/'npc'/f'{npc}.xml').exists():continue
   doc=ET.fromstring(z.read(name))
   for param in doc.iter('parameter'):
    side=param.get('key')
    if side not in ('shop_buyable','shop_sellable'):continue
    for offer in param.get('value','').split(';'):
     c=offer.split(',')
     if len(c)>=3 and c[0]=='watch' and c[1]=='2036':found.append((npc,side,int(c[2])))
  assert len(found)==len(set(found))==10 and set(found)==EXPECTED,found
  for npc,side,price in EXPECTED:
   doc=ET.parse(root/'npc'/f'{npc}.xml').getroot()
   val=doc.find(f"parameters/parameter[@key='{side}']").get('value').split(';')
   assert val.count(f'watch,2906,{price}')==1
   assert f'watch,112,{price}' not in val
 assert 'roll,112,20' in (root/'npc/Bezil.xml').read_text() and 'roll,112,20' in (root/'npc/Sarina.xml').read_text()
 assert 'watch,2906,20' in (root/'npc/Perod.xml').read_text() # previously reserved, unchanged
 if a.baseline:
  def man(r):return {str(f.relative_to(r)):hashlib.sha256(f.read_bytes()).hexdigest() for f in r.rglob('*') if f.is_file()}
  before=man(a.baseline/'data');after=man(root)
  assert before.keys()==after.keys() and len(after)==1397 and [k for k in sorted(before) if before[k]!=after[k]]==sorted('npc/'+n+'.xml' for n in NAMES)
  for npc in NAMES:
   rel='npc/'+npc+'.xml';assert (a.baseline/'data'/rel).read_bytes().replace(b'watch,112,',b'watch,2906,')==(root/rel).read_bytes()
  assert man(a.baseline/'reserve')==man(a.generated/'reserve') and (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 print('PASS ten exact original named watch offers, direction/prices, unique authentic identity, global mapping and reserved labels preserved')
if __name__=='__main__':main()

"""Verify the four donor stock offers; no global ID or price changes."""
import argparse, hashlib, pathlib, xml.etree.ElementTree as ET, zipfile
from convert_otbm_clientid import catalog
P=argparse.ArgumentParser();P.add_argument('--repo',required=True,type=pathlib.Path);P.add_argument('--generated',required=True,type=pathlib.Path);P.add_argument('--baseline',type=pathlib.Path);a=P.parse_args()
D=a.generated/'data';src=a.repo/'artifacts/datapack-original.zip'
CASES=[('Thomas','shop_buyable','inkwell',2600,127,3509,8),('Thomas','shop_buyable','spellbook',2175,648,3059,150),('Beatrice','shop_sellable','inkwell',2600,127,3509,8),('Halif','shop_sellable','inkwell',2600,127,3509,8)]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def manifest(p):return {str(f.relative_to(p)):sha(f) for f in p.rglob('*') if f.is_file()}
def item(root,i):return root.find(f"item[@id='{i}']")
def attr(e,k):return e.find(f"attribute[@key='{k}']").get('value')
def rows(x,d):return ET.fromstring(x).find(f"parameters/parameter[@key='{d}']").get('value').split(';')
with zipfile.ZipFile(src) as z:
 old=ET.fromstring(z.read('data/items/items.xml'));new=ET.parse(a.repo/'data/items/items.xml').getroot();oc=catalog(z.read('data/items/items.otb'),False);nc=catalog((a.repo/'data/items/items.otb').read_bytes(),True)
 assert oc[2600]==nc[127]==(127,0,112) and nc[3509]==(3509,0,112) and nc[28568]==(28568,0,224)
 assert oc[2175]==nc[648]==(648,0,96) and nc[3059]==(3059,0,96)
 assert item(new,127).get('name')=='magical inkwell' and item(new,648).get('name')=='nature magic spellbook'
 for npc,d,label,i,wrong,right,price in CASES:
  x=item(old,i);y=item(new,right);assert x.get('name')==y.get('name')==label and attr(x,'weight')==attr(y,'weight')
  if label=='spellbook':assert attr(x,'defense')==attr(y,'defense')=='14' and attr(x,'description').rstrip('.')==attr(y,'description')
  assert rows(z.read('data/npc/'+npc+'.xml'),d).count(f'{label},{i},{price}')==1
  native=a.repo/'data/npc/crystalserver/shops/mixed'/f'{(npc if npc!="Halif" else "Beatrice").lower()}.lua'
  if npc=='Halif':assert rows(z.read('data/npc/Halif.xml'),d)==rows(z.read('data/npc/Beatrice.xml'),d)
  assert f'itemName = "{label}", clientId = {right},' in native.read_text()
  r=rows((D/'npc'/f'{npc}.xml').read_bytes(),d);assert r.count(f'{label},{right},{price}')==1 and f'{label},{wrong},{price}' not in r
 if a.baseline:
  before=manifest(a.baseline/'data');after=manifest(D);assert len(before)==len(after)==1397 and before.keys()==after.keys()
  assert {k for k in before if before[k]!=after[k]}=={f'npc/{n}.xml' for n in ('Thomas','Beatrice','Halif')}
  for n in ('Thomas','Beatrice','Halif'):
   oldxml=(a.baseline/'data/npc'/f'{n}.xml').read_bytes()
   for npc,d,label,i,wrong,right,price in CASES:
    if npc==n:
     oldrow=f'{label},{wrong},{price}'.encode();newrow=f'{label},{right},{price}'.encode();assert oldxml.count(oldrow)==1;oldxml=oldxml.replace(oldrow,newrow,1)
   assert oldxml==(D/'npc'/f'{n}.xml').read_bytes()
  assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
  assert (a.baseline/'reserve').is_dir() and (a.generated/'reserve').is_dir() and manifest(a.baseline/'reserve')==manifest(a.generated/'reserve')
print('PASS four exact donor stock offers; catalog, prices, reserve and other generated files preserved')

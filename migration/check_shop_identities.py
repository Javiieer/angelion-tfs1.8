"""Exact donor labels and prices, target item identity audit for all five active bridge callers."""
import argparse,hashlib,re,sys,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
FIX={
 'Pompan':{
  'expedition backpack':(11235,10324),'expedition bag':(11236,10325),
  'dragon backpack':(11237,10326),'minotaur backpack':(11238,10327),
  'dragon tapestry':(11258,10347),'corrupted flag':(11320,10409),
  'high guard flag':(11326,10415),'legionnaire flags':(11328,10417),
  'zaogun flag':(11324,10413),'watch':(2036,2906),'inkwell':(2600,3509)},
 'Esrik':{'dagger':(2379,3267)}
}
RESERVE={'Esrik':{'draken boots':12621,'sais':11300}}
PRIOR_OMITTED={'Pompan':['crystalline arrow','drill bolt','envenomed arrow','prismatic bolt','tarsal arrow','vortex bolt']}
def rows(text):
 pat=r'''\{name\s*=\s*(["'])(.*?)\1\s*,\s*id\s*=\s*(\d+)([^}]*)\}'''
 out={}
 for m in re.finditer(pat,text):
  label=m[2].replace("\\'","'").replace('\\"','"');tail=m[4];v={}
  for k in ('buy','sell','subType'):
   x=re.search(r'\b'+k+r'\s*=\s*(\d+)',tail);v[k]=int(x[1]) if x else None
  assert label not in out,label;out[label]={'id':int(m[3]),**v}
 return out
def index(root):
 out={}
 for x in root:
  if x.get('id'):out[int(x.get('id'))]=x
  elif x.get('fromid') and x.get('toid'):
   for i in range(int(x.get('fromid')),int(x.get('toid'))+1):out[i]=x
 return out
def attrs(x):return {a.get('key').lower():a.get('value') for a in x if a.get('key') and a.get('value') is not None}
def sha(b):return hashlib.sha256(b).hexdigest()
def main():
 p=argparse.ArgumentParser();p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
 sys.path.insert(0,str(a.repo/'migration'))
 from convert_otbm_clientid import catalog
 native_xml=(a.repo/'data/items/items.xml').read_bytes();native_otb=(a.repo/'data/items/items.otb').read_bytes()
 assert sha(native_xml)=='7c2e3348f96426272a0831283e5dc914aab3d5797acf8cd5dde376e1f45df93f'
 assert sha(native_otb)=='fbba97522dc39cc927a765c4d7ea916df29c9f3cf49a652e1402956904f0c45e'
 native=index(ET.fromstring(native_xml));nc=catalog(native_otb,True)
 data=a.generated/'data';callers=sorted(f for f in data.rglob('*.lua') if 'openAngelionShop(' in f.read_text())
 assert [f.stem for f in callers]==['Arkulius','Cael','Esrik','Pompan','Swolt']
 mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(data/'angelion/items.lua').read_text())}
 fixed=valid=reserved=0
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  old_xml=z.read('data/items/items.xml');old_otb=z.read('data/items/items.otb');old=index(ET.fromstring(old_xml));oc=catalog(old_otb,False)
  for f in callers:
   npc=f.stem;donor=rows(z.read('data/npc/scripts/'+f.name).decode('utf-8-sig',errors='replace'));generated=rows(f.read_text())
   omitted=set(donor)-set(generated);assert omitted==set(PRIOR_OMITTED.get(npc,[]))|set(RESERVE.get(npc,{})),(npc,omitted)
   for label,oldid in RESERVE.get(npc,{}).items():assert donor[label]['id']==oldid;reserved+=1
   for label,row in generated.items():
    original=donor[label];assert {k:v for k,v in row.items() if k!='id'}=={k:v for k,v in original.items() if k!='id'}
    target=row['id'];sid=original['id'];assert target in nc and nc[target][2]&(1<<5) and target in native
    n=native[target].get('name','');name=label.casefold()
    if label in FIX.get(npc,{}):
     intended,expected=FIX[npc][label];assert target==expected and old[intended].get('name','').casefold()==name and n.casefold()==name
     assert intended in oc and nc[target][1:]==oc[intended][1:]
     da,na=attrs(old[intended]),attrs(native[target])
     for field in ('weight','containersize','attack','defense','weapontype'):
      if field in da:assert da[field]==na.get(field),(label,field,da[field],na.get(field))
     fixed+=1
    else:
     assert mapping[sid]==target,(npc,label,target)
     if npc=='Swolt' and label in ('mug of water','mug of beer'):
      assert n=='mug' and row['subType']==(1 if label.endswith('water') else 3) and nc[target][1]==12
     else:
      assert n.casefold().replace("'s shoulderplates"," shoulderplates")==name.replace("'s shoulderplates"," shoulderplates"),(npc,label,n)
     valid+=1
   LuaRuntime().compile(f.read_text())
 assert (fixed,valid,reserved)==(12,87,2),(fixed,valid,reserved)
 print('PASS',fixed,'corrected exact item identity,',valid,'valid preserved offers,',reserved,'reserved incompatible offers; six previously omitted unchanged; all five NPCs')
if __name__=='__main__':main()

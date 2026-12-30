"""Exact ordinary cookie/watch Lua registrations only; immutable stock identities."""
import argparse,hashlib,re,xml.etree.ElementTree as ET,zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime
CASES={'Boozer':('cookie',2687,130,3598,5,6), 'Clyde':('cookie',2687,130,3598,2,7), 'Shiantis':('watch',2036,112,2906,20,31)}
def row(label,i,price):return f"shopModule:addBuyableItem({{'{label}'}}, {i}, {price}, 1,'{label}')"
def manifest(root):
 return {str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in root.rglob('*') if p.is_file()}
MOCK='''
function run(code)
 local rows,modules,events = {},0,{}
 local handler={addModule=function(self,m) modules=modules+1 end}
 for _,name in ipairs({"onCreatureAppear","onCreatureDisappear","onCreatureSay","onThink"}) do handler[name]=function(self,...) events[#events+1]=name end end
 local env={}
 env._G=env
 env.Angelion18={environment=function() return env end}
 env.KeywordHandler={new=function()return {}end}
 env.NpcHandler={new=function()return handler end}
 env.NpcSystem={parseParameters=function(n)assert(n==handler)end}
 env.ShopModule={new=function()return {addBuyableItem=function(self,keywords,id,price,subtype,label) rows[#rows+1]={keywords[1],id,price,subtype,label} end}end}
 env.FocusModule={new=function()return {}end}
 local outer=setmetatable({Angelion18=env.Angelion18},{__index=_G})
 assert(load(code,"@npc","t",outer))()
 assert(modules==2)
 env.onCreatureAppear(92);env.onCreatureDisappear(92);env.onCreatureSay(92,1,"hi");env.onThink()
 assert(#events==4 and events[1]=="onCreatureAppear" and events[2]=="onCreatureDisappear" and events[3]=="onCreatureSay" and events[4]=="onThink")
 return rows
end
'''
def get(src):
 lua=LuaRuntime();lua.execute(MOCK);res=lua.globals().run(src)
 return [list(r.values()) for r in res.values()]

def main():
 ap=argparse.ArgumentParser(description=__doc__)
 ap.add_argument('--repo',required=True,type=Path);ap.add_argument('--generated',required=True,type=Path);ap.add_argument('--baseline',type=Path);ap.add_argument('--require-reserve',action='store_true');a=ap.parse_args()
 root=a.generated/'data';xml=ET.parse(a.repo/'data/items/items.xml').getroot()
 def ident(doc,i):
  e=doc.find(f"./item[@id='{i}']");return (e.get('name'),e.find("attribute[@key='weight']").get('value'))
 assert ident(xml,3598)==('cookie','10') and ident(xml,130)==('exploding cookie','10')
 assert ident(xml,2906)==('watch','50') and ident(xml,112)==('magical watch','50')
 mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(root/'angelion/items.lua').read_text())}
 assert mapping[2687]==130 and mapping[2036]==112
 with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
  old=ET.fromstring(z.read('data/items/items.xml'))
  assert ident(old,2687)==ident(xml,3598) and ident(old,2036)==ident(xml,2906)
  for name,(label,donor,wrong,actual,price,nrows) in CASES.items():
   path=f'npc/scripts/angelion/{name}.lua';src=z.read(f'data/npc/scripts/{name}.lua').decode('utf-8-sig')
   assert src.count(row(label,donor,price))==1
   candidate=(root/path).read_text()
   assert candidate.count(row(label,actual,price))==1 and row(label,wrong,price) not in candidate
   rows=get(candidate)
   assert len(rows)==nrows and rows.count([label,actual,price,1,label])==1
   assert [label,wrong,price,1,label] not in rows
   # Reverse only exact corrected row, compare mocked registration preserving all other offers.
   baseline=candidate.replace(row(label,actual,price),row(label,wrong,price),1)
   prior=get(baseline);expected=[v[:] for v in prior]
   expected[expected.index([label,wrong,price,1,label])]=[label,actual,price,1,label]
   assert rows==expected
   if a.baseline:
    before=(a.baseline/'data'/path).read_text()
    assert before==baseline and rows==expected
 assert sum(x[-1] for x in CASES.values())==44
 if a.baseline:
  before,after=manifest(a.baseline/'data'),manifest(root)
  assert len(before)==len(after)==1397 and before.keys()==after.keys()
  assert {k for k in before if before[k]!=after[k]}=={f'npc/scripts/angelion/{n}.lua' for n in CASES}
  assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
  if a.require_reserve or (a.baseline/'reserve').is_dir():
   assert (a.baseline/'reserve').is_dir() and (a.generated/'reserve').is_dir()
   assert manifest(a.baseline/'reserve')==manifest(a.generated/'reserve')
  else:assert not a.require_reserve;print('Reserve comparison pending: baseline reserve absent')
 else:assert not a.require_reserve
 print('PASS three exact donor Lua offers, 44 registration rows, ordinary catalog identity and no global mapping change')
if __name__=='__main__':main()

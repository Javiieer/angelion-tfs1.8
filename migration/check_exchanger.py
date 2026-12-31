"""Read-only actual donor/candidate callback mock; no runtime authority."""
from pathlib import Path
import argparse,hashlib,json,re,zipfile,xml.etree.ElementTree as ET
from lupa.lua55 import LuaRuntime
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--repo',required=True,type=Path);ap.add_argument('--generated',required=True,type=Path)
ap.add_argument('--baseline',type=Path);ap.add_argument('--require-reserve',action='store_true');a=ap.parse_args()
repo=a.repo;profile=a.generated/'data';rel='npc/scripts/angelion/Exchanger.lua'
candidate=(profile/rel).read_text()
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(candidate.encode())=='1978dceb00d43bdc44ded21e25ab149f5bffc77062ea5c30664c16c651434823'
legacy=None
if a.baseline:
 legacy=(a.baseline/'data'/rel).read_text()
 assert sha(legacy.encode())=='2e8160cbec172b354cc7e8bb92c484ece6ef0b8e94d996d96417e18639520699'
 def man(p):return {str(f.relative_to(p)):sha(f.read_bytes()) for f in p.rglob('*') if f.is_file()}
 x,y=man(a.baseline/'data'),man(profile)
 assert x.keys()==y.keys() and len(x)==1397 and {k for k in x if x[k]!=y[k]}=={rel}
 assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 if a.require_reserve or (a.baseline/'reserve').is_dir():
  assert (a.baseline/'reserve').is_dir() and (a.generated/'reserve').is_dir() and man(a.baseline/'reserve')==man(a.generated/'reserve')
else:assert not a.require_reserve
mapping={int(k):int(v)for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(profile/'angelion/items.lua').read_text())}
expected={2475:3369,5885:5885,2392:3280,5904:5904,2195:3079,5891:5891,2498:3392,5884:4853}
assert all(mapping[k]==v for k,v in expected.items())
with zipfile.ZipFile(repo/'artifacts/datapack-original.zip') as z:
 old=z.read('data/npc/scripts/Exchanger.lua');assert sha(old)=='31ed97aa9f62c5af63ab0c0c0c589ed86f30d2b00f145a459059d7f154542171'
 donor=ET.fromstring(z.read('data/items/items.xml'))
 source=old.decode('cp1252').replace('\r','')
 for token in ("msgcontains(msg, 'warrior\\'s sweat')",'getPlayerItemCount(cid,2475) >= 4','getPlayerItemCount(cid,2392) >= 3','getPlayerItemCount(cid,2195) >= 1','getPlayerItemCount(cid,2498) >= 2','doPlayerAddItem(cid,5885,1)','doPlayerAddItem(cid,5904,1)','doPlayerAddItem(cid,5891,1)','doPlayerAddItem(cid,5884,1)'):
  assert token in source,token
cat=ET.parse(repo/'data/items/items.xml').getroot()
def item(d,i):return d.find(f"./item[@id='{i}']")
for oldid,new in expected.items():
 if oldid!=5884:assert item(donor,oldid).get('name')==item(cat,new).get('name')
assert item(donor,5884).get('name')==item(cat,5884).get('name')=='spirit container' and item(cat,4853).get('name')=='ectoplasm container'
assert item(donor,5884).find("attribute[@key='description']").get('value').rstrip('.')==item(cat,5884).find("attribute[@key='description']").get('value').rstrip('.')
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
function build(code,ids)
 local env={};env._G=env
 local pset,focus,callbacks,speech={},{},{},{}
 local checked,calls=0,0
 local handler={}
 function handler:isFocused(cid)return focus[cid]==true end
 function handler:setCallback(key,fn)callbacks[key]=fn end
 function handler:addModule(_)end
 local P={}
 function P:isPlayer()return true end
 function P:getItemCount(i)return self.items[i] or 0 end
 function P:exchangeItemsExact(a,n,b,m)
  assert(m==1);calls=calls+1
  if self.fail or self:getItemCount(a)<n then return false,1 end
  self.items[a]=self:getItemCount(a)-n;self.items[b]=self:getItemCount(b)+m;return true,0
 end
 env.Angelion18={environment=function()return env end,client=function(i)return assert(ids[i])end}
 env.KeywordHandler={new=function()return {}end};env.NpcHandler={new=function()return handler end}
 env.NpcSystem={parseParameters=function(_)end};env.FocusModule={new=function()return {}end}
 env.CALLBACK_MESSAGE_DEFAULT=1;env.CALLBACK_GREET=2;env.CALLBACK_ONRELEASEFOCUS=3
 env.Player=function(cid)return pset[cid]end;env.TRUE=true
 env.msgcontains=function(message,keyword)
  message,keyword=message:lower(),keyword:lower()
  if message==keyword then return true end
  return message:find(keyword,1,true) and not message:find('(%w+)'..keyword)
 end
 env.selfSay=function(msg,cid)speech[#speech+1]={msg,cid}end
 env.getPlayerItemCount=function(cid,i)return pset[cid]:getItemCount(ids[i])end
 env.doPlayerRemoveItem=function(cid,i,n)local p=pset[cid];i=ids[i];if p:getItemCount(i)<n then return false end;p.items[i]=p:getItemCount(i)-n;return true end
 env.doPlayerAddItem=function(cid,i,n)local p=pset[cid];i=ids[i];p.items[i]=p:getItemCount(i)+n;return true end
 setmetatable(env,{__index=_G}); assert(load(code,'@candidate','t',env))()
 local function init(cid,items)pset[cid]=setmetatable({items=items,fail=false},{__index=P});focus[cid]=true;assert(callbacks[2](cid));return pset[cid]end
 local function say(cid,txt,needle)
  speech={};local out=callbacks[1](cid,4,txt)
  if needle then assert(#speech==1 and speech[1][2]==cid and speech[1][1]:find(needle,1,true),txt)
  else assert(#speech==0,txt) end
  checked=checked+1;return out
 end
 local function state(p,a,n,b,m)assert(p:getItemCount(a)==n and p:getItemCount(b)==m and p:getItemCount(4853)==0);checked=checked+1 end
 return {init=init,say=say,state=state,focus=focus,callbacks=callbacks,stats=function()return checked,calls end,direct=function(cid,msg)speech={};callbacks[1](cid,4,msg);return speech end}
end
function suite(code,ids)
 local m=build(code,ids)
 local cases={{"warrior's sweat",3369,4,5885,'4 warrior helmets'}, {'magic sulphur',3280,3,5904,'3 fire swords'}, {'enchanted chicken wing',3079,1,5891,'boots of haste'}, {'fighting spirit',3392,2,5884,'2 Royal Helmets'}}
 for _,r in ipairs(cases) do
  local k,a,n,b,prompt=table.unpack(r)
  local p=m.init(1,{[a]=n})
  m.say(1,k,prompt);m.say(1,'no','So Leave');m.say(1,'yes');m.state(p,a,n,b,0)
  m.say(1,k,prompt);m.say(1,' YES ','Here you are.');m.state(p,a,0,b,1);m.say(1,'yes');m.state(p,a,0,b,1)
  p=m.init(1,{[a]=n});m.say(1,k,prompt);m.say(1,'yes please');m.say(1,'yes');m.state(p,a,n,b,0)
  m.say(1,k,prompt);m.say(1,'offer','warrior sweat');m.say(1,'yes');m.state(p,a,n,b,0)
  m.say(1,k,prompt);m.callbacks[3](1);m.focus[1]=false;m.focus[1]=true;m.callbacks[2](1);m.say(1,'yes');m.state(p,a,n,b,0)
  m.say(1,k,prompt);m.focus[1]=false;assert(m.say(1,'yes')==false);m.focus[1]=true;m.say(1,'yes');m.state(p,a,n,b,0)
  p=m.init(1,{[a]=n-1});m.say(1,k,'Come back when you have them.');m.say(1,'yes');m.state(p,a,n-1,b,0)
  p=m.init(1,{[a]=n});p.fail=true;m.say(1,k,prompt);m.say(1,'yes','You do not have enough room or capacity.');m.state(p,a,n,b,0);m.say(1,'yes');m.state(p,a,n,b,0)
  p=m.init(1,{[a]=n});m.say(1,k,prompt);p.items[a]=n-1;m.say(1,'yes','You do not have the required items.');m.state(p,a,n-1,b,0)
  p=m.init(1,{[a]=n});local q=m.init(2,{[a]=n});m.say(1,k,prompt);m.say(2,'yes');m.state(q,a,n,b,0);m.say(2,k,prompt);m.say(1,'yes','Here you are.');m.state(p,a,0,b,1);m.say(2,'yes','Here you are.');m.state(q,a,0,b,1)
 end
 -- Superseding one offer must never accept an earlier offer.
 local p=m.init(1,{[3079]=1,[3392]=2});m.say(1,'enchanted chicken wing','boots of haste');m.say(1,'fighting spirit','2 Royal Helmets');m.say(1,'yes','Here you are.');m.state(p,3079,1,5891,0);m.state(p,3392,0,5884,1)
 return m.stats()
end
function defects(code,ids)
 local m=build(code,ids)
 local p=m.init(1,{[3079]=1});m.direct(1,'enchanted chicken wing');m.direct(1,'no');m.direct(1,'yes')
 assert(p:getItemCount(3079)==0 and p:getItemCount(5891)==1)
 p=m.init(1,{[3369]=1});local sp=m.direct(1,"warrior's sweat");assert(sp[1][1]:find('Did you bring me 4 warrior helmets?',1,true))
 p=m.init(1,{[3280]=1});sp=m.direct(1,'magic sulphur');assert(sp[1][1]:find('Did you bring me 3 fire swords?',1,true))
 local q=m.init(2,{[3079]=1});p=m.init(1,{[3079]=1});m.direct(1,'enchanted chicken wing');m.direct(2,'yes');assert(q:getItemCount(5891)==1 and p:getItemCount(3079)==1)
 return 4
end
''')
ids=lua.table_from(expected)
baseline=lua.globals().defects(legacy,ids) if legacy is not None else None
controls,calls=lua.globals().suite(candidate,ids)
assert (baseline is None or baseline==4) and controls==177 and calls==17
print(json.dumps({'baseline_source_defects':baseline,'candidate_source_controls':controls,'exact_exchange_calls':calls,'candidate_sha':sha(candidate.encode()),'donor_sha':sha(old),'ids':expected,'scope':'actual Lua callback mock and original donor mapping only; no native claim'},indent=2))

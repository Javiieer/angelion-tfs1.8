"""Focused Exchanger fighting-spirit source and callback regression, no native claims."""
import argparse,hashlib,re,xml.etree.ElementTree as ET,zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--repo',required=True,type=Path);ap.add_argument('--generated',required=True,type=Path);ap.add_argument('--baseline',type=Path);ap.add_argument('--require-reserve',action='store_true');a=ap.parse_args()
R=a.generated/'data';REL='npc/scripts/angelion/Exchanger.lua'
SHA='2e8160cbec172b354cc7e8bb92c484ece6ef0b8e94d996d96417e18639520699'
candidate=(R/REL).read_text()
assert hashlib.sha256(candidate.encode()).hexdigest()==SHA
mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(R/'angelion/items.lua').read_text())}
assert mapping[2498]==3392 and mapping[5884]==4853
assert 'player:exchangeItemsExact(helmets, 2, 5884, 1)' in candidate
assert 'doPlayerAddItem(cid,5884,1)' not in candidate
assert 'local fightingSpiritPending = {}' in candidate
with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
 donor=ET.fromstring(z.read('data/items/items.xml'));old=z.read('data/npc/scripts/Exchanger.lua')
 assert hashlib.sha256(old).hexdigest()=='31ed97aa9f62c5af63ab0c0c0c589ed86f30d2b00f145a459059d7f154542171'
cat=ET.parse(a.repo/'data/items/items.xml').getroot()
def item(doc,i):return doc.find(f"./item[@id='{i}']")
assert item(donor,2498).get('name')==item(cat,3392).get('name')=='royal helmet'
assert item(donor,5884).get('name')==item(cat,5884).get('name')=='spirit container'
assert item(cat,4853).get('name')=='ectoplasm container'
assert item(donor,5884).find("attribute[@key='description']").get('value').rstrip('.')==item(cat,5884).find("attribute[@key='description']").get('value').rstrip('.')
if a.baseline:
 before=(a.baseline/'data'/REL).read_text()
 mark="\t\tif msgcontains(msg, 'offer') then";end="\t\telseif msgcontains(msg, 'fighting spirit') then"
 assert before[before.index(mark):before.index(end)]==candidate[candidate.index(mark):candidate.index(end)]
 tail="        elseif msgcontains(msg, 'no') and (talk_state >= 1 and talk_state <= 5) then"
 hook='npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)'
 assert before[before.index(tail):before.index(hook)]==candidate[candidate.index(tail):candidate.index('npcHandler:setCallback(CALLBACK_GREET')]
 assert before[before.index(hook):]==candidate[candidate.index(hook):]
 def man(p):return {str(f.relative_to(p)):hashlib.sha256(f.read_bytes()).hexdigest() for f in p.rglob('*') if f.is_file()}
 x,y=man(a.baseline/'data'),man(R)
 assert x.keys()==y.keys() and len(x)==1397 and {k for k in x if x[k]!=y[k]}=={REL}
 assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 if a.require_reserve or (a.baseline/'reserve').is_dir():
  assert (a.baseline/'reserve').is_dir() and (a.generated/'reserve').is_dir()
  assert man(a.baseline/'reserve')==man(a.generated/'reserve')
 else:print('Reserve comparison pending: baseline reserve absent')
else:assert not a.require_reserve
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
function check(code,ids)
 local env={}; env._G=env
 local pset,focus,callbacks,speech={},{},{},{}
 local calls=0
 local handler={}
 function handler:isFocused(cid)return focus[cid]==true end
 function handler:setCallback(key,fn)callbacks[key]=fn end
 function handler:addModule(_)end
 local PlayerProto={}
 function PlayerProto:isPlayer()return true end
 function PlayerProto:getItemCount(i)return self.items[i] or 0 end
 function PlayerProto:exchangeItemsExact(a,n,b,m)
  assert(a==3392 and n==2 and b==5884 and m==1)
  calls=calls+1
  if self.fail or self:getItemCount(a)<n then return false,1 end
  self.items[a]=self:getItemCount(a)-n;self.items[b]=self:getItemCount(b)+m;return true,0
 end
 env.Angelion18={environment=function()return env end,client=function(i)return assert(ids[i])end}
 env.KeywordHandler={new=function()return {}end}
 env.NpcHandler={new=function()return handler end}
 env.NpcSystem={parseParameters=function(_)end}
 env.FocusModule={new=function()return {}end}
 env.CALLBACK_MESSAGE_DEFAULT=1;env.CALLBACK_GREET=2;env.CALLBACK_ONRELEASEFOCUS=3
 env.Player=function(cid)return pset[cid]end
 env.TRUE=true
 env.msgcontains=function(message,keyword)
  if message==nil or keyword==nil then return false end
  message,keyword=message:lower(),keyword:lower()
  if message==keyword then return true end
  return message:find(keyword) and not message:find('(%w+)'..keyword)
 end
 env.selfSay=function(msg,cid)speech[#speech+1]={msg,cid}end
 env.getPlayerItemCount=function(cid,i)return pset[cid]:getItemCount(ids[i])end
 env.doPlayerRemoveItem=function(cid,i,n)local p=pset[cid];i=ids[i];if p:getItemCount(i)<n then return false end;p.items[i]=p:getItemCount(i)-n;return true end
 env.doPlayerAddItem=function(cid,i,n)local p=pset[cid];i=ids[i];p.items[i]=p:getItemCount(i)+n;return true end
 setmetatable(env,{__index=_G})
 assert(load(code,"@candidate","t",env))()
 local checked=0
 local function init(cid,n)
  pset[cid]=setmetatable({items={[3392]=n},fail=false},{__index=PlayerProto});focus[cid]=true;assert(callbacks[2](cid));return pset[cid]
 end
 local function say(cid,text,needle)
  speech={};local out=callbacks[1](cid,4,text)
  if needle then assert(#speech==1 and speech[1][2]==cid and speech[1][1]:find(needle,1,true),text)
  else assert(#speech==0,text)end
  checked=checked+1;return out
 end
 local function state(p,h,r)
  assert(p:getItemCount(3392)==h and p:getItemCount(5884)==r and p:getItemCount(4853)==0);checked=checked+1
 end
 local function prompt(cid) say(cid,"fighting spirit","Did you bring me the 2 Royal Helmets?")end
 local function yes(cid)say(cid,"yes","Here you are.")end
 local p=init(1,2);prompt(1);yes(1);state(p,0,1);say(1,"yes");state(p,0,1)
 p=init(1,1);say(1,"fighting spirit","Come back when you have them.");say(1,"yes");state(p,1,0)
 p=init(1,0);say(1,"fighting spirit","Come back when you have them.");say(1,"yes");state(p,0,0)
 p=init(1,2);prompt(1);say(1,"no","So Leave, LEAVE ME NOW!");say(1,"yes");state(p,2,0);prompt(1);yes(1);state(p,0,1)
 p=init(1,2);say(1,"yes");state(p,2,0)
 p=init(1,4);prompt(1);yes(1);state(p,2,1);say(1,"yes");prompt(1);yes(1);state(p,0,2)
 p=init(1,2);prompt(1);say(1,"offer","fighting spirit");say(1,"yes");state(p,2,0)
 p=init(1,2);prompt(1);say(1,"yes please");say(1,"yes");state(p,2,0)
 p=init(1,2);prompt(1);assert(callbacks[3](1));focus[1]=false;focus[1]=true;assert(callbacks[2](1));say(1,"yes");state(p,2,0)
 p=init(1,2);prompt(1);focus[1]=false;assert(say(1,"yes")==false);focus[1]=true;say(1,"yes");state(p,2,0)
 local q=init(2,2);p=init(1,2);prompt(1);say(2,"yes");state(q,2,0);prompt(2);yes(1);state(p,0,1);yes(2);state(q,0,1)
 p=init(1,2);p.fail=true;prompt(1);local before=calls;say(1,"yes","You do not have enough room or capacity.");assert(calls==before+1);state(p,2,0);say(1,"yes");state(p,2,0)
 p=init(1,2);prompt(1);p.items[3392]=1;before=calls;say(1,"yes","You do not have the required items.");assert(calls==before);state(p,1,0)
 p=init(1,2);prompt(1);say(1," YES ","Here you are.");state(p,0,1)
 -- Ordinary non-spirit exchanges remain delegated to original donor branches.
 for _,r in ipairs({{"warrior's sweat",2475,4,5885,"4 warrior helmets"},{"magic sulphur",2392,3,5904,"3 fire swords"},{"enchanted chicken wing",2195,1,5891,"boots of haste"}}) do
  p=init(1,0);p.items[ids[r[2]]]=r[3]
  say(1,r[1],r[5]);yes(1);assert(p:getItemCount(ids[r[2]])==0 and p:getItemCount(ids[r[4]])==1);state(p,0,0)
 end
 return checked,calls
end
''')
ids=lua.table_from({i:mapping[i] for i in (2498,5884,2475,5885,2392,5904,2195,5891)})
result=lua.globals().check(candidate,ids);assert result==(70,8),result
print('PASS 70 focused Lua callback controls, 8 exact exchange API calls, ordinary siblings unchanged; no native claim')

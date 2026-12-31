from pathlib import Path
import hashlib,json,zipfile,re,xml.etree.ElementTree as ET
from lupa.lua55 import LuaRuntime
import argparse
ap=argparse.ArgumentParser(description="Deterministic Lubo dialog/shop routing regression against generated Lua")
ap.add_argument('--repo',type=Path,required=True)
ap.add_argument('--generated',type=Path,required=True)
ap.add_argument('--baseline',type=Path)
args=ap.parse_args();R=args.repo;profile=args.generated/'data'
sha=lambda b:hashlib.sha256(b).hexdigest()
rel='npc/scripts/angelion/Lubo.lua'
candidate=(profile/rel).read_text();assert sha(candidate.encode())=='4411806ade1a030e5e5f02b9c3f0275df1ae65741204166ee5290f21d975f1b0'
base=None
if args.baseline:
 base=(args.baseline/'data'/rel).read_text()
 assert sha(base.encode())=='c9f5b4d039bf208cef56378c60a0ae3770ee855759c4b084bab54aeac2be2508'
with zipfile.ZipFile(R/'artifacts/datapack-original.zip') as z:
 donor=z.read('data/npc/scripts/Lubo.lua')
 assert b'addonStatus = 12000' in donor and b'[1] = {5878, 100}' in donor and b'_time = 2 * 3600' in donor and b'types = {128, 136}' in donor
 donor_item=ET.fromstring(z.read('data/items/items.xml')).find("./item[@id='5878']")
assert donor_item.get('name')==ET.parse(R/'data/items/items.xml').getroot().find("./item[@id='5878']").get('name')=='minotaur leather'
assert re.search(r'\[5878\]\s*=\s*5878', (profile/'angelion/items.lua').read_text())
assert 'local remaining=player:getStorageValue(key)-os.time()' in (profile/'angelion/legacy.lua').read_text()
assert 'player:setStorageValue(key,os.time()+duration)' in (profile/'angelion/legacy.lua').read_text()
msg=(R/'data/npc/lib/npc.lua').read_text()
native=msg[msg.index('function msgcontains('):msg.index('local npcShopExhaust =')]
shop=(R/'data/npc/lib/npcsystem/modules.lua').read_text()
matcher=shop[shop.index('    local function normalizeShopPhrase(s)'):shop.index('    function ShopModule:addSpeechTradeKeyword')]
handler=(R/'data/npc/lib/npcsystem/npchandler.lua').read_text()
assert handler.index('self:getCallback(CALLBACK_CREATURE_SAY)')<handler.index('self.keywordHandler:processMessage(cid, msg)')
stub=r"""
function build(code,matcher,shopmatcher)
 local env={};env._G=env;setmetatable(env,{__index=_G})
 local players,focus,callbacks,log={},{},{},{}
 local now=1700000000
 local calls=0
 local handler={talkStart={},isInRange=function()return true end,isFocused=function(_,cid)return focus[cid]==true end,setCallback=function(_,k,f)callbacks[k]=f end,addModule=function()end}
 env.Angelion18={environment=function()return env end,client=function(i)assert(i==5878);return i end}
 env.KeywordHandler={new=function()return{reset=function()end}end};env.NpcHandler={new=function()return handler end};env.NpcSystem={parseParameters=function()end};env.FocusModule={new=function()return{}end}
 env.CALLBACK_CREATURE_SAY=2;env.CALLBACK_MESSAGE_DEFAULT=1;env.CALLBACK_ONADDFOCUS=18;env.CALLBACK_ONRELEASEFOCUS=19;env.CONST_ME_MAGIC_GREEN=1
 local P={}
 function P:isPlayer()return true end
 function P:getStorageValue(k)return self.storage[k] or -1 end
 function P:setStorageValue(k,v)self.storage[k]=v;return true end
 function P:getItemCount(i)assert(i==5878);return self.qty end
 function P:removeItem(i,n)
  assert(i==5878 and n==100);calls=calls+1
  if self.fail then self.qty=self.qty-(self.partial or 0);return false end
  if self.qty<n then return false end;self.qty=self.qty-n;return true
 end
 function P:addItemExact(i,n)assert(i==5878);self.qty=self.qty+n;return true end
 env.Player=function(cid)return players[cid]end
 env.getCreatureStorage=function(cid,k)return players[cid]:getStorageValue(k)end
 env.doCreatureSetStorage=function(cid,k,v)return players[cid]:setStorageValue(k,v)end
 env.getPlayerItemCount=function(cid,i)return players[cid]:getItemCount(i)end
 env.doPlayerRemoveItem=function(cid,i,n)return players[cid]:removeItem(i,n)end
 env.doPlayerAddOutfit=function(cid,t,a)assert((t==128 or t==136) and a==1);players[cid].looks[t]=a;return true end
 env.doSendMagicEffect=function()end;env.getCreaturePosition=function()return {x=1,y=1,z=7}end
 env.exhaustion={get=function(cid,k)local left=players[cid]:getStorageValue(k)-now;return left>=0 and left or false end,set=function(cid,k,n)assert(k==12001 and n==7200);players[cid]:setStorageValue(k,now+n);return true end}
 env.selfSay=function(m,cid)log[#log+1]={m,cid}end
 env.shop_npcuid={};env.getNpcCid=function()return 101 end
 env.ShopModule={}
 assert(load(shopmatcher,'@native_shop_matcher','t',env))()
 local keys={'buy','backpack',bareAllowed=true,aliases={},bareAliases={}}
 assert(load(matcher,'@native_matcher','t',env))();assert(load(code,'@lubo','t',env))()
 local function add(cid,stage,qty)
  local p=setmetatable({storage={[12000]=stage},qty=qty,looks={}},{__index=P});players[cid]=p;focus[cid]=true;if callbacks[18]then callbacks[18](cid)end;return p
 end
 local function say(cid,msg,needle)
  log={};local out
  if not callbacks[2] or callbacks[2](cid,4,msg) then
   if env.ShopModule.tradeMessageMatcher(keys,msg) then env.shop_npcuid[cid]=101;env.selfSay('Do you want to buy 1 backpack for 25 gold coins?',cid)
   elseif msg=='no' and env.shop_npcuid[cid]==101 then env.shop_npcuid[cid]=0;env.selfSay('Then not.',cid)
   elseif msg=='yes' and env.shop_npcuid[cid]==101 then env.shop_npcuid[cid]=0;env.selfSay('You do not have enough money.',cid)
   else out=callbacks[1](cid,4,msg) end
  end
  if needle then assert(#log==1 and log[1][2]==cid and log[1][1]:find(needle,1,true),msg) else assert(#log==0,msg) end
  return out
 end
 local function refocus(cid)focus[cid]=false;if callbacks[19]then callbacks[19](cid)end;focus[cid]=true;if callbacks[18]then callbacks[18](cid)end end
 return {add=add,say=say,refocus=refocus,advance=function(n)now=now+n end,calls=function()return calls end,now=function()return now end}
end
function defects(code,matcher,shopmatcher)
 local m=build(code,matcher,shopmatcher)
 local p=m.add(1,1,200);m.say(1,'backpack','25 gold coins');m.say(1,'no','Then not.');assert(p.qty==200 and p.storage[12000]==1);m.say(1,'backpack addon','100 pieces');m.say(1,'no');m.say(1,'yes','need a while')
 assert(p.qty==100 and p.storage[12000]==2 and p.storage[12001]==m.now()+7200)
 p=m.add(1,1,100);m.say(1,'backpack addon','100 pieces');m.refocus(1);m.say(1,'yes','need a while');assert(p.qty==0 and p.storage[12000]==2)
 p=m.add(1,1,100);m.say(1,'backpack addon','100 pieces');m.say(1,'yesterday','need a while');assert(p.qty==0 and p.storage[12000]==2)
 p=m.add(1,1,100);p.fail=true;p.partial=20;m.say(1,'backpack addon','100 pieces');m.say(1,'yes','need a while');assert(p.qty==80 and p.storage[12000]==2)
 return 5
end
function tests(code,matcher,shopmatcher)
 local m=build(code,matcher,shopmatcher)
 local checked=0
 local function state(p,s,q,wait)assert(p.storage[12000]==s and p.qty==q and p:getStorageValue(12001)==wait);checked=checked+1 end
 local p=m.add(1,-1,100);m.say(1,'addon','rare minotaur leather');m.say(1,'minotaur leather','willing');m.say(1,'yesterday');m.say(1,'yes');state(p,-1,100,-1)
 m.say(1,'addon','rare minotaur leather');m.say(1,'minotaur leather','willing');m.say(1,' YES ','100 pieces');state(p,1,100,-1)
 m.say(1,'buy backpack','25 gold coins');m.say(1,'no','Then not.');state(p,1,100,-1)
 m.say(1,'backpack','100 pieces');m.say(1,'no');m.say(1,'yes');state(p,1,100,-1)
 m.say(1,'backpack','100 pieces');m.say(1,'yesterday');m.say(1,'yes');state(p,1,100,-1)
 m.say(1,'backpack','100 pieces');m.refocus(1);m.say(1,'yes');state(p,1,100,-1)
 local q=m.add(2,1,100);m.say(1,'backpack','100 pieces');m.say(2,'yes');state(q,1,100,-1)
 p.fail=true;p.partial=20;m.say(1,'yes','required items');state(p,1,100,-1)
 m.say(1,'yes');state(p,1,100,-1)
 p.fail=false;m.say(1,'backpack','100 pieces');m.say(1,'yes','need a while');local timer=m.now()+7200;state(p,2,0,timer)
 m.say(1,'yes');m.say(1,'backpack','25 gold coins');m.say(1,'no','Then not.');state(p,2,0,timer)
 m.say(1,'addon','Come back later');state(p,2,0,timer)
 m.advance(7200);m.say(1,'addon','Come back later');state(p,2,0,timer)
 m.advance(1);m.say(1,'addon','backpack is finished');state(p,3,0,timer);assert(p.looks[128]==1 and p.looks[136]==1)
 m.say(1,'addon');state(p,3,0,timer)
 q.qty=99;m.say(2,'backpack','100 pieces');m.say(2,'yes','required items');state(q,1,99,-1)
 q.qty=100;m.say(2,'backpack','100 pieces');m.say(2,'yes','need a while');state(q,2,0,m.now()+7200)
 return checked,m.calls()
end
"""
l=LuaRuntime(unpack_returned_tuples=True);l.execute(stub)
bad=l.globals().defects(base,native,matcher) if base else None;checks,calls=l.globals().tests(candidate,native,matcher)
assert (bad==5 if base else bad is None) and checks==17 and calls==3
proof={'baseline_defects':bad,'candidate_controls':checks,'remove_calls':calls,'native_matcher_sha':sha(native.encode()),'native_shop_matcher_sha':sha(matcher.encode()),'order':'actual extracted shop matcher before default callback; callback predispatch first; shop reply state modeled','base_sha':sha(base.encode()) if base else None,'candidate_sha':sha(candidate.encode()),'donor_sha':sha(donor),'original_identity':{'legacy':5878,'native':5878,'count':100,'stage':12000,'deadline':12001,'delay_seconds':7200,'looks':[128,136],'addon':1},'scope':'Actual callbacks in deterministic mock. Two-hour expiry/outfit in mock only, never claim native. Current prior native proof not found; no current README row or commit named Lubo, old V215 file inventory only. Root-native stage1 only.'}
print(json.dumps(proof,indent=2))

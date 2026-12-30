"""Stock NPC shop physical weight regression; executes actual Lua helper with isolated inventory mocks."""
import argparse,hashlib,pathlib
from lupa.lua55 import LuaRuntime
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--repo',required=True,type=pathlib.Path)
ap.add_argument('--candidate-file',type=pathlib.Path,help='Optional isolated file; default tracked data/npc/lib/npc.lua')
ap.add_argument('--baseline-file',type=pathlib.Path)
ap.add_argument('--generated',type=pathlib.Path);ap.add_argument('--baseline-generated',type=pathlib.Path);ap.add_argument('--require-reserve',action='store_true')
a=ap.parse_args()
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
candidate=(a.candidate_file or a.repo/'data/npc/lib/npc.lua').read_text()
old='\treturn weight + (itemType:getWeight(subType > 0 and subType or 1) * amount)\n'
new='\t-- Non-stackable subtype is fluid content or charges, not physical quantity.\n\treturn weight + (itemType:getWeight(1) * amount)\n'
assert candidate.count(new)==1 and old not in candidate
assert hashlib.sha256(candidate.encode()).hexdigest()=='4c2dbc1b59e6d34ac26fcbe485c6b98b183c9ebb82f2898048f1f132f46e6c79'
src=candidate.replace(new,old,1)
assert hashlib.sha256(src.encode()).hexdigest()=='e9f892703ece53965ff547d397f32005c758357035302505f444b24604339978'
if a.baseline_file:assert a.baseline_file.read_bytes()==src.encode()
for rel,digest in {'src/item.cpp':'f57a8834587be9c8b32bbcf97213eed47e4dd2ff931324d29b27854ac4cbc639',
 'src/item.h':'912e0b476dd903ab6702b8ae2e84593e470e072430405461a3adfd3ffdcb5466',
 'src/luaitemtype.cpp':'748ac61059e82d40186d8273863ebd87a330d05399f9f004707abcf392162a39',
 'src/container.cpp':'a27dbe3cd6c5352d250efbeb6852605204c140889bb6a5c3e6cf700d01d7bea3'}.items():assert sha(a.repo/rel)==digest
assert callable(LuaRuntime().eval('load')(candidate))
if a.generated or a.baseline_generated:
 assert a.generated and a.baseline_generated
 def man(p):return {str(f.relative_to(p)):sha(f) for f in p.rglob('*') if f.is_file()}
 before=man(a.baseline_generated/'data');after=man(a.generated/'data')
 assert len(before)==len(after)==1397 and before==after
 assert 'npc/lib/npc.lua' not in after
 assert (a.baseline_generated/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
 if a.require_reserve or (a.baseline_generated/'reserve').is_dir():
  assert (a.baseline_generated/'reserve').is_dir() and (a.generated/'reserve').is_dir()
  assert man(a.baseline_generated/'reserve')==man(a.generated/'reserve')
 else:print('Reserve comparison pending: recovered baseline reserve absent')
else:assert not a.require_reserve
def get(text,name,local=False):
 sig=('local function ' if local else 'function ')+name+'(';i=text.index(sig);j=text.index('\nend',i)+4;return text[i:j]
prefix=r'''
FREE,ADDED,CREATED,REMOVED,FAIL_AT,FAIL_CHILD=0,0,0,0,0,false
RETURNVALUE_NOERROR=0;RETURNVALUE_NOTENOUGHCAPACITY=1;ITEM_BACKPACK=2854
defs={[2854]={1800,false,20},[3031]={10,true,0},[3277]={2000,true,0},[3465]={5250,false,0},[2874]={180,false,0},[3083]={380,false,0},[3359]={8000,false,0}}
live={};made={};weights={}
function ItemType(id)
 local d=defs[id]
 if not d then return {getId=function()return 0 end,getName=function()return "" end}end
 return {getId=function()return id end,getName=function()return "item" end,isStackable=function()return d[2] end,getStackSize=function()return 100 end,getCapacity=function()return d[3] end,
 getWeight=function(self,n) weights[#weights+1]={id,n};return d[1]*math.max(1,n or 1)end}
end
local function physical(item)
 local d=defs[item.id];local w=d[1]*(d[2] and item.count or 1)
 for _,v in ipairs(item.children)do w=w+physical(v)end
 return w
end
local function make(id,count)
 local d=defs[id];assert(d)
 local item={id=id,count=count,children={},held=false,removed=false}
 made[#made+1]=item;CREATED=CREATED+1
 function item:addItem(i,n)if FAIL_CHILD then return nil end;local child=make(i,n);self.children[#self.children+1]=child;return child end
 function item:remove()
  if self.removed then return end;self.removed=true;REMOVED=REMOVED+1
  if self.held then FREE=FREE+physical(self);self.held=false end
  for _,c in ipairs(self.children)do c:remove()end
 end
 return item
end
Game={createItem=make}
function Player(id)
 return {getFreeCapacity=function()return FREE end,addItemEx=function(self,item,drop)
  assert(drop==false);ADDED=ADDED+1
  if FAIL_AT==ADDED then return 2 end
  local w=physical(item);if w>FREE then return RETURNVALUE_NOTENOUGHCAPACITY end
  FREE=FREE-w;item.held=true;live[#live+1]=item;return RETURNVALUE_NOERROR
 end}
end
function reset(f,fail,child) FREE=f;ADDED=0;CREATED=0;REMOVED=0;FAIL_AT=fail or 0;FAIL_CHILD=child or false;made={};live={};weights={}end
function metrics()
 local held,children,liveWeight=0,0,0
 for _,i in ipairs(live)do if i.held and not i.removed then held=held+1;liveWeight=liveWeight+physical(i);children=children+#i.children end end
 return FREE,ADDED,CREATED,REMOVED,held,children,liveWeight
end
'''
def vm(code):
 lua=LuaRuntime(unpack_returned_tuples=True);lua.execute(prefix)
 lua.execute(get(code,'getNpcShopItemWeight',True)+'\n'+get(code,'rollbackCreatedShopItems',True)+'\n'+get(code,'doNpcSellItem')+'\nfunction weigh(id,n,s,b,bid)return getNpcShopItemWeight(ItemType(id),n,s,b,bid)end')
 return lua.globals()
a=vm(src);b=vm(candidate);checks=0
# Weight-only exact cases: configured subtypes are not physical quantities.
# tuple: id, amount, subtype, backpacks, old estimate, correct estimate.
for i,n,sub,bags,ow,nw in [
 (3031,101,11,False,1010,1010),(3277,101,3,False,202000,202000),
 (2874,1,11,False,1980,180),(2874,2,11,False,3960,360),
 (2874,1,0,False,180,180),(3465,1,3,False,15750,5250),
 (3465,21,3,True,334350,113850),(3083,1,150,False,57000,380),
 (3083,3,150,False,171000,1140),(3359,1,1,False,8000,8000),
 (3359,2,1,True,17800,17800),(3031,2001,11,True,23610,23610),
 (2874,21,11,True,45180,7380)]:
 # 21 pot old 21*15750 + two bags =334350; 21 oil old21*1980+3600=45180.
 assert a.weigh(i,n,sub,bags,2854)==ow,(i,ow,a.weigh(i,n,sub,bags,2854))
 assert b.weigh(i,n,sub,bags,2854)==nw,(i,nw,b.weigh(i,n,sub,bags,2854));checks+=1
assert b.weigh(3465,1,3,True,999999) is None;checks+=1
# Actual unchanged doNpcSellItem callback run through inventory stubs:
# id, amount, subtype, free, backpacks, successful, resulting physical weight.
for i,n,sub,free,bags,ok,w in [
 (3465,1,3,9200,False,True,5250),(3465,1,3,3200,False,False,0),(3465,1,3,99200,False,True,5250),
 (2874,1,11,1200,False,True,180),(2874,1,11,20,False,False,0),(2874,1,11,99200,False,True,180),
 (3465,1,3,5250,False,True,5250),(3465,1,3,5249,False,False,0),
 (2874,1,11,180,False,True,180),(2874,1,11,179,False,False,0),
 (2874,2,11,360,False,True,360),(2874,2,11,359,False,False,0),
 (2874,1,0,180,False,True,180),(3083,1,150,380,False,True,380),(3083,1,150,379,False,False,0),
 (3083,3,150,1140,False,True,1140),(3359,2,1,16000,False,True,16000),
 (3359,2,1,15999,False,False,0),(3031,101,11,1010,False,True,1010),
 (3277,101,3,201999,False,False,0),(3031,2001,11,23610,True,True,23610),
 (3465,21,3,113850,True,True,113850),(3465,21,3,113849,True,False,0),
 (2874,21,11,7380,True,True,7380)]:
 b.reset(free);ret=b.doNpcSellItem(92,i,n,sub,True,bags,2854);m=b.metrics()
 if ok:
  assert ret[0]==n and m[0]==free-w and m[-1]==w and m[4]>0,(i,n,ret,m)
  if not bags and i in (2874,3465,3083):assert b.made[1].count==(sub if sub>0 else 1)
  if bags:assert ret[1]==m[4]
 else:assert ret==(0,0,'capacity') and m[0]==free and m[2]==m[4]==m[-1]==0,(i,n,ret,m)
 checks+=1
# Original source demonstrably denied legitimate mid fixtures, new helper opens them.
for i,sub,free in ((3465,3,9200),(2874,11,1200),(3083,150,380)):
 a.reset(free);assert a.doNpcSellItem(92,i,1,sub,False,False,2854)==(0,0,'capacity');assert a.metrics()[2]==0;checks+=1
# Final native addItemEx(false) remains authoritative; failure rolls all creations back.
b.reset(1000,2,False);assert b.doNpcSellItem(92,2874,2,11,True,False,2854)==(0,0,'room')
m=b.metrics();assert m[0]==1000 and m[3]==2 and m[4]==0 and m[-1]==0;checks+=1
b.reset(100000,0,True);assert b.doNpcSellItem(92,2874,2,11,False,True,2854)==(0,0,'room')
assert b.metrics()[0]==100000 and b.metrics()[4]==0;checks+=1
b.reset(1000);assert b.doNpcSellItem(92,2874,0,11,False,False,2854)==(0,0,'invalid');checks+=1
b.reset(1000);assert b.doNpcSellItem(92,999999,1,1,False,False,2854)==(0,0,'invalid');checks+=1
assert checks==45
print('PASS',checks,'actual shared Lua helper/callback mock controls; no native claim')

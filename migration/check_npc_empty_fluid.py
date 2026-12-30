"""Verify stock empty fluid vessels through actual shop Lua and inventory mocks."""
import argparse,pathlib,re,hashlib
from lupa.lua55 import LuaRuntime
p=argparse.ArgumentParser();p.add_argument('--repo',required=True,type=pathlib.Path);p.add_argument('--candidate-file',type=pathlib.Path);p.add_argument('--prior-checker',type=pathlib.Path);a=p.parse_args()
cand=(a.candidate_file or a.repo/'data/npc/lib/npc.lua').read_text()
old1='\tlocal subType = subType or 0\n';new1='\tlocal explicitEmptySubtype = subType == 0\n'+old1
old2='\tlocal itemSubType = subType > 0 and subType or 1\n';new2='\t-- Explicit zero denotes an empty fluid vessel; leave omitted/default subtypes unchanged.\n\tlocal itemSubType = explicitEmptySubtype and itemType:isFluidContainer() and 0 or (subType > 0 and subType or 1)\n'
assert cand.count(new1)==cand.count(new2)==1
base=cand.replace(new1,old1,1).replace(new2,old2,1)
h=lambda x:hashlib.sha256(x).hexdigest()
assert h(cand.encode())=='e40271f127ab301add2b44d41b85192321be6f3194c26c51f0f342bd1549eb1b' and h(base.encode())=='4c2dbc1b59e6d34ac26fcbe485c6b98b183c9ebb82f2898048f1f132f46e6c79'
for rel,sha in {'luagame.cpp':'7d9ac60d16ba498ebd432cf80f0f291b705060ad688a6b77a20d33cb4727df50','luacontainer.cpp':'6f2dc047ef4cea0645736e1ecd0c64c40ff1a78d3b2c4142ba6a966b36051283','luaitemtype.cpp':'748ac61059e82d40186d8273863ebd87a330d05399f9f004707abcf392162a39','item.cpp':'f57a8834587be9c8b32bbcf97213eed47e4dd2ff931324d29b27854ac4cbc639'}.items():assert h((a.repo/'src'/rel).read_bytes())==sha
assert callable(LuaRuntime().eval('load')(cand))
prior=(a.prior_checker or a.repo/'migration/check_npc_shop_weight.py').read_text()
prefix=re.search(r"prefix=r'''(.*?)'''",prior,re.S).group(1)
prefix=prefix.replace('getStackSize=function()return 100 end,','isFluidContainer=function()return id==3465 or id==2874 end,getStackSize=function()return 100 end,')
assert 'isFluidContainer' in prefix
def get(text,name,local=False):
 start=text.index(('local function ' if local else 'function ')+name+'(');end=text.index('\nend',start)+4;return text[start:end]
def vm(src):
 l=LuaRuntime(unpack_returned_tuples=True);l.execute(prefix);l.execute(get(src,'getNpcShopItemWeight',True)+'\n'+get(src,'rollbackCreatedShopItems',True)+'\n'+get(src,'doNpcSellItem'));return l.globals()
a,b=vm(base),vm(cand);n=0
for i,sub,old,new in [(2874,0,1,0),(3465,0,1,0),(2874,None,1,1),(3465,None,1,1),(2874,1,1,1),(3465,3,3,3),(2874,11,11,11),(3359,0,1,1),(3359,None,1,1),(3083,0,1,1),(3083,150,150,150),(3031,0,2,2)]:
 for bags in (False,True):
  for x,exp in ((a,old),(b,new)):
   x.reset(1000000);k=x.doNpcSellItem(92,i,2,sub,False,bags,2854);assert k[0]==2,(i,sub,bags,k)
   item=x.made[2] if bags else x.made[1];assert item.count==exp,(i,sub,bags,item.count,exp)
  n+=1
b.reset(179);assert b.doNpcSellItem(92,2874,1,0,False,False,2854)==(0,0,'capacity');n+=1
b.reset(1000,2,False);assert b.doNpcSellItem(92,2874,2,0,False,False,2854)==(0,0,'room');assert b.metrics()[4]==0;n+=1
assert n==26
print('PASS',n,'actual Lua helper controls; compile and stub checks, not native.')

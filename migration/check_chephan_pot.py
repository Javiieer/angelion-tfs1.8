"""Validate Chephan's exact XML position, same authentic Lua offer and stock shop callback dedup."""
import argparse,pathlib,xml.etree.ElementTree as ET,sys,hashlib,zipfile
from lupa.lua55 import LuaRuntime
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--repo',required=True,type=pathlib.Path);ap.add_argument('--generated',required=True,type=pathlib.Path);ap.add_argument('--baseline',required=True,type=pathlib.Path);ap.add_argument('--require-reserve',action='store_true')
a=ap.parse_args();R=a.repo/'data';P=a.generated/'data';base=a.baseline/'data'
sha=lambda f:hashlib.sha256(f.read_bytes()).hexdigest()
rel='npc/Chephan.xml';lua_rel='npc/scripts/angelion/Chephan.lua'
assert sha(P/rel)=='70a4d31deba533b7b7129af8ae4d0681fa193f9d59fffdaa06ec92e983d83ed5'
assert sha(P/lua_rel)==sha(base/lua_rel)=='9e15e8fe0dbfec91f74094240c3202337616a891c6fbfd4feb09557276b3e478'
assert (base/rel).read_bytes().replace(b'pot,3465,2,30;',b'pot,3465,30,3;',1)==(P/rel).read_bytes()
def man(p):return {str(f.relative_to(p)):sha(f) for f in p.rglob('*') if f.is_file()}
before,after=man(base),man(P)
assert before.keys()==after.keys() and len(before)==1397 and {k for k in before if before[k]!=after[k]}=={rel}
assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
if a.require_reserve or (a.baseline/'reserve').is_dir():
 assert (a.baseline/'reserve').is_dir() and (a.generated/'reserve').is_dir()
 assert man(a.baseline/'reserve')==man(a.generated/'reserve')
else:print('Reserve comparison pending: recovered baseline reserve absent')
with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
 donor=ET.fromstring(z.read('data/npc/Chephan.xml'))
 vals=donor.find("parameters/parameter[@key='shop_buyable']").get('value').split(';')
 assert vals.count('pot,2562,2,30')==1 and vals.count('pot,2562,0,30')==1
 src=z.read('data/npc/scripts/Chephan.lua').decode('utf-8-sig')
 assert src.count("shopModule:addBuyableItem({'pot'}, 2562, 30, 3, 'pot')")==1
 assert donor.find("parameters/parameter[@key='shop_sellable']") is None and 'addSellableItem' not in src
assert (P/lua_rel).read_text().count("shopModule:addBuyableItem({'pot'}, 3465, 30, 3, 'pot')")==1
assert sha(R/'npc/lib/npcsystem/modules.lua')=='74ddfdbb24ac371237aed6834d707863b4f9b0829f33c218d7d108c08bd77bc9'
assert sha(R/'npc/lib/npcsystem/keywordhandler.lua')=='78633bfb2cf9e4b8008259bd3b4f67a8bd7f83b095eaa42a1c37429f30948efb'
sys.path.insert(0,str(a.repo/'migration'));from convert_otbm_clientid import catalog
cat=catalog((R/'items/items.otb').read_bytes(),True);items=ET.parse(R/'items/items.xml').getroot()
assert cat[3465]==(3465,12,120)
p=ET.parse(base/rel).getroot();raw=p.find("parameters/parameter[@key='shop_buyable']").get('value')
lib=(R/'npc/lib/npcsystem/modules.lua').read_text()
def function(name):
 i=lib.index('    function ShopModule:'+name+'(');j=lib.index('\n    end',i)+8;return lib[i:j]
lua=LuaRuntime(unpack_returned_tuples=True);lua.execute((R/'npc/lib/npcsystem/keywordhandler.lua').read_text())
lua.execute('''ShopModule = {}
SHOPMODULE_MODE_TRADE=2;SHOPMODULE_MODE_TALK=1;SHOPMODULE_MODE=3;SHOPMODULE_BUY_ITEM=2
function getNpcCid()return 10 end
function registerItemShopPrice(...)end
function ItemType(id)return {getId=function()return id end,getName=function()return names[id] end,isFluidContainer=function()return fluid[id] end}end
function Npc()return {getName=function()return "Chephan" end}end
ShopModule.onConfirm=function()return true end;ShopModule.onDecline=function()return true end
function ShopModule.tradeItem(cid,msg,keys,param,node)chosen=param;return true end
''')
lua.execute(function('addBuyableItem'));lua.execute(function('getShopItem'))
f=lua.eval('''function(rows,phrase)
 npcs_loaded_shop={};chosen=nil
 local h=KeywordHandler:new()
 local module=setmetatable({npcHandler={keywordHandler=h,shopItems={}},yesNode=KeywordNode:new({"yes"},nil,{}),noNode=KeywordNode:new({"no"},nil,{})},{__index=ShopModule})
 for _,r in ipairs(rows)do module:addBuyableItem({r[1]},r[2],r[3],r[4],nil)end
 module:addBuyableItem({"pot"},3465,30,3,"pot")
 h:processMessage(92,phrase)
 return module.npcHandler.shopItems,chosen
end''')
def run(txt,msg):
 out=[];names={};fluids={}
 for x in txt.split(';'):
  label,rawid,rawcost,*extra=x.split(',');i=int(rawid);sub=int(extra[0])if extra else 1
  names[i]=items.find(f"./item[@id='{i}']").get('name');fluids[i]=cat[i][1]==12
  out.append(lua.table_from([label,i,int(rawcost),sub]))
 lua.globals().names=lua.table_from(names);lua.globals().fluid=lua.table_from(fluids)
 rows,ch=f(lua.table_from(out),msg)
 return [(r.id,r.buy,r.subType,r.name) for r in rows.values()],(ch.itemid,ch.cost,ch.subType)
candidate=ET.parse(P/'npc/Chephan.xml').getroot().find("parameters/parameter[@key='shop_buyable']").get('value')
assert raw.count('pot,3465,2,30;')==1 and raw.replace('pot,3465,2,30;','pot,3465,30,3;',1)==candidate
for mode in ('pot','buy pot'):
 a,ca=run(raw,mode);b,cb=run(candidate,mode)
 assert ca==(3465,2,30) and cb==(3465,30,3)
 assert len(a)==len(b)+1 and [r for r in a if r[0]!=3465]==[r for r in b if r[0]!=3465]
 assert (3465,2,30,'pot') in a and (3465,2,30,'pot') not in b
 assert b.count((3465,30,3,'pot'))==1
 print(mode,'actual ShopModule.addBuyableItem/getShopItem + KeywordHandler mock PASS; baseline',ca,'candidate',cb,'1 invalid row gone, all authentic rows preserved')

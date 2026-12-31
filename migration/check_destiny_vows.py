"""Generated classic vocation vows, real NPC modules, scoped engine mocks."""
import argparse,ast,hashlib,re,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
H=Path(__file__).resolve().parent
def sha(data):return hashlib.sha256(data).hexdigest()
def manifest(p):return {str(f.relative_to(p)):sha(f.read_bytes()) for f in p.rglob('*') if f.is_file()}
p=argparse.ArgumentParser();p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);p.add_argument('--baseline',type=Path,required=True);p.add_argument('--source',type=Path,default=H/'angelion.py');a=p.parse_args()
target=a.repo/'data';before=a.baseline/'data';after=a.generated/'data'
tree=ast.parse(a.source.read_text());cls=next(n for n in tree.body if isinstance(n,ast.ClassDef) and n.name=='Port');methods=[n for n in cls.body if isinstance(n,ast.FunctionDef) and n.name in ('npc_script','convert')]
stub=ast.ClassDef(name='PortProbe',bases=[],keywords=[],body=methods,decorator_list=[]);ns={'re':re,'Path':Path,'HEADER':'-- Angelion / Giorox (GPL-3.0), adapted for Mateuzkl TFS 1.8 8.60\n'}
exec(compile(ast.fix_missing_locations(ast.Module(body=[stub],type_ignores=[])),'probe','exec'),ns)
helper=(target/'npc/lib/npc.lua').read_text();contains=helper[helper.index('function msgcontains('):helper.index('local npcShopExhaust =')]
i=helper.index('\t\tfunction NpcHandler:onCreatureSay(creature, messageType, message)');j=helper.index('\n\tend\n\n\tfunction NpcHandler:onCloseChannel',i);dispatch=helper[i:j]
delayed=helper[helper.index('local func = function(cid, text, type, e, pcid)'):helper.index('function doPlayerSellItem(')]
sources={f'data/npc/lib/npcsystem/{n}.lua':(target/'npc/lib/npcsystem'/f'{n}.lua').read_text() for n in ('npcsystem','keywordhandler','npchandler','modules')}
with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
    for class_name,class_id,npc,crystal in [('paladin',3,'Paladin Narai','paladin_narai'),('knight',4,'Knight Hykrion','knight_hykrion'),('druid',2,'Druid Yandur','druid_yandur'),('sorcerer',1,'Sorcerer Estrella','sorcerer_estrella')]:
        rel=f'npc/scripts/angelion/iod{class_name}.lua';old=(before/rel).read_text();new=(after/rel).read_text()
        native=(target/'npc/crystalserver/services'/f'{crystal}.lua').read_text()
        for needle in ('Town("Island of Destiny")','player:getTown():getId() == island:getId()','player:getLevel() >= 8','player:getVocation():getId() == 0'):
            assert needle in native and needle in new
        obj=ns['PortProbe']();obj.source=lambda n:z.read(n).decode('utf-8-sig').replace('\r','');obj.ids={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(after/'angelion/items.lua').read_text())};obj.messages=[]
        assert obj.npc_script(f'data/npc/scripts/iod{class_name}.lua').rstrip()+'\n'==new
        xml=ET.parse(after/'npc'/f'{npc}.xml').getroot();params={n.get('key'):n.get('value') for n in xml.find('parameters')}
        vm=LuaRuntime();vm.compile(new)
        result=vm.execute((H/'check_destiny_vows.lua').read_text(),old,new,contains,vm.table_from(sources),dispatch,vm.table_from(params),delayed,class_name,class_id)
        assert tuple(result)==(2,15),(class_name,result)
        print('PASS',class_name,result)
b,c=manifest(before),manifest(after);assert len(b)==len(c)==1397 and b.keys()==c.keys() and {k for k in b if b[k]!=c[k]}=={f'npc/scripts/angelion/iod{v}.lua' for v in ('paladin','druid','knight','sorcerer')}
assert (a.baseline/'report.json').read_bytes()==(a.generated/'report.json').read_bytes()
print('PASS four donor vows, exact native eligibility, zero additional binding/anchor coverage')

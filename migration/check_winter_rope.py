"""Scoped Winter Rope source and independent native-API mock regression."""
import argparse,hashlib,json,zipfile,re,xml.etree.ElementTree as ET
from pathlib import Path
from lupa.lua55 import LuaRuntime
REL='angelion/Use/quests/winter_rope.lua'
MOCK=r'''
CONST_PROP_BLOCKSOLID=1;TILESTATE_FLOORCHANGE=2
function setup(uid,id,source,event,destkind)
  calls={}; local current=id; local dest=nil
  local function call(k,v) calls[#calls+1]={k,v} end
  local item={getUniqueId=function()return uid end,getId=function()return current end,getPosition=function()return source end,
    transform=function(self,v) assert(self==actualItem);call('transform',v);current=v;return true end}
  actualItem=item
  local p={teleportTo=function(self,d,push)assert(d.x==30077 and d.y==63 and d.z==11 and push==false);call('teleport',d);return destkind~='teleport-fail' end}
  function Position(x,y,z)return {x=x,y=y,z=z,sendMagicEffect=function(self,v) assert(self.x==30077 and self.y==63 and self.z==11);call('effect',v) end}end
  function Tile(d)
    assert(d.x==30077 and d.y==63 and d.z==11)
    if destkind=='missing-tile' then return nil end
    return {getGround=function()if destkind=='missing-ground' then return nil end return {getId=function()return destkind=='wrong-ground' and 999 or 431 end}end,
      getCreatureCount=function()return destkind=='occupied' and 1 or 0 end,
      hasProperty=function(self,p)assert(p==CONST_PROP_BLOCKSOLID);return destkind=='blocked' end,
      hasFlag=function(self,p)assert(p==TILESTATE_FLOORCHANGE);return destkind=='floorchange' end}
  end
  return p,item,event
end
function Item()error('legacy UID lookup forbidden')end
Angelion18={thing=function()error('legacy target conversion forbidden')end}
function check(action,uid,id,source,event,destkind,expected)
 local p,it,pos=setup(uid,id,source,event,destkind)
 assert(action(p,it,pos,{notAThing=true})==true)
 if expected=='success' then assert(#calls==3 and calls[1][1]=='teleport' and calls[2][1]=='effect' and calls[2][2]==10 and calls[3][1]=='transform' and calls[3][2]==(id==2772 and 2773 or 2772) and it:getId()==calls[3][2])
 elseif expected=='teleport-fail' then assert(#calls==1 and calls[1][1]=='teleport' and it:getId()==id)
 else assert(#calls==0 and it:getId()==id) end
end
'''
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def check(root,base,candidate):
 b={str(p.relative_to(base)):sha(p) for p in base.rglob('*') if p.is_file()};c={str(p.relative_to(candidate)):sha(p) for p in candidate.rglob('*') if p.is_file()}
 assert len(b)==len(c)==1397 and b.keys()==c.keys() and {k for k in b if b[k]!=c[k]}=={REL}
 with zipfile.ZipFile(root/'artifacts/datapack-original.zip') as z:
  donor=z.read('data/actions/scripts/quests/winter_rope.lua');xml=ET.fromstring(z.read('data/actions/actions.xml'))
 regs=[e for e in xml if e.get('value')=='quests/winter_rope.lua'];assert len(regs)==1 and regs[0].get('uniqueid')=='12568'
 assert all(x in donor for x in (b'x=30077, y=63, z=11',b'doTransformItem(item.uid,item.itemid+1)',b'doTransformItem(item.uid,item.itemid-1)'))
 rows=[r for r in json.loads((candidate.parent/'report.json').read_text())['events'] if r['file']=='data/actions/scripts/quests/winter_rope.lua'];assert len(rows)==1 and rows[0]['kind']=='Use' and rows[0]['number']==12568 and rows[0]['anchors']==[[[32199,32362,7],2772]]
 lua=LuaRuntime();lua.execute(MOCK);f=lua.execute((candidate/REL).read_text());P=lambda x,y,z:lua.table_from({'x':x,'y':y,'z':z});source=P(32199,32362,7);bad=P(32198,32362,7);count=0
 for id in (2772,2773):
  for kind in ('good','missing-tile','missing-ground','wrong-ground','occupied','blocked','floorchange','teleport-fail'):
   lua.globals().check(f,12568,id,source,source,kind,'success' if kind=='good' else 'teleport-fail' if kind=='teleport-fail' else 'none');count+=1
 for uid,id,src,event in ((12569,2772,source,source),(12568,2771,source,source),(12568,2772,bad,bad),(12568,2772,source,bad)):
  lua.globals().check(f,uid,id,src,event,'good','none');count+=1
 return {'pass':True,'cases':count,'all_other_generated_files_unchanged':1396,'changed':{REL:{'base':b[REL],'candidate':c[REL]}},'donor_sha256':hashlib.sha256(donor).hexdigest()}
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--root',type=Path,required=True);a.add_argument('--base',type=Path,required=True);a.add_argument('--candidate',type=Path,required=True);args=a.parse_args();print(json.dumps(check(args.root,args.base,args.candidate),indent=2))

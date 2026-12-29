"""Regression: actual callback Item, not a legacy UID re-lookup."""
import argparse,hashlib,json,re
from pathlib import Path
from zipfile import ZipFile
from lupa.lua55 import LuaRuntime

REL='angelion/StepIn/SorcererGuildThaisTile.lua'
MOCK=r'''
function setup(uid,voc)
  transforms, teleports, effects, texts = {}, {}, {}, {}
  local pos={x=32300,y=uid==9500 and 32267 or 32268,z=7}
  local item={getUniqueId=function() return uid end, transform=function(self,id) assert(self==currentItem);transforms[#transforms+1]=id;return self end}
  currentItem=item
  local p={getVocation=function()return {getId=function()return voc end}end,
  teleportTo=function(self,d,push,effect)assert(push==false and effect==CONST_ME_NONE);pos=d;teleports[#teleports+1]=d;return true end,
  getPosition=function()return {sendMagicEffect=function(self,id)effects[#effects+1]={pos=pos,id=id}end}end,
  sendTextMessage=function(self,type,msg)texts[#texts+1]={type=type,msg=msg}end}
  return p,item
end
function Position(x,y,z)return {x=x,y=y,z=z}end
CONST_ME_NONE=0;MESSAGE_INFO_DESCR=25
Angelion18={client=function(id) assert(id==447); return 453 end}
function Item()error("legacy Item lookup must never occur")end
function check(action,uid,voc)
 local p,item=setup(uid,voc);assert(action(p,item)==true)
 if uid~=9500 and uid~=9501 then assert(#transforms+#teleports+#effects+#texts==0)
 elseif voc==1 or voc==5 then
   assert(#transforms==1 and transforms[1]==453 and #teleports+#effects+#texts==0)
 else
   local y=uid==9500 and 32267 or 32268
   assert(#transforms==0 and #teleports==1 and #effects==1 and #texts==1)
   assert(teleports[1].x==32299 and teleports[1].y==y and teleports[1].z==7)
   assert(effects[1].id==14 and effects[1].pos==teleports[1])
   assert(texts[1].type==25 and texts[1].msg=="Sorry, you are not a Sorcerer.")
 end
end
'''
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def check(root,base,candidate):
    b={str(p.relative_to(base)):sha(p) for p in base.rglob('*') if p.is_file()}
    c={str(p.relative_to(candidate)):sha(p) for p in candidate.rglob('*') if p.is_file()}
    assert len(b)==len(c)==1397 and b.keys()==c.keys()
    assert {k for k in b if b[k]!=c[k]}=={REL}
    with ZipFile(root/'artifacts/datapack-original.zip') as z:
        donor=z.read('data/movements/scripts/SorcererGuildThaisTile.lua')
        xml=z.read('data/movements/movements.xml')
        import xml.etree.ElementTree as ET
        regs=[e for e in ET.fromstring(xml) if e.get('value')=='SorcererGuildThaisTile.lua']
        assert len(regs)==2 and {e.get('uniqueid') for e in regs}=={'9500','9501'} and all(e.get('type')=='StepIn' for e in regs)
    report=json.loads((candidate.parent/'report.json').read_text())
    rows=[e for e in report['events'] if e['file'].endswith('/SorcererGuildThaisTile.lua')]
    assert len(rows)==2 and all(e['status']=='RevScript' and e['kind']=='StepIn' for e in rows)
    mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\] = (\d+)',(candidate/'angelion/items.lua').read_text())}
    assert mapping[446]==452 and mapping[447]==453
    lua=LuaRuntime();lua.execute(MOCK)
    action=lua.execute((candidate/REL).read_text());count=0
    for uid in (9500,9501,0,9502):
        for vocation in range(9):lua.globals().check(action,uid,vocation);count+=1
    return {'pass':True,'cases':count,'changed':{REL:{'base':b[REL],'candidate':c[REL]}},'donor_sha256':hashlib.sha256(donor).hexdigest(),'native_stepout_registration':'stock CID453 ->452; no donor StepOut registration','all_other_generated_files_unchanged':1396}
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--root',type=Path,required=True);p.add_argument('--base',type=Path,required=True);p.add_argument('--candidate',type=Path,required=True);a=p.parse_args()
    print(json.dumps(check(a.root,a.base,a.candidate),indent=2))

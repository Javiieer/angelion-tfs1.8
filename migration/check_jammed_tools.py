"""Check exact stock ready tool ownership; jammed forms only decay naturally."""
import argparse,hashlib,json,re,zipfile
from pathlib import Path
import xml.etree.ElementTree as ET
from lupa.lua55 import LuaRuntime

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
    donor_path='data/actions/scripts/tools/squeezings.lua'
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
        donor=z.read(donor_path);old=ET.fromstring(z.read('data/items/items.xml'))
    assert hashlib.sha256(donor).hexdigest()=='b9b976587b0fc66808d64f2710e490b56b0b965311dc77a023c94b277b4c8428'
    assert b'doTransformItem(itemEx.uid, itemEx.itemid + 1)' in donor
    native_path='scripts/actions/tools/tool_gear.lua';native=a.repo/'data'/native_path
    assert sha(native)=='6fb73f5d5158cd6426ff225ffece678fbccb7257d2e8bc64d9a9751b2136ee3d'
    assert not (a.generated/'data'/native_path).exists()
    catalog=ET.parse(a.repo/'data/items/items.xml').getroot()
    mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(a.generated/'data/angelion/items.lua').read_text())}
    report=json.loads((a.generated/'report.json').read_text());rows=[r for r in report['events'] if r['file']==donor_path]
    assert len(rows)==6 and report['files'][donor_path]=='Herramienta nativa con enfriamiento'
    for legacy,ready in ((10511,9594),(10513,9596),(10515,9598)):
        assert mapping[legacy]==ready and mapping[legacy+1]==ready+1
        for root,key in ((catalog,ready+1),(old,legacy+1)):
            attrs={x.get('key'):x.get('value') for x in root.find(f"./item[@id='{key}']").findall('attribute')}
            assert 'jammed right now' in attrs['description'] and attrs['duration']=='60' and attrs['decayTo']==str(key-1)
        r=next(r for r in rows if r['number']==legacy);assert r['status']=='Selector nativo' and r['native']=='data/'+native_path
        r=next(r for r in rows if r['number']==legacy+1);assert r['status']=='Enfriamiento nativo' and 'installed' not in r and 'native' not in r
    objects=(a.generated/'data/scripts/angelion/objects.lua').read_text()
    ids={int(i.strip()) for x in re.findall(r'event:id\(([^)]+)\)',objects) for i in x.split(',')}
    assert not ids.intersection(range(9594,9600))
    lua=LuaRuntime(unpack_returned_tuples=True);lua.compile(objects)
    probe=lua.eval("""function(code,cid,roll,success)
      local env={};setmetatable(env,{__index=_G});local a={};local log={};local regs={}
      env.Action=function()return a end
      function a:id(...) regs={...} end;function a:register()end
      env.math={random=function(n)assert(n==100);return roll end}
      env.TALKTYPE_MONSTER_SAY=1
      local names={'Rope','Shovel','Pick','Machete','Crowbar','Scythe','KitchenKnife'}
      for n,k in ipairs(names) do env['onUse'..k]=function() log[#log+1]=k;return n==success end end
      local player={say=function(_,s)assert(s=="Oh no! Your tool is jammed and can't be used for a minute.");log[#log+1]='jam' end,
       addAchievementProgress=function(_,s,n)assert(s=='Bad Timming' and n==10);log[#log+1]='achievement' end}
      local item={itemid=cid,transform=function(self,n)assert(n==cid+1);self.itemid=n;log[#log+1]='transform' end,decay=function()log[#log+1]='decay' end}
      assert(load(code,'@native','t',env))();assert(#regs==3 and regs[1]==9594 and regs[2]==9596 and regs[3]==9598)
      local r=a.onUse(player,item,{}, {}, {},false)
      return r,item.itemid,table.concat(log,';')
    end""")
    names=['Rope','Shovel','Pick','Machete','Crowbar','Scythe','KitchenKnife'];cases=0
    for cid in (9594,9596,9598):
        for roll in range(1,101):
            for success in range(8):
                result=probe(native.read_text(),cid,roll,success)
                expected=(True,cid+1,'jam;achievement;transform;decay') if roll<=5 else (success>0,cid,';'.join(names[:success or 7]))
                assert result==expected,(cid,roll,success,result,expected);cases+=1
    print('PASS',cases,'stock tool RNG/action ordering mocks; only ready IDs registered, jammed forms native decay')
if __name__=='__main__':main()

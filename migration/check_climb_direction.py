"""Verify exact donor direction on successful mapped climb without changing geometry/access."""
import argparse,hashlib,json,re,zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:donor=z.read('data/actions/scripts/other/teleport.lua')
    assert hashlib.sha256(donor).hexdigest()=='96a4ee16c42f85657b7afe024159d4d068746006335468da5105a19084fbad94'
    assert all(x in donor for x in (b'fromPosition.y = fromPosition.y + 1',b'fromPosition.y = fromPosition.y - 2',b'dir = EAST',b'dir = WEST',b'dir = NORTH',b'SOUTH',b'dir = getCreatureLookDirection(cid)',b'doCreatureSetLookDirection(cid, dir)'))
    root=a.generated/'data';ids={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(root/'angelion/items.lua').read_text())}
    assert {i:ids[i] for i in (8580,8599,10035)}=={8580:7750,8599:7771,10035:9116}
    objects=(root/'scripts/angelion/objects.lua').read_text();assert 'event.onUse=extra.climb\n    event:id(7750,7771,9116)' in objects
    rows=[r for r in json.loads((a.generated/'report.json').read_text())['events'] if r['file']=='data/actions/scripts/other/teleport.lua' and r.get('installed')=='scripts/angelion/objects.lua'];assert {r['client'] for r in rows}=={7750,7771,9116}
    generated=(root/'angelion/items_extra.lua').read_text();source=(a.repo/'migration/lua/items_extra.lua').read_text()
    begin='function M.climb(player,item,p)';body=begin+source.split(begin)[1].split('\nreturn M',1)[0]
    assert body.strip() in generated and generated.count(begin)==1
    assert all(x in body for x in ('if up and (not tile or tile:queryAdd(player)~=RETURNVALUE_NOERROR)', 'to.y=to.y-2','if not tile or tile:queryAdd(player)~=RETURNVALUE_NOERROR then return false end','if not player:teleportTo(to) then return false end','player:setDirection(dir)'))
    lua=LuaRuntime(unpack_returned_tuples=True);lua.compile(generated)
    probe=lua.eval("""function(body,cid,ox,oy,prior,primary,fallback,teleportOK)
      local calls={};local env={M={},DIRECTION_NORTH=0,DIRECTION_EAST=1,DIRECTION_SOUTH=2,DIRECTION_WEST=3,RETURNVALUE_NOERROR=0};setmetatable(env,{__index=_G})
      env.c=function(i)return ({[8599]=7771,[10035]=9116})[i] end
      env.Position=function(x,y,z)return {x=x,y=y,z=z} end
      env.Tile=function(p)
        local py=p.y;local stage=(py==10 or py==11) and primary or fallback
        calls[#calls+1]='tile:'..p.x..','..p.y..','..p.z
        if stage==0 then return nil end
        return {queryAdd=function(_,player)calls[#calls+1]='query:'..py;return stage==1 and 0 or 1 end}
      end
      local player={pos={x=ox,y=oy,z=7},dir=prior}
      function player:getPosition()return self.pos end;function player:getDirection()return self.dir end
      function player:teleportTo(to)
        calls[#calls+1]='teleport:'..to.x..','..to.y..','..to.z
        if not teleportOK then return false end;self.pos=to;self.teleported=true;return true
      end
      function player:setDirection(d)assert(self.teleported);self.dir=d;calls[#calls+1]='direction:'..d end
      local item={getId=function()return cid end}
      assert(load(body,'@climb','t',env))()
      local ok=env.M.climb(player,item,{x=10,y=10,z=7})
      return ok,player.pos.x,player.pos.y,player.pos.z,player.dir,table.concat(calls,';')
    end""")
    cases=0
    for cid in (7750,7771,9116):
     up=cid!=7750
     for ox,oy in ((9,10),(11,10),(10,9),(10,11),(10,10),(10,12),(10,8),(9,9),(11,11)):
      for prior in range(4):
       for primary in range(3):
        for fallback in range(3):
         for teleport_ok in (False,True):
          y=11 if up else 10;z=6 if up else 8;calls=[f'tile:10,{y},{z}'];state=primary
          if up and primary!=0:calls.append(f'query:{y}')
          if up and primary!=1:y=9;state=fallback;calls.append(f'tile:10,{y},{z}')
          if state!=0:calls.append(f'query:{y}')
          success=state==1 and teleport_ok
          if state==1:calls.append(f'teleport:10,{y},{z}')
          if success:
           dir=1 if ox<10 else 3 if ox>10 else 2 if oy<y else 0 if oy>y else prior
           calls.append(f'direction:{dir}');expected=(True,10,y,z,dir,';'.join(calls))
          else:expected=(False,ox,oy,7,prior,';'.join(calls))
          actual=probe(body,cid,ox,oy,prior,primary,fallback,teleport_ok);assert actual==expected,(cid,ox,oy,prior,primary,fallback,teleport_ok,expected,actual)
          cases+=1
    print('PASS',cases,'exact donor direction on successful climb only; original destination/fallback/query/denial unchanged')
if __name__=='__main__':main()

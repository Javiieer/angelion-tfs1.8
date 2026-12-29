"""Verify real previous-tile swim exit, native stock StepOut interaction, and donor border geometry."""
import argparse,hashlib,json,re,zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',type=Path,required=True);p.add_argument('--generated',type=Path,required=True);a=p.parse_args()
    path='data/movements/scripts/swimming.lua'
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:donor=z.read(path)
    assert hashlib.sha256(donor).hexdigest()=='4db136ad89f7c7f12c1c2623c86a6919cf37c4388faa2dc1f04d835e18fec536'
    native=a.repo/'data/scripts/movements/others/_swimming.lua';assert sha(native)=='65c55c5fc6fcf5c43e7eccd17dfc80b8897aa47d1410b062da73b6fb6a5cc3ae'
    assert 'stepOut:id(629, 630, 631, 632, 633, 634)' in native.read_text() and 'creature:removeCondition(CONDITION_OUTFIT)' in native.read_text()
    achievements=a.repo/'data/lib/core/achievements.lua';storages=a.repo/'data/lib/core/storages.lua'
    assert sha(achievements)=='4f73a629a06c353ec131b413f5032a96d9ba99529e29ef5cfbaf53de0126f3e4' and sha(storages)=='19835af21cc4066a9a134b31beb31c1d21ede2993682ae625a2846b39450e025'
    assert 'achievementsCounter = 20000' in storages.read_text() and '[90] = {\n\t\tname = "Waverider"' in achievements.read_text()
    assert 'math.max(1, progress) + 1' in achievements.read_text()
    obj=(a.generated/'data/scripts/angelion/objects.lua').read_text();lua=LuaRuntime(unpack_returned_tuples=True);lua.compile(obj)
    prefix=donor.decode('latin-1').replace('\r','').split('function onStepIn',1)[0].strip()
    assert prefix in obj and 'local function swim(player,item,p,fromPosition)' in obj
    section=obj.split('local function swim(player,item,p,fromPosition)',1)[1].split('\nend\ndo\n',1)[0]
    body=prefix+'\nlocal function swim(player,item,p,fromPosition)'+section+'\nend\nreturn swim'
    assert not (a.generated/'data/scripts/movements/others/_swimming.lua').exists()
    report=json.loads((a.generated/'report.json').read_text());rows=[r for r in report['events'] if r['file']==path and r.get('installed')=='scripts/angelion/objects.lua']
    assert {r['client'] for r in rows}=={8035,*range(880,892)}
    directions={7943:(0,-2,0,1),7944:(-2,0,1,0),7945:(0,2,0,-1),7946:(2,0,-1,0),7947:(2,1,-1,0),7948:(-2,1,0,-1),7949:(2,-1,-1,0),7950:(-2,-1,1,0),7951:(2,2,-1,0),7952:(-2,2,0,-1),7953:(2,-2,-1,0),7954:(-2,-2,0,1)}
    for legacy,other in ((4828,7943),(8863,7946),(4830,7945),(4831,7944)):directions[legacy]=directions[other]
    probe=lua.eval("""function(body,sid,fromx,fromy,fromz,groundId,condition,look,access,teleportOK,isPlayer)
      local e={SOUTH=2,NORTH=0,EAST=1,WEST=3,CONDITION_OUTFIT=64,RETURNVALUE_NOERROR=0};setmetatable(e,{__index=_G})
      local offsets={{0,-1},{1,0},{0,1},{-1,0}}
      local posmt={__index={getNextPosition=function(p,d)p.x=p.x+offsets[d+1][1];p.y=p.y+offsets[d+1][2] end}}
      e.Position=function(x,y,z)if type(x)=='table' then return setmetatable({x=x.x,y=x.y,z=x.z},posmt) end;return setmetatable({x=x,y=y,z=z},posmt) end
      local from=fromx and e.Position(fromx,fromy,fromz) or nil
      local p=e.Position(10,10,7);local calls={};local player={}
      function player:isPlayer()return isPlayer end
      function player:getCondition(t)assert(t==64);return condition and {} or nil end
      function player:getOutfit()return {lookType=look} end
      e.Angelion18={thing=function(_)return {itemid=sid} end}
      e.Tile=function(q)
        local fromtile=from and q.x==from.x and q.y==from.y and q.z==from.z
        local isdest=q~=from
        if isdest and access==0 then return nil end
        if not isdest and groundId<0 then return nil end
        return {getGround=function()if fromtile and groundId>0 then return {getId=function()return groundId end} end end,queryAdd=function(_,p)assert(p==player);return access==1 and 0 or 1 end}
      end
      function player:teleportTo(q)calls[#calls+1]='teleport:'..q.x..','..q.y..','..q.z;return teleportOK end
      function player:removeCondition(t)assert(t==64 and teleportOK);calls[#calls+1]='remove' end
      e.Condition=function(t)assert(t==64);return {setOutfit=function(_,o)assert(o.lookType==267) end,setTicks=function(_,v)assert(v==-1) end} end
      function player:addCondition(_)assert(teleportOK);calls[#calls+1]='add' end
      local f=assert(load(body,'@swim','t',e))();assert(f(player,{},p,from)==true)
      return table.concat(calls,';')
    end""")
    cases=0
    froms=[(None,None,None),(10,10,7),(10,8,7),(9,10,6),(9,10,7),(11,11,7)]
    # Every donor cardinal/diagonal/alias, native water IDs, unrelated/dry/no tile,
    # condition gone or still present, and every blocked/missing/failed teleport branch.
    for sid,(dx,dy,bx,by) in directions.items():
     for fx,fy,fz in froms:
      for gid in (-1,0,231,628,629,630,631,632,633,634,635):
       for condition,look in ((False,128),(False,267),(True,128),(True,267)):
        for access in (0,1,2):
         for ok in (False,True):
          adjacent=fx is not None and fz==7 and max(abs(fx-10),abs(fy-10))==1
          leaving=(condition and look==267) or (adjacent and 629<=gid<=634)
          x,y=(10+bx,10+by) if leaving else (10+dx,10+dy)
          expect=f'teleport:{x},{y},7'+((';remove' if leaving else ';add') if ok else '') if access==1 else ''
          actual=probe(body,sid,fx,fy,fz,gid,condition,look,access,ok,True)
          assert actual==expect,(sid,fx,fy,fz,gid,condition,look,access,ok,expect,actual)
          cases+=1
    assert probe(body,7943,10,11,7,629,False,128,1,True,False)==''
    print('PASS',cases+1,'all donor edges/aliases, native previous-water StepOut, genuine dry entry, denial/teleport lifecycle')
if __name__=='__main__':main()

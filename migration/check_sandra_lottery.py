"""Verify stock lottery identity, Sandra reward, and removal of erroneous poem registration."""
import argparse
import hashlib
import json
import re
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path
from lupa.lua55 import LuaRuntime

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo',type=Path,required=True)
    p.add_argument('--generated',type=Path,required=True)
    a=p.parse_args()
    with zipfile.ZipFile(a.repo/'artifacts/datapack-original.zip') as z:
        donor=z.read('data/npc/scripts/Sandra.lua')
        lot=z.read('data/actions/scripts/other/lotery.lua')
    assert hashlib.sha256(donor).hexdigest()=='f32dc9dfb5ebb982bf386721b51344f8536ce4fa0cc04a6392d33d9828a5d416'
    assert hashlib.sha256(lot).hexdigest()=='96660499592026ec11170058cbeb38d09f8bb9eeb815c4ceb6fe14e1d9077183'
    assert all(x in donor for x in (b'doPlayerRemoveItem(cid, 7636,100)',b'doPlayerRemoveItem(cid, 7635,100)',b'doPlayerRemoveItem(cid, 7634,100)',b'doPlayerAddItem(cid, 5957, 1)'))
    native=(a.repo/'data/scripts/actions/others/lottery_ticket.lua').read_bytes()
    assert hashlib.sha256(native).hexdigest()=='b2c37212a2890f91f4e8dfb0b8bac0ab9ffaf0a993a6a960434231ff400dfa9e'
    assert all(x in native for x in (b'if math.random(98) == 1 then',b'item:transform(5958)',b'player:addAchievementProgress("Jinx", 500)',b'item:remove(1)',b'lotteryTicket:id(5957)'))
    assert not (a.generated/'data/scripts/actions/others/lottery_ticket.lua').exists(), 'stock lottery must remain untouched'
    items=ET.parse(a.repo/'data/items/items.xml').getroot()
    expect={5952:'poem scroll',5957:'lottery ticket',5958:'winning lottery ticket',4831:'old parchment'}
    assert {k:items.find(f"./item[@id='{k}']").get('name') for k in expect}==expect
    mapping={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',(a.generated/'data/angelion/items.lua').read_text())}
    assert {k:mapping[k] for k in (5956,5957,5958,7634,7635,7636)}=={5956:4831,5957:5952,5958:5958,7634:283,7635:284,7636:285}
    report=json.loads((a.generated/'report.json').read_text())
    rows=[r for r in report['events'] if r['file']=='data/actions/scripts/other/lotery.lua']
    assert len(rows)==1 and rows[0]=={'kind':'Use','selector':'id','number':5957,'file':'data/actions/scripts/other/lotery.lua','anchors':[],'dynamic':False,'status':'Selector nativo','client':5957,'legacyMappedClient':5952,'native':'data/scripts/actions/others/lottery_ticket.lua','installed':'scripts/actions/others/lottery_ticket.lua','detail':'Stock 5957; legacy 5952 is a poem. Native lottery rules unchanged.'}
    objects=(a.generated/'data/scripts/angelion/objects.lua').read_text()
    assert 'lotteryid = 5957' not in objects and 'math.random(0, 10)' not in objects
    bindings=[int(i) for line in re.findall(r'event:id\(([^)]+)\)',objects) for i in line.split(',')]
    assert 5952 not in bindings and 5957 not in bindings
    script=(a.generated/'data/npc/scripts/angelion/Sandra.lua').read_text()
    assert script.count('Player(cid):addItem(5957, 1)')==1 and 'doPlayerAddItem(cid, 5957, 1)' not in script
    start='function creatureSayCallback(cid, type, msg)'
    source_callback=donor.decode('utf-8-sig').replace('\r','').split(start,1)[1].split('-- Storage IDs --',1)[0].strip()
    actual_callback=script.split(start,1)[1].split('-- Storage IDs --',1)[0].strip()
    assert actual_callback==source_callback.replace('doPlayerAddItem(cid, 5957, 1)','Player(cid):addItem(5957, 1)')
    lua=LuaRuntime(unpack_returned_tuples=True);lua.compile(objects);lua.compile(script);lua.compile(native.decode())
    probe=lua.eval('''function(callback,focused,a,b,c,initialStock,initialPoem,canRemove)
      local env={};setmetatable(env,{__index=_G});env.TRUE=true
      local counts={[7636]=a,[7635]=b,[7634]=c,[5957]=initialStock,[5952]=initialPoem}
      local calls={};local player={}
      env.npcHandler={isFocused=function(_,id)assert(id==9);return focused end,say=function()end}
      env.msgcontains=function(msg,word)return string.find(msg,word,1,true)~=nil end
      env.getPlayerItemCount=function(id,k)assert(id==9);return counts[k] or 0 end
      env.doPlayerRemoveItem=function(id,k,n)
        assert(id==9 and n==100);calls[#calls+1]='remove:'..k
        if canRemove and counts[k]>=n then counts[k]=counts[k]-n;return true end;return false
      end
      env.Player=function(id)assert(id==9);return player end
      function player:addItem(k,n)assert(k==5957 and n==1);counts[k]=counts[k]+n;calls[#calls+1]='native:'..k;return true end
      env.doPlayerAddItem=function()error('legacy award must never execute')end
      env.talkState={};env.talkUser=9
      local f=assert(load(callback,'@SandraCallback','t',env))()
      f(9,4,'ticket');f(9,4,'deposit')
      return counts[7636],counts[7635],counts[7634],counts[5957],counts[5952],table.concat(calls,';')
    end''')
    callback=start+actual_callback+'\nreturn creatureSayCallback'
    # Counts are legacy keys because existing bridge owns the original vial
    # conversion; native reward uses exact stock identity. No alteration of
    # original priority, price, focus, transcript, or inadequate-count path.
    cases=0
    for focused in (False,True):
      for a0,b0,c0 in ((100,0,0),(0,100,0),(0,0,100),(100,100,100),(99,0,0),(40,30,30),(0,0,0),(101,100,100)):
       for stock in (0,1):
        for poem in (0,1):
         result=probe(callback,focused,a0,b0,c0,stock,poem,True)
         source=[a0,b0,c0];calls=[];reward=stock
         if focused and max(source)>=100:
            i=next(i for i in range(3) if source[i]>=100)
            calls=[f'remove:{7636-j}' for j in range(i+1)]+['native:5957'];source[i]-=100;reward+=1
         assert result==(*source,reward,poem,';'.join(calls)),(result,source,calls)
         cases+=1
    assert cases==64
    print('PASS',cases,'exact stock ticket award and prior prices/focus/poem preservation; stock lottery byte-identical, no extra selector')

if __name__=='__main__':main()

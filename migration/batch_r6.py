"""Use the donor's registered item definitions and the original OTBM index only."""
import re

from angelion import HEADER, INDEX, LUA, lua_table
from batch_r5 import HELD, PARTIAL

USE='scripts/actions/others/doors.lua'
STEP='scripts/movements/others/closing_door.lua'
WINDOWS='data/actions/scripts/other/windows.lua'
DOORS='data/actions/scripts/other/doors.lua'
FOOD='data/actions/scripts/foods/food.lua'
IMPORT="local angelionDoors=dofile('data/angelion/quest_doors.lua')\n"
HOOKS={
    USE:('function questDoor.onUse(player, item, fromPosition, target, toPosition, isHotkey)',
         'angelionDoors.use(player,item,fromPosition)'),
    STEP:('function closingDoor.onStepIn(creature, item, position, fromPosition)',
          'angelionDoors.step(creature,item,position,fromPosition)'),
}


def extend(base,rel):
    marker,call=HOOKS[rel]
    assert base.count(marker)==1 and IMPORT not in base
    return IMPORT+base.replace(marker,marker+'\n\tlocal handled='+call+'\n\tif handled~=nil then return handled end')


def doors(port):
    # Exclude any XML-owned AID (arena, vocations, etc.) even when the item
    # type also appears in specialDoors. Unrelated AID 100 objects stay native.
    source=port.source(DOORS)
    assert 'item.actionid == 100 or (item.actionid ~= 0 and getPlayerStorageValue(cid, item.actionid) > 0)' in source
    table=re.search(r'specialDoors = \{([^}]+)\}',port.source('data/lib/000-constant.lua'))[1]
    special={int(n) for n in re.findall(r'\d+',table)}
    xml={e['number'] for e in port.events if e['file']==DOORS and e['selector']=='id'}
    assert special<=xml
    target=(port.target/'lib/core/doors.lua').read_text('utf8')
    native=target.split('QuestDoorTable = {',1)[1].partition('\n}')[0]
    pairs={int(a):int(b) for a,b in re.findall(r'closedDoor = (\d+), openDoor = (\d+)',native)}
    mapped={port.ids[n]:port.ids[n+1] for n in special}
    assert set(mapped)-pairs.keys()=={5745} and mapped[5745]==5746
    assert all(pairs[k]==v for k,v in mapped.items() if k!=5745)
    claimed={e['number'] for e in port.events if e['selector']=='aid' and e['kind'] in ('Use','StepIn')}
    uids={tuple(p) for rows in INDEX['uid'].values() for p,_ in rows}
    locations={}
    for selector,rows in INDEX['aid'].items():
        aid=int(selector)
        if aid in claimed or aid==0:
            continue
        for pos,cid in rows:
            if cid not in mapped or tuple(pos) in uids:
                continue
            key=','.join(map(str,pos))
            assert key not in locations
            locations[key]=[aid,cid,mapped[cid]]
    assert len(locations)==110 and sum(a==100 for a,_,_ in locations.values())==94
    assert locations['33269,32446,12']==[36205,5131,5132]
    assert locations['32084,32776,11']==[100,5745,5746]
    port.output('angelion/quest_doors.lua',HEADER+'local locations='+lua_table(locations)+'\n'+
                (LUA/'quest_doors.lua').read_text('utf8'))
    for rel in HOOKS:
        base=(port.data/rel if rel==USE else port.target/rel).read_text('utf8')
        port.output(rel,extend(base,rel))
    return locations


def audit(port,previous):
    batch={path:dict(before=entry['after'],detail=entry['detail'])
           for path,entry in previous.items() if entry['after'] in HELD|PARTIAL}
    assert len(batch)==44
    source=port.source(WINDOWS)
    pairs={int(k):int(v) for k,v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',source)}
    selectors={r['number']:r for r in port.events if r['file']==WINDOWS}
    assert len(pairs)==60 and selectors.keys()-pairs.keys()=={5305} and not pairs.keys()-selectors.keys()
    assert selectors[5305]['client']==5304 and not selectors[5305].get('installed')
    windows={port.ids[k]:port.ids[v] for k,v in pairs.items()}
    assert len(windows)==60 and all(windows[v]==k for k,v in windows.items())
    assert all(selectors[k].get('native')=='data/scripts/actions/others/windows.lua' for k in pairs)
    # The extra XML selector is an explicit no-op in the old handler. It has
    # no window transform and is tested separately in both Lua environments.
    port.files[WINDOWS]='Selector nativo'
    batch[WINDOWS]['detail']='60 transformaciones nativas en ambos sentidos. El ServerID 5305 devuelve false en el Lua original y la barandilla 5304 queda sin registro.'
    batch[DOORS]['detail']+=' Se verifican 110 puertas de misión. Se conservan las demás categorías nativas.'
    batch[FOOD]['detail']+=' Cuatro alimentos y la vela usan la API de TFS. Los seis helados conservan la duración nativa.'
    for path,row in batch.items():
        row['after']=port.files[path]
    return dict(files=batch,windows=windows,doors=doors(port))

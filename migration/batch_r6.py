"""Use the donor's registered item definitions and the original OTBM index only."""
import re
import xml.etree.ElementTree as ET
from collections import Counter

from angelion import HEADER, INDEX, LUA, lua_table, source_name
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
    # Quest doors immediately beside a 3501 mailbox. The fourth field pins
    # the mailbox position, checked independently against the packaged OTBM.
    # Three have no AID and 11248 is outside the donor's specialDoors list.
    postal={
        (32615,31435,7):(100,5289), (32448,31965,10):(100,5104),
        (32459,31965,10):(100,5104), (32453,31975,10):(100,5113),
        (32455,31975,10):(100,5113), (32535,31970,7):(0,1644),
        (32423,32096,15):(100,5104), (32059,32733,13):(0,5289),
        (33201,31064,9):(0,9874), (33076,31212,7):(100,11248),
        (32962,31487,6):(100,8261), (33271,31657,8):(100,5104),
        (32971,31778,7):(100,1642), (33083,32185,8):(100,5104),
        (32995,32447,7):(100,5104), (32008,32863,5):(100,5289),
        (32386,32951,7):(100,5289),
    }
    for (x,y,z),(aid,cid) in postal.items():
        key=f'{x},{y},{z}'
        assert (x,y,z) not in uids and aid not in claimed
        entry=locations.setdefault(key,[aid,cid,pairs[cid]])
        assert entry==[aid,cid,pairs[cid]]
        if aid:
            assert [[x,y,z],cid] in INDEX['aid'][str(aid)]
        entry.append([x-1,y,z] if cid in (9874,11248,1642) else
                     [32454,y,z] if cid==5113 else [x,y-1,z])
    # Only these three 3508 boxes match both a published Royal Mailbox
    # location and an adjacent, identified quest door in the original map.
    for key,cid,box in (
        ('32148,31122,11',7049,[32147,31122,11]),
        ('32101,31264,7',7040,[32101,31263,7]),
        ('31921,32652,8',5122,[31921,32651,8]),
    ):
        assert locations[key]==[100,cid,pairs[cid]]
        locations[key].append(box)
    assert len(locations)==114
    port.output('angelion/quest_doors.lua',HEADER+'local locations='+lua_table(locations)+'\n'+
                (LUA/'quest_doors.lua').read_text('utf8'))
    for rel in HOOKS:
        base=(port.data/rel if rel==USE else port.target/rel).read_text('utf8')
        port.output(rel,extend(base,rel))
    return locations


def check_reserve(port,batch):
    held={p:e for p,e in batch.items() if e['before'] in HELD}
    assert Counter(e['before'] for e in held.values())=={
        'Compilado sin anclaje':23,'Compilado sin XML':13,'Sin XML activo':4}
    # Include nested raid scripts and NPC root nodes. Resolve full relative
    # paths so Sell/food.lua is not counted as the consumables callback.
    references=set()
    groups={p.split('/')[1] for p in held}
    for path in port.names:
        parts=path.split('/')
        if not (path.endswith('.xml') and len(parts)>=3 and parts[0]=='data' and parts[1] in groups):
            continue
        prefix=f'data/{parts[1]}/scripts/'
        for node in ET.fromstring(port.source(path)).iter():
            rel=source_name(node)
            if rel:
                rel=rel.lower().replace('\\','/').removeprefix(prefix).removeprefix('scripts/')
                references.add(prefix+rel)
    for path,row in held.items():
        events=[e for e in port.events if e['file']==path]
        if row['before']=='Compilado sin anclaje':
            assert path.lower() in references and events,path
            for e in events:
                assert e['status']=='Sin anclaje' and not e['anchors'] and not e.get('installed')
                assert str(e['number']) not in INDEX[e['selector']],path
                assert (port.destination/e['reserve']).is_file()
            row['source']=', '.join(f"{e['kind']} {e['selector'].upper()} {e['number']}" for e in events)
            row['detail']=re.sub(r'^Sin activar · .*? · ','',row['detail'])
        else:
            assert path.lower() not in references and not events,path
            assert (port.destination/'reserve'/path).is_file(),path
            row['source']='Sin XML'
    # Literal references are evidence of a consumer, not proof of a grant.
    # R5 separately checks the parsed task table for indirect boss permits.
    found={k:set() for k in (10006,83422,14505,14506,16693,16730)}
    for path in port.files:
        for k in re.findall(r'\b(10006|83422|14505|14506|16693|16730)\b',port.source(path)):
            found[int(k)].add(path.lower())
    last='data/actions/scripts/quests/lastdoor.lua'
    finish='data/movements/scripts/poilast.lua'
    assert found[10006]=={last,finish} and found[83422]=={finish}
    assert '5999' not in INDEX['uid'] and 'item.uid == 5999' in port.source(last)
    for path in (last,finish):
        assert [int(x) for x in re.findall(r'getPlayerStandageValue\(cid,(\d+)\)',port.source(path))]==list(range(10001,10009))
        held[path]['detail']+=' Ningún otro Lua menciona 10006. El módulo rechaza el acceso incluso con los siete tronos.'
    shortcut=port.source('data/actions/scripts/other/skrot_poidrzwi.lua')
    assert re.findall(r'local storage\d = (\d+)',shortcut)==['10001','10002','10003','10004','10005','10007','10008']
    for uid,old,name in [(14505,16693,'revange'),(14506,16730,'demodras')]:
        path='data/movements/scripts/task/'+name+'.lua'
        assert found[uid]=={'data/movements/scripts/tasks.lua'} and found[old]=={path}
        held[path]['detail']+=' Ninguna de las 30 tareas concede este UID.'
    for npc in ('Palimuth','Azerus'):
        code=port.source(f'data/npc/scripts/{npc}.lua')
        assert all(f'setPlayerStorageValue(cid, {k},' in code for k in (102500,58266))
    held['data/actions/scripts/other/yalahar drzwi.lua']['detail']=(
        'Palimuth y Azerus escriben 102500 y 58266. La puerta exige 102500 y falta el AID físico 58266.')
    held['data/creaturescripts/scripts/enter.lua']['detail']='Anuncio de conexión del personal sin registro Login.'


def audit(port,previous):
    batch={path:dict(before=entry['after'],detail=entry['detail'])
           for path,entry in previous.items() if entry['after'] in HELD|PARTIAL}
    assert len(batch)==44
    check_reserve(port,batch)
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
    batch[DOORS]['detail']='114 puertas verificadas offline, incluidas 20 junto a buzones. Quedan fuera 5747 (tierra), 8267 y 8268 (muros) y 9569 (ventana). Otras categorías conservan su lógica nativa.'
    batch[FOOD]['detail']='Cuatro alimentos y la vela usan la API de TFS. Los seis helados conservan la duración nativa. El 8040 es una armadura y queda excluido.'
    for path,row in batch.items():
        row['after']=port.files[path]
    return dict(files=batch,windows=windows,doors=doors(port))

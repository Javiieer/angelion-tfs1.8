"""Match stale XML numbers to verified sources without introducing additional registrations."""
import re
from angelion import INDEX, LUA, lua_table

# Old AID -> (UID in the OTBM, chest location, client item, old storage)
LIGHTHOUSE = {
    12901: (46574, [32225,32265,10], 3305, 5601),
    12902: (46575, [32226,32265,10], 3421, 5600),
}
# Legacy entrance -> (current room UID, return portal inside the room, landing tile outside)
ROOMS = {
    16335: (14505,[32888,32578,4],[32876,32583,7]),
    16337: (14004,[32457,31992,9],[32451,31988,9]),
    16339: (14005,[31974,32896,0],[31976,32853,1]),
    16340: (14003,[33028,32429,12],[33045,32439,11]),
    16345: (14506,[32748,32286,10],[32770,32290,10]),
    16350: (14002,[32842,32666,11],[32842,32659,11]),
}
BANUTA = {62375:[32886,32632,11],62376:[32892,32632,11],62377:[32858,32666,9]}


def shortcut(code):
    for aid,(x,y,z) in BANUTA.items():
        if f'[{aid}] = {{{{x={x}, y={y}, z={z}}}' not in code:
            raise ValueError(f'Unexpected Banuta destination for {aid}')
    assert 'getPlayerStorageValue(cid, 62378) == 1' in code
    return 'local destinations='+lua_table(BANUTA)+'\n'+(LUA/'banuta.lua').read_text('utf8')


def lighthouse_config():
    return {uid:[pos,gift,key] for uid,pos,gift,key in LIGHTHOUSE.values()}


def reconcile(port):
    from reserve import position
    def find(kind,selector,number):
        entry,=[e for e in port.events if (e['kind'],e['selector'],e['number'])==(kind,selector,number)]
        return entry

    def link(old,owner,description,status):
        assert old['status']=='Sin anclaje' and owner['status']=='RevScript'
        old.update(status=status,reason=description,coveredBy=owner['file'])
        port.files[old['file']]=status
        port.batch_r4[old['file']]=description

    generic=find('Use','aid',2000)
    for aid,(uid,pos,gift,key) in LIGHTHOUSE.items():
        row=find('Use','aid',aid)
        assert INDEX['uid'][str(uid)]==[[pos,2472]] and [pos,2472] in generic['anchors']
        assert not any(e['selector']=='uid' and e['number']==uid for e in port.events)
        src=port.source(row['file'])
        assert port.ids[int(re.search(r'item\s*=\s*(\d+)',src)[1])]==gift
        assert int(re.search(r'storage\s*=\s*(\d+)',src)[1])==key
        link(row,generic,f"Lighthouse · AID antiguo {aid} · AID 2000 y UID {uid} en {'/'.join(map(str,pos))} · premio {gift} · storage {key}",'Anclaje recuperado')

    shortcut_row=find('StepIn','aid',62375)
    old=find('StepIn','aid',32772)
    assert position(port.source(old['file']),'hss')==BANUTA[62375]
    assert shortcut_row['anchors']==[[[32890,32632,11],1949]]
    assert find('Use','id',10523)['client']==9606
    link(old,shortcut_row,'Banuta · el AID anterior 32772 comparte destino con 62375 en 32890/32632/11. Se exige el permiso 62378.','Variante cubierta')

    data=port.source('data/movements/scripts/tasks.lua').partition('local function getCreaturesInArea')[0]
    rooms=port.lua.execute(data+'\nreturn teleports')
    for aid,(uid,inside,outside) in ROOMS.items():
        old=find('StepIn','aid',aid)
        current=find('StepIn','uid',uid)
        room=rooms[uid]
        pos,cid=current['anchors'][0]
        assert len(current['anchors'])==1 and cid==1949 and pos[2]==outside[2]
        assert abs(pos[0]-outside[0])+abs(pos[1]-outside[1])==1
        code=port.source(old['file'])
        assert position(code,'thaiss')==outside
        name=re.search(r'boss\s*=\s*"([^"]+)"',code)[1].replace('nexious','noxious')
        assert name in [v.lower() for v in room.monsters.values()]
        for point in [inside,position(code,'thais')]:
            assert all(room['from'][axis]<=n<=room.to[axis] for axis,n in zip('xyz',point))
        entry='/'.join(map(str,pos))
        exit_pos='/'.join(map(str,inside))
        detail=f'{name.title()} · AID anterior {aid} · UID {uid} en {entry} · salida {exit_pos}'
        if uid>=14500:
            port.batch_r4[old['file']]=detail+f' · Falta una fuente comprobada para el permiso {uid}.'
            continue
        task,=[i for i,t in port.quests.items() if t.get('boss')==uid]
        link(old,current,detail+f' · tarea {task} · permiso {uid+100}. Se conserva la selección de jefe de tasks.lua.','Variante cubierta')

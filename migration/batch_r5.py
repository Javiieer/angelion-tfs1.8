"""Reconcile R4's 44 held and four partial sources. Never add an inferred binding."""
import json
import re
import xml.etree.ElementTree as ET

from angelion import ROOT, INDEX
from reserve import position

HELD={'Compilado sin anclaje','Compilado sin XML','Sin XML activo'}
PARTIAL={'Parcial','Selectores válidos'}


def audit(port):
    rows={p:dict(before=status,detail=port.batch_r4[p])
          for p,status in port.files.items() if status in HELD|PARTIAL}
    assert len(rows)==48 and sum(x['before'] in HELD for x in rows.values())==44
    registry=json.loads((ROOT/'docs/registry-1.8.json').read_text('utf8'))

    def native(rel,kind,key,expected,markers,detail):
        path=port.names['data/'+rel+'.lua']
        assert rows[path]['before']=='Compilado sin XML'
        owner=registry[kind][str(key)]
        assert owner=='data/scripts/'+expected+'.lua'
        assert not (port.destination/owner).exists(),owner
        source=(port.target/owner.removeprefix('data/')).read_text('utf8')
        assert all(marker in source for marker in markers),owner
        assert not any(e.get('installed') and e.get('client')==key and e['kind'].lower()==kind
                       for e in port.events)
        assert not any(e.get('installed') and e['kind']==kind and e['value']==key for e in port.native)
        port.files[path]='Variante nativa'
        rows[path].update(native=owner,selector=str(key),detail=detail)

    assert 'KABOOOOOOOOOOM!' in port.source('data/actions/scripts/other/present.lua')
    native('actions/scripts/other/present','use',906,'actions/others/explosive_present',
           ('explosivePresent:id(906)','KABOOOOOOOOOOM!','item:remove()','explosivePresent:register()'),
           'Regalo explosivo 906. TFS muestra fuego en el jugador y consume el regalo.')
    assert port.ids[7655]==306 and port.ids[7665]==316
    plant=port.source('data/movements/scripts/pythius1.lua')
    assert 'tileitem.itemid == 7655' in plant and 'tileitem.itemid+10' in plant
    native('movements/scripts/pythius1','additem',306,'movements/others/seeds',
           ('moveevent:id(306)','moveevent:tileItem(true)','moveitem:getId() == 647','tileitem:transform(316)','moveevent:register()'),
           'Maceta 306 a 316. TFS acepta solo semillas 647. El nombre del archivo no corresponde al jefe.')
    for element,vocation,words,num in [('energy','sorcerer','exori gran vis',151),('ice','druid','exori gran frigo',152)]:
        stem='strong '+element+' strike'
        source='spells/scripts/attack/'+stem
        damage='COMBAT_'+element.upper()+'DAMAGE'
        assert damage in port.source('data/'+source+'.lua')
        native(source,'words',words,'spells/attack/'+vocation+'/'+stem.replace(' ','_'),
               (damage,f'spell:id({num})',f'spell:name("{stem.title()}")',f'spell:words("{words}")','spell:register()'),
               f'{stem.title()} · {words} · ID {num}. Se mantienen las fórmulas y restricciones nativas.')

    # Distinguish the actual map spawn from a separate amulet-triggered summon.
    spawns=ET.parse(ROOT/'artifacts/spawn.xml')
    def spawn(tag,name):
        (area,actor),=[(a,m) for a in spawns.iter('spawn') for m in a.findall(tag)
                       if m.get('name').lower()==name.lower()]
        return [int(area.get('center'+axis))+int(actor.get(axis)) for axis in 'xy']+[int(area.get('centerz'))]
    assert spawn('monster','Koshei The Deathless')==[33271,32406,12]
    assert spawn('npc','A Sweaty Cyclops')==[32698,31674,3]
    monster=(port.target/'monsters/bosses/koshei_the_deathless.lua').read_text('utf8')
    assert 'monster.corpse = 7538' in monster and 'monster.corpse = 6028' in (port.target/'monsters/undeads/lich.lua').read_text('utf8')
    assert port.ids[8266]==7532 and port.ids[6028]==6028
    assert all(str(n) not in INDEX['aid'] for n in (21190,21191))
    assert not any(x.get('boss') in (14505,14506) for x in port.quests.values())
    assert all(str(n) not in INDEX['uid'] for n in range(5045,5049))
    paradox=port.source('data/actions/scripts/paradox_actions/paradox_reward.lua')
    assert re.findall(r'item.uid == (\d+)',paradox)==['5045','5046','5047','5048']
    plates=port.source('data/movements/scripts/paradox_movements/paradox_questroom.lua')
    for i,label in enumerate(('phoenixegg','gold','talons','wand')):
        assert position(plates,label)==[32477+i,31900,1]
        assert len(INDEX['aid'][str(11006+i)])==3

    reasons={
        'Koshei the Deathless':'AID 21190/21191 ausentes. El spawn de 33271/32406/12 ya crea al jefe. Falta un disparador de entrada sin duplicar el spawn.',
        'paradox_reward':'Falta vincular los cuatro cofres sin UID con sus premios. Las placas indican huevo, oro, talons y varita. El Lua ofrece talons, oro, varita y llave. Los AID 9901–9904 quedan sin entrega.',
        'revange':'UID 14505 en 32877/32583/7. Falta la concesión del permiso 14505. La variante antigua pide 16693 y marca 16694.',
        'demodras':'UID 14506 en 32769/32290/10. Falta la concesión del permiso 14506. La variante antigua pide 16730 y marca 16733.',
        'lastdoor':'Faltan registro y UID 5999. El Lua exige ocho marcas y el perfil POI conserva siete tronos.',
        'poilast':'Falta la casilla de llegada, la octava marca y el uso confirmado de 83422.',
        'skrot_poidrzwi':'Falta la puerta AID 61133 para el atajo de POI.',
        'czerwone drzwi':'Falta puerta con AID 42261. La orientación sola no identifica una puerta.',
        'yalahar drzwi':'Falta la puerta AID 58266. El Lua exige 102500, distinto del progreso 58266 de Azerus y Palimuth.',
        'holyicon':'Falta el UID 7232 de origen. 32716/32347/7 es el destino con coste de un icono.',
        'pythius':'Falta el AID 14061 de origen. El destino 32578/31405/15 difiere del portal de entrada vigente.',
        'rokbridge':'Faltan los UID 10300–10303. El mapa actual asigna Rookgaard a la ciudad 6 y el Lua indica 15.',
        'fishin2g':'Sin selector XML. Las cañas 3483 y 9306 tienen manejadores. Las probabilidades y la tabla incompleta de botín no permiten sustituirlos.',
        'enter':'Falta registro Login y autorización para anunciar conexiones de personal.',
        'raidevent':'Ejemplo sin incursión ni intervalo definidos.',
        'bantime':'Faltan palabra y registro del comando. El ban nativo tiene otra duración.',
    }
    for path,entry in rows.items():
        stem=path.rsplit('/',1)[1][:-4]
        if stem in reasons:
            entry['detail']=reasons[stem]
        elif '/dcq/teleport_tower' in path:
            dest='/'.join(map(str,position(port.source(path),'pos')))
            entry['detail']+=f' · {dest} es destino. Falta el origen del viaje de pago.'
        elif '/spells/' in path and 'native' not in entry:
            entry['detail']='Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.'
        entry['after']=port.files[path]
    return rows

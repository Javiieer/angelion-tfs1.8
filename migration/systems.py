"""Server events, NPC-derived commands and registrations held outside the active map."""
from pathlib import Path
import re
import xml.etree.ElementTree as ET


def install(port):
    from encounters import install as install_encounters
    install_encounters(port)
    from check_encounters import check_encounters
    check_encounters(port.data, port.target)
    from angelion import HEADER,LUA,lua_table,source_name,write
    def emit(name,source=''):
        rel='scripts/angelion/'+name+'.lua'
        port.output(rel,HEADER+source+(LUA/(name+'.lua')).read_text('utf8'))
        return rel
    original=port.source('data/talkactions/scripts/addondoll.lua')
    def looks(gender):
        section=original.split('local '+gender+'Outfits',1)[1].split('local ',1)[0]
        return {n:int(i) for n,i in re.findall(r'\["([^"]+)"\]\s*=\s*\{(\d+)\}',section)}
    female,male=looks('female'),looks('male')
    both={k:[v,male[k]] for k,v in female.items() if k in male}
    assert len(both)>=12
    commands=emit('player_commands','local looks='+lua_table(both)+'\n')
    allowed={int(node.get('looktype')):True for node in ET.parse(port.target/'XML/outfits.xml').iter('outfit')
             if node.get('looktype') and node.get('enabled')!='no'}
    staff=emit('admin','local allowed='+lua_table(allowed)+'\n')
    staff_words=set(re.findall(r'^command\("([^"]+)"',(LUA/'admin.lua').read_text('utf8'),re.M))
    alias={}
    for name,old,new in [('player/house_system/leavehouse','!leavehouse','alana som'),
                         ('god/spawn/place_npc','/s','/n')]:
        filename='scripts/talkactions/'+name+'.lua'
        code=(port.target/filename).read_text('utf8')
        before=f'TalkAction("{old}")'
        assert code.count(before)==1
        port.output(filename,code.replace(before,f'TalkAction("{old}","{new}")'))
        alias[new]=filename
    for row in port.native:
        word=row['value']
        if row['kind']!='talk': continue
        if word in staff_words:
            assert not row.get('native')
            row['installed']=staff
            port.files[row['file']]='Comando GM'
        if word in ('!aol','!changender','!addon') or word in alias:
            row['installed']=alias.get(word,commands)
            port.files[row['file']]='Comando'
        if word in ('!pvp','!q','!spell'):
            row['installed']='scripts/angelion/commands.lua'
    rel='scripts/eventcallbacks/player/default_onReportBug.lua'
    handler=(port.target/rel).read_text('utf8')
    assert handler.count('file:close()')==1
    port.output(rel,handler.replace('file:close()',"""file:close()
    local id=(tonumber(kv.get("angelion.reports.latest")) or 0)+1
    local entry=string.format("#%d %s %s (%d,%d,%d) %s",id,os.date("%Y-%m-%d %H:%M"),name,
        playerPosition.x,playerPosition.y,playerPosition.z,message:sub(1,1024))
    if kv.set("angelion.reports."..id,entry) then kv.set("angelion.reports.latest",id) end"""))
    port.files['data/creaturescripts/scripts/reportbug.lua']='Evento'
    port.files['data/raids/scripts/raidevent.lua']='Sin registro XML'
    # The item catalogue already registers these fields in C++, before RevScriptSys.
    # Registering them again neither replaces StepInField nor preserves its semantics.
    fire_fields = {2118, 2119, 2123, 2124}
    catalog = ET.parse(port.target / 'items/items.xml')
    for cid in fire_fields:
        handlers = catalog.findall(
            f"./item[@id='{cid}']/attribute[@key='script'][@value='moveevent']/"
            "attribute[@key='eventType'][@value='stepin']"
        )
        if len(handlers) != 1:
            raise ValueError(f'Firewalker: falta registro StepIn nativo único para ClientID {cid}')
    active_boots, inactive_boots = port.ids[9932], port.ids[9933]
    for cid, key, value in (
        (active_boots, 'fieldabsorbpercentfire', '90'),
        (active_boots, 'transformdeequipto', str(inactive_boots)),
        (inactive_boots, 'transformequipto', str(active_boots)),
    ):
        if catalog.find(f"./item[@id='{cid}']/attribute[@key='{key}'][@value='{value}']") is None:
            raise ValueError(f'Firewalker: configuración nativa inesperada de {key} en ClientID {cid}')
    fire_rows = [row for row in port.events if row['file']=='data/movements/scripts/firewalker.lua']
    if {row.get('client') for row in fire_rows} != fire_fields:
        raise ValueError('Firewalker: el registro heredado no coincide con el catálogo nativo')
    for row in port.events:
        if row['file']=='data/movements/scripts/firewalker.lua':
            row.update(native='items/items.xml', status='Motor C++')
            port.files[row['file']]='Motor C++'
        elif row['status'].startswith('Cotejar'):
            row['status']={
                'machine.lua':'Componente lateral sin operación definida',
                'food.lua':'8040 es velvet mantle, no comida',
                'windows.lua':'5304 es barandilla de piedra',
            }.get(Path(row['file']).name,'No es puerta estándar en el catálogo nuevo')
        elif row['status'].startswith('Función') and row['kind'] in ('Equip','DeEquip'):
            row['status']='Revisar equipo en el motor'
        elif row['status'].startswith('Función') and row['kind']!='Use':
            row['status']='Revisar campo en el motor'
    from catalog_events import catalog_events
    catalog_events(port, catalog)
    swaps={}
    for row in port.events:
        if row['kind']=='Use' and row['status']=='Función del motor, cotejar':
            target=port.ids[row['number']+(1 if row['file']=='increaseItemId' else -1)]
            if row['number']==3744:
                row['status']='Conflicto de catálogo entre 5024 y 2116'
                continue
            swaps[row['client']]=target
            row.update(installed='scripts/angelion/switches.lua',status='RevScript por ítem')
    emit('switches','local changes='+lua_table(swaps)+'\n')
    emit('lifecycle')
    for n in ('login','advancesave','PythiusTheRotten'):
        port.files['data/creaturescripts/scripts/'+n+'.lua']='Evento'
    for n in ('idle','mail','guildmotd','skullcheck'):
        port.files['data/creaturescripts/scripts/'+n+'.lua']='Motor C++'
    for n in ('save','clean'):
        port.files['data/globalevents/scripts/'+n+'.lua']='Programación del motor'
    stages=[]
    for name,offset in [('ZzaionGate',0),('ZzaionBosses',600000)]:
        for node in ET.fromstring(port.source('data/raids/scripts/'+name+'.xml')):
            entry={key:(int(val) if val.isdecimal() else val) for key,val in node.attrib.items()}
            entry['delay']+=offset
            if node.tag=='areaspawn':
                entry['monsters']=[[x.get('name'),int(x.get('amount'))] for x in node]
            stages.append(entry)
    roaming=port.source('data/globalevents/scripts/raidSystem.lua').partition('local function checkArea')[0]
    gates=port.source('data/globalevents/scripts/ZzaionRaid.lua').partition('local function checkGates')[0]
    gates=gates[gates.index('local gatePosTable'):]
    assert len(stages)==13 and roaming.count('boss =')==64
    emit('raids','local stages='+lua_table(stages)+'\nlocal '+roaming[roaming.index('raidTable ='):].strip()+'\n'+gates+'\n')
    labels=port.source('data/globalevents/scripts/napis.lua')
    texts=re.findall(r'x=(3\d{4}),\s*y=(3\d{4}),\s*z=(\d+).*?tekst\s*=\s*"([^"]+)"',labels)
    assert len(texts)==2
    places=[[int(x),int(y),int(z),label] for x,y,z,label in texts]
    port.output('scripts/angelion/signs.lua',HEADER+'local signs='+lua_table(places)+"""
local signsEvent=GlobalEvent("AngelionSigns")
function signsEvent.onThink()
    for _,entry in ipairs(signs) do
        local pos=Position(entry[1],entry[2],entry[3])
        Game.sendAnimatedText(entry[4],pos,35)
    end
    return true
end
signsEvent:interval(1000)
assert(signsEvent:register())""")
    port.files['data/globalevents/scripts/napis.lua']='Evento'
    for name in ('ZzaionRaid','raidSystem'):
        port.files['data/globalevents/scripts/'+name+'.lua']='Evento'
    # Keep the XML's chosen dialogue. Verify identical unused templates against
    # the default handler and report them as aliases, never as new active NPCs.
    default = 'data/npc/scripts/default.lua'
    sample = ' '.join(port.source(default).split())
    aliases = {}
    identical = port.lua.eval('function(a,b) return string.dump(assert(load(a)),true) == string.dump(assert(load(b)),true) end')
    assert port.files[default] == 'NPC XML'
    for path,status in port.files.items():
        if status=='Sin XML activo' and ' '.join(port.source(path).split()) == sample:
            # Require identical Lua bytecode as well, including constants.
            if identical(port.npc_script(path), port.npc_script(default)):
                aliases[path] = default
                port.files[path]='Plantilla compartida'
    port.aliases=aliases
    # Keep orphaned NPC files compiled and selectable without loading unused scripts into the server.
    for path,status in port.files.items():
        if status=='Sin XML activo':
            if path not in ('data/npc/scripts/bootmaker.lua','data/npc/scripts/oracle.lua'):
                write(port.destination/'reserve'/path,port.npc_script(path))
        elif status=='Pendiente' and ('/lib/' in path):
            text=re.sub(r'--[^\n]*','',port.source(path)).strip()
            port.files[path]='Biblioteca sin código' if not text else 'Biblioteca heredada'
    for name in ('001-class','002-wait','004-database','011-string','012-table','031-vocations',
                 '032-position','033-ip','034-exhaustion','051-storages','101-war'):
        path='data/lib/'+name+'.lua'
        assert port.files[path]=='Biblioteca heredada'
        port.files[path]='Biblioteca adaptada'
    for group in ('actions','movements','talkactions','spells','weapons','creaturescripts','globalevents'):
        bindings=set()
        for node in ET.fromstring(port.source(f'data/{group}/{group}.xml')):
            script=source_name(node)
            if script:
                bindings.add(f'data/{group}/scripts/{script}'.lower())
        for path,status in port.files.items():
            if path.startswith('data/'+group+'/scripts/') and status=='Pendiente' and path.lower() not in bindings:
                port.files[path]='Sin registro XML'

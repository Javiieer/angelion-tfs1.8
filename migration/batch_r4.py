"""Resolve dormant scripts against the packaged map and the target's registrations."""
import json
import re
import xml.etree.ElementTree as ET
from angelion import ROOT, HEADER


def machine_pairs():
    result = {}
    for x,y,z,cid in json.loads((ROOT/'migration/machines.json').read_text('utf8')):
        vertical = cid in (844,848)
        nx,ny = x+int(not vertical),y+int(vertical)
        base = cid if cid<846 else cid-4
        assert base in (842,844)
        result[f'{x},{y},{z}'] = [base,nx,ny,1]
        result[f'{nx},{ny},{z}'] = [base+1,x,y,-1]
    assert len(result)==182
    return result


def migrate(port):
    batch = port.batch_r4 = {}
    def record(path, status, reason):
        assert path in port.files and path not in batch, path
        batch[path] = reason
        port.files[path] = status

    def require(rel,*markers):
        content=(port.target/rel).read_text('utf8')
        for marker in markers:
            if marker not in content:
                raise ValueError(f'Falta {marker} en {rel}')
        return content

    # Patch the lever handler instead of intercepting every item on the same tile.
    rel='scripts/actions/others/transforms.lua'
    native=require(rel,'[2772] = 2773','[2773] = 2772')
    line='local transformIds = transformItems[item:getId()]'
    assert native.count(line)==1
    port.output(rel,"local rookBridge=dofile('data/angelion/rook_bridge.lua')\n"+native.replace(
        line,'local result=rookBridge(item,fromPosition)\n\tif result~=nil then return result end\n\t'+line))
    row,=[e for e in port.events if e['file'].endswith('/other/rats.lua')]
    assert row['number']==1133 and row['status']=='Sin anclaje'
    row.update(status='Por posición', installed=rel, anchors=[[[x,32204,8],2773] for x in (32098,32104)],
               reason='AID ausente. Palancas 2772/2773 por posición')
    record(row['file'],'Por posición','Palancas sin AID en 32098/32204/8 y 32104/32204/8. Se comprueban los tres tramos.')
    assert all(port.ids[sid]==842+sid-7911 for sid in range(7911,7919))
    record('data/actions/scripts/machine.lua','Registrado por ítem',
           'Ocho piezas de 91 máquinas. Solo la de 33268–33269/31830/10 permite el viaje.')
    # The donor XML selects non-food and scenery. Reject changes to this set.
    names={}
    for node in ET.parse(port.target/'items/items.xml').iter('item'):
        first=int(node.get('id',node.get('fromid','0')))
        for cid in range(first,int(node.get('toid',first))+1):
            names.setdefault(cid,node.get('name'))
    for suffix, invalid in [
        ('foods/food.lua',{8040:'velvet mantle'}),
        ('other/windows.lua',{5304:'white stone railing'}),
        ('other/doors.lua',{5747:'earth pile',8267:'stone wall',8268:'stone wall',9569:'limestone window'}),
    ]:
        path='data/actions/scripts/'+suffix
        events=[e for e in port.events if e['file']==path and e['selector']=='id']
        held=[e for e in events if not e.get('installed') and not e.get('native')]
        assert {e['client'] for e in held}==set(invalid)
        definitions=port.source(path)
        if suffix=='other/doors.lua':
            definitions+='\n'+port.source('data/lib/000-constant.lua')
        for e in held:
            assert not re.search(r'(?<!\d)'+str(e['number'])+r'(?!\d)',definitions), e
            cid=e['client']
            assert names[cid]==invalid[cid]
            e['status']='Excluido por catálogo · '+invalid[cid]
        record(path,'Selectores válidos','Usos compatibles. Excluidos '+', '.join(f'{k} ({v})' for k,v in invalid.items())+'.')

    record('data/talkactions/scripts/notations.lua','Comando GM',
           '/notations lee las últimas 20 entradas KV de la cuenta por mundo. Lectura de bans en un solo mundo.')
    record('data/talkactions/scripts/gamemaster.lua','Parcial',
           '/cliport ya es nativo. /squelch requiere un filtro anterior al envío de mensajes privados en C++.')
    require('scripts/globalevents/startup.lua','players_online','guild_wars','world_id')
    require('scripts/globalevents/guild_war_expire.lua','ended','status','world_id')
    record('data/globalevents/scripts/start.lua','Programación del motor',
           'startup.lua limpia jugadores y guerras pendientes al iniciar, sin esperar 48 h. guild_war_expire.lua cierra las vencidas.')

    # Never load a second NPC system.
    require('npc/lib/npc.lua','npcsystem/npcsystem.lua','function msgcontains','function doNpcSellItem')
    require('npc/lib/npcsystem/npcsystem.lua','function NpcSystem.parseParameters','keywordhandler.lua','npchandler.lua','modules.lua')
    for name,marker in [('keywordhandler','function KeywordNode:new'),('npchandler','function NpcHandler:greet'),
                        ('modules','function ShopModule:addBuyableItem')]:
        require('npc/lib/npcsystem/'+name+'.lua',marker)
    for name in ('main','npcsystem','keywordhandler','npchandler','modules'):
        record('data/npc/lib/npcsystem/'+name+'.lua','Biblioteca nativa',
               'El perfil XML usa el cargador y las clases de data/npc/lib/npcsystem de TFS 1.8.')
    require('lib/compat/compat.lua','function doSetItemActionId','function isPremium','function doSummonCreature','function isCorpse')
    require('scripts/lib/register_actions.lua','function destroyItem(player, target, toPosition)')
    for path,text in {
        'npc/lib/npcsystem/queue':'Cola por instancia que descarta jugadores desconectados y duplicados.',
        'npc/lib/npc':'NpcSystem, tienda, posición y distancia al NPC en el entorno de Angelion.',
        'lib/000-constant':'Constantes del motor y tablas de pesca y encantamiento en ServerID original.',
        'lib/050-function':'Nombres, propiedades de objetos, posición, vocación y grupo.',
        'lib/100-compat':'Alias de diálogo, posición y storage en el entorno privado de cada script.',
        'actions/lib/actions':'Listas de herramientas y adaptador de destroyItem al jugador y objeto de TFS.',
        'spells/lib/spells':'19 áreas de combate originales disponibles localmente sin sustituir las globales.',
    }.items():
        record('data/'+path+'.lua','Biblioteca adaptada',text)
    areas=port.source('data/spells/lib/spells.lua')
    tools=port.source('data/actions/lib/actions.lua').split('function destroyItem',1)[0]
    assert len(re.findall('^AREA[A-Z_0-9]+ =',areas,re.M))==19
    port.output('angelion/patterns.lua',HEADER+'return function(_ENV)\n'+tools+areas+'\nend')
    for path,status in port.files.items():
        if status=='Biblioteca sin código':
            assert not re.sub(r'--[^\n]*','',port.source(path)).strip()
            record(path,status,'Archivo vacío o formado por comentarios.')
    resolve_variants(port,record,require)


def resolve_variants(port,record,require):
    registry=json.loads((ROOT/'docs/registry-1.8.json').read_text('utf8'))
    def path(short):
        group,rel=short.split('/',1)
        return port.names['data/'+group+'/scripts/'+rel.lower()+'.lua']

    def variant(short,kind,ids,detail):
        src=path(short)
        assert port.files[src]=='Sin registro XML'
        refs=[]
        for cid in ids:
            ref=registry[kind][str(cid)]
            assert (port.target/ref.removeprefix('data/')).is_file()
            if ref not in refs:
                refs.append(ref)
        record(src,'Variante nativa',detail+' · '+', '.join(refs))

    for label,cids,detail in [
        ('other/partytrumpet',[6572],'Trompeta 6572 a 6573 con retorno por decay'),
        ('other/spellwand',[651],'Varita 651. Se conservan la protección y probabilidades de TFS'),
        ('other/spideregg',[233],'Huevo 233. El motor omite la invocación de Giant Spider al sacar 100'),
        ('other/stuffeddragon',[6566],'Dragón 6566 con las frases y efectos de TFS'),
        ('tools/skinning',[5908,5942],'Cuchillo y estaca con las tablas de TFS'),
        ('default',[3264,3265,3266],'Destrucción por arma según el catálogo nativo'),
    ]:
        variant('actions/'+label,'use',cids,detail)
    variant('movements/yellowpillow','stepin',[2397],'Almohada 2397, con exclusión de jugadores invisibles')
    for name in ('ranks','highscores'):
        variant('talkactions/'+name,'talk',['!rank'],'Clasificación disponible por !rank con filtros de TFS')
    require('scripts/creaturescripts/others/firstitems.lua','firstItems.onLogin','getLastLoginSaved','firstItems:register()')
    record(path('creaturescripts/firstitems'),'Variante nativa','FirstItems usa el equipo de TFS por vocación en el primer acceso. Se evita una segunda entrega.')
    record(path('talkactions/pvpinfo'),'Comando','!pvp info consulta las reglas de este mundo. La calavera negra reemplaza el antiguo límite de ban.')
    for word,source,marker,extra,detail in [
        ('!serverinfo','talkactions/vipinfo','-- Player Rates',
         'desc[#desc + 1] = fmt("Spawn rate: %s", configManager.getNumber(configKeys.RATE_SPAWN))',
         'Muestra la tasa de aparición sin anunciar una compra VIP inexistente.'),
        ('!uptime','globalevents/uptime','local uptime = getWorldUpTime()',
         'player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, #Game.getPlayers() .. " players online.")',
         'Tiempo y jugadores a petición del usuario. Sin inventar un intervalo de anuncios.'),
    ]:
        rel=registry['talk'][word].removeprefix('data/')
        original=require(rel,marker)
        assert original.count(marker)==1
        port.output(rel,original.replace(marker,extra+'\n\t'+marker))
        record(path(source),'Comando',word+' · '+detail)
    require('scripts/globalevents/record.lua','record.onRecord','record:register()')
    record(path('globalevents/record'),'Variante nativa','PlayerRecord anuncia el récord. No instala un segundo contador.')

    # Keep a single authoritative handler per map trigger, including already migrated quests.
    assert port.source(path('actions/quests/edron'))==port.source(path('actions/quests/fanfare'))
    assert port.source(path('actions/foods/Copy of veggie_casserole'))==port.source(path('actions/foods/veggie_casserole'))
    for label,kind,number,detail in [
        ('movements/1','StepIn',30025,'Carlin'),
        ('movements/2','StepIn',30029,'Darashia'),
        ('movements/3','StepIn',30024,"Ab’Dendriel"),
        ('movements/4','StepIn',30027,'Ankrahmun'),
        ('movements/paradox_movements/paradox_box','AddItem',11004,'Paradox, caja y escalera al colocar y retirar'),
        ('actions/other/grave','Use',39512,'Espejo de Bazir'),
        ('actions/quests/honeyFlowerRook','Use',1800,'Honeyflower del PR #10'),
        ('actions/quests/edron','Use',8441,'Fanfare, script idéntico con storage 30584'),
        ('actions/quests/verse','Use',33216,'El piano enseña los cuatro versos y conserva 6087–6090'),
        ('actions/foods/Copy of veggie_casserole','Use',9997,'Copia idéntica de la receta registrada'),
        ('actions/tools/sickle','Use',2405,'La hoz solo corta caña madura y crea el producto 5466'),
        ('actions/dcq/tp','StepIn',33227,'DCQ usa el portal del mapa. Se descarta el transformador sin destino'),
        ('movements/alterstp','StepIn',7801,'Los altares 7801–7805 ya tienen destinos locales en Thais y Venore'),
    ]:
        e,=[e for e in port.events if e['kind']==kind and e['number']==number and
            (e['selector']=='id' if number in (2405,9997) else e['selector']!='id')]
        assert e['status'] in ('RevScript','Paquete QA','RevScript por ítem'),e
        assert e['anchors'] or e.get('installed')
        src=path(label)
        assert port.files[src]=='Sin registro XML'
        record(src,'Variante cubierta',f"{detail} · {e['selector'].upper()} {number} · {e['file']}")
    for label in ('spell','spellsinfo'):
        assert any(e['value']=='!spell' and e.get('installed') for e in port.native)
        record(path('talkactions/'+label),'Variante cubierta','El comando !spell ya lista los hechizos del jugador.')
    for label,target,detail in [
        ('bootmaker','Aldo','Misma reparación de Soft Boots, mismo callback.'),
        ('oracle','The Oracle','Se conserva el oráculo de Isla del Destino. Varak, Rhyves y Jorvik no son ciudades de Angelion.'),
    ]:
        src=path('npc/'+label)
        owner=path('npc/'+target)
        assert port.files[owner]=='NPC XML'
        if label=='bootmaker':
            assert port.npc_script(src)==port.npc_script(owner)
        record(src,'Variante cubierta',detail+' · '+owner)


def finish(port):
    # Report dormant code separately from active registrations.
    for path,status in port.files.items():
        if status=='Compilado sin anclaje':
            rows=[e for e in port.events if e['file']==path and e.get('reserve')]
            assert rows
            message='Sin activar · '+', '.join(f"{e['kind']} {e['selector'].upper()} {e['number']}" for e in rows)
            if path.endswith('LavaLever.lua'):
                message+=' · En 32915/32215/15 ya está Infernatil 10286 y falta la segunda palanca.'
            elif path.endswith('paradox_reward.lua'):
                message+=' · Cuatro cofres vacíos sin UID en 32477–32480/31900/1. El Lua usa 5045–5048 y los premios difieren de las placas.'
            elif path.endswith('trainingmonk.lua'):
                from angelion import INDEX
                assert not any(str(i) in INDEX['uid'] for i in range(17000,17123))
                message+=' · Faltan las 123 plazas de entrenamiento con UID 17000–17122.'
            elif path.endswith('fanfare_quest.lua'):
                message+=' · AID 3520 identifica tres puertas de destino, no el cofre de la llave.'
            elif path.endswith('PythiusTheRotten_Exit.lua'):
                message+=' · El destino del original pertenece a otro mapa.'
        elif status=='Compilado sin XML':
            message='Callback independiente. Falta el registro XML original.'
            if path.endswith('key.lua'):
                message+=' El original dice llave pero entrega 400 monedas de cristal.'
        elif status=='Sin XML activo':
            message='Tienda sin NPC asignado.' if '/Sell/' in path else 'Variante sin activar. Los XML usan otra progresión.'
        else:
            continue
        port.batch_r4[path]=message
    from recovered import reconcile
    reconcile(port)
    assert len(port.batch_r4)==108, len(port.batch_r4)

"""Render the Angelion migration checklist from a checked QA build."""
from collections import Counter, defaultdict
import json
from pathlib import Path
import sys

from angelion import ROOT, STAGE, INDEX, write
from check_angelion import check

PORTED = {'Anclaje recuperado','Por posición','Biblioteca adaptada','NPC XML','RevScript','Lote previo','QA previo','Paquete QA','Cacerías','Arena','Portales','Registrado por ítem','Hechizo','Evento','Comando','Comando GM'}
NATIVE={'Variante nativa','Biblioteca nativa','Selector nativo','Palabras distintas','Motor C++','Programación del motor','Herramienta nativa con enfriamiento','Enfriamiento nativo'}
RESERVE={'Compilado sin anclaje','Compilado sin XML','Sin XML activo'}
PREVIOUS = {'Lote previo','QA previo','Paquete QA'}


def generate(out):
    check(out)
    data = json.loads((out/'report.json').read_text('utf8'))
    report = ROOT/'docs'
    stage = json.loads((STAGE.parents[1]/'actions-stage2-evidence.json').read_text('utf8'))
    old = {r['uid']: r for r in stage['rewards']}
    files = data['files']
    from route import produce
    from types import SimpleNamespace
    # Load donor sources directly from the packaged zip. The item map is from the same checked build.
    import zipfile
    from angelion import decode
    with zipfile.ZipFile(ROOT/'artifacts/datapack-original.zip') as archive:
        from lupa.lua55 import LuaRuntime
        ids=LuaRuntime().execute((out/'data/angelion/items.lua').read_text('utf8'))
        produce(SimpleNamespace(events=data['events'],ids=ids,source=lambda name:decode(archive.read(name))))
    grouped = defaultdict(Counter)
    for path, status in files.items():
        grouped[path.split('/')[1]][status] += 1
    grouped['Total'] = Counter(files.values())
    summary = ['# Checklist de Angelion en TFS 1.8 / 8.60', '',
        'El conteo usa archivos Lua de Giorox. Cada archivo se cuenta una sola vez aunque tenga varios selectores. '
        '«Adaptados» incluye los lotes previos. «Motor» identifica registros o funciones nativas con paridad jugable pendiente. «Compartidos» agrupa plantillas y variantes cubiertas por otro registro. «Reserva» queda fuera de data sin activación. «Otros» incluye seis archivos sin lógica y tres parciales, dos de ellos con selectores excluidos por catálogo. '
        'Un archivo adaptado puede conservar llamadas de compatibilidad de Mateuzkl.', '',
        '| Grupo | Originales | Adaptados | De ellos, previos | Motor | Compartidos | Reserva | Otros |',
        '|---|---:|---:|---:|---:|---:|---:|---:|']
    for group, counter in sorted(grouped.items(), key=lambda p: (p[0]=='Total',p[0])):
        done = sum(counter[k] for k in PORTED)
        previous = sum(counter[k] for k in PREVIOUS)
        native=sum(counter[k] for k in NATIVE)
        shared=counter['Plantilla compartida']+counter['Variante cubierta']
        reserve=sum(counter[k] for k in RESERVE)
        summary.append(f'| {group} | {counter.total()} | {done} | {previous} | {native} | {shared} | {reserve} | {counter.total()-done-native-reserve-shared} |')
    summary += ['', '[UID y AID con coordenadas, premios y storages](CHECK-UID-AID.md) · '
        '[Todos los Lua](CHECK-SCRIPTS.md) · [NPC y ofertas](CHECK-NPC.md) · '
        '[R7 · rutas y verificaciones](CAMBIOS-R7.md) · [60 orígenes y destinos](RUTAS-R7.md) · '
        '[Revisión de 44 Lua de R6](REVISION-R6.md) · [Pruebas y coordenadas de R6](CAMBIOS-R6.md) · '
        '[Revisión de 48 Lua de R5](REVISION-R5.md) · [Pruebas y coordenadas de R5](CAMBIOS-R5.md) · '
        '[Revisión de 108 Lua de R4](REVISION-R4.md) · [Pruebas y coordenadas de R4](CAMBIOS-R4.md) · [Cambios y pruebas R3](CAMBIOS-R3.md) · [Equipo y campos](MOVIMIENTOS-R3.md) · [Verificación offline R2](CAMBIOS-R2.md) · [Lista con coordenadas](RUTA-DOT.md) · [Excepciones](EXCEPCIONES-R2.md)', '',
        '- [x] Dobles de Lua. Nueve mecanismos temporizados, 18 controles de barreras, seis palancas de muros del PR #10 y cinco cambios de suelo.',
        '- [x] Dobles de Lua. Portales de DCQ, entrada de Pythius, Paradox, piedra de POI, espejo de Bazir y controles de acceso a comandos.',
        '- [x] R3 con dobles de Lua. Sam, Kroox, Rose, Aldo, cofres 64111, llaves, entradas y módulos en reserva. Verificación del contenido de tres cofres en el OTBM.',
        '- [x] R4 con dobles de Lua. Puente de Rookgaard, 91 máquinas, caña, comandos, cola de NPC, dos variantes de addons, ocho hechizos, Koshei, lava, Lighthouse, Banuta, doce placas de Paradox y permisos de jefe.',
        '- [x] R5 con dobles de Lua. Cíclope y amuleto de Koshei, caña mecánica, cuatro equivalencias nativas, accesos de jefes, Paradox y separación de perfiles Postman.',
        '- [x] R6 con dobles de Lua. 114 puertas, incluidas 20 postales, 60 transformaciones de ventana, cuatro alimentos, una vela, /cliport, POI y Paradox.',
        '- [x] R7 con dobles de Lua. 42 registros de movimiento, seis portales de Inquisition, palanca 6076 y tres mecanismos de Paradox.',
        '- [ ] Las verificaciones dentro del juego quedan a cargo del dueño.', '',
        '## Pruebas con dobles de la API de TFS', '',
        'Las casillas marcadas acreditan solo el comportamiento descrito en Lua 5.5. '
        'La partida en Astra, el guardado y la reconexión se comprueban por separado.', '',
        '- [x] [R8 · Brotherhood y Nightmare](CAMBIOS-R8.md). Dos maestros, dos puertas, seis palancas y tres documentos sin compartir progreso con las cacerías.',
        '- [x] Recompensas por UID y AID. Sin espacio, reintento, rechazo de posición errónea y segundo uso. '
        'Las elecciones compartidas cierran las demás opciones.',
        '- [x] Isla del Destino. Las tres armas de caballero comparten 61904 y respetan el 61905 antiguo.',
        '- [x] Pits of Inferno. Los siete tronos registran el avance en KV y el portal de Pumin exige 356 = 2.',
        '- [x] Arena de Svargrond. Tres niveles, diez encuentros cada uno y rechazo de una muerte ajena.',
        '- [x] Annihilator. Entrada de cuatro jugadores de nivel 100, seis demonios, bloqueo de sala ocupada y reinicio.',
        '- [x] Lazaran. La entrega del cráneo avanza 17935 de 2 a 3 solo si cabe.',
        '- [x] Ciudadanía. Las 14 casillas cambian la ciudad y el destino previsto.',
        '- [x] Banco. Confirmaciones de depósito y retiro con saldo simulado, sin repetir el depósito.',
        '- [ ] Inquisition. Probar los seis portales temporales, los gemelos y el vencimiento en el mapa completo.',
        '- [ ] Verificar en Astra cada recorrido, inventario lleno, segundo jugador y persistencia tras reconectar.',
        '- [ ] Validar diálogos, tiendas, transferencias, llaves, efectos, combate y temporizadores en QA.', '',
        '## Killing in the Name of…', '',
        'Las 30 tareas del NPC y las 23 entradas del diario tienen listas distintas. Las pruebas recorren '
        'aceptación, especies, descarte de invocaciones, última baja, tope, informe y repetición. '
        'Las salas con UID también se prueban ocupadas y libres con dobles. El mapa real queda por recorrer.', '']
    for n, t in data['tasks'].items():
        boss = f" · sala UID {t['boss']}" if 'boss' in t else ''
        journal = f" · diario {t['journal']}" if 'journal' in t else ''
        summary.append(f"- [x] {n}. {t['name']} × {t['limit']} · inicio {t['started']} · contador {t['total']}{journal}{boss}")
    summary += ['', '### Las 23 misiones del XML', '',
        'El inicio usa 14503. Los puntos se reflejan en 14501 y el rango en 14502. '
        'El XML define rango máximo 6, pero solo hay cinco ascensos en el diálogo original. '
        'Queda por verificar la visualización y el cierre de cada misión en el cliente.', '']
    for mission in data['missions']:
        summary.append(f"- [ ] {mission['name']} · storage {mission['storageid']} · {mission['startvalue']} a {mission['endvalue']}")
    summary += ['', '## Pendientes prioritarios', '',
        '- [ ] Validar los dos cofres 64111 en el cliente. Faltan los UID 10300 a 10303 y 64115 en el mapa.',
        '- [ ] Quedan 7 selectores de uso excluidos o retenidos y 10 conflictos de equipo y campos. Verificar la creación de campos fuera del combate.',
        '- [ ] Validar en el cliente los mecanismos de R2. AID 6462 conserva el anillo mientras falten los árboles.',
        '- [ ] Verificar la paridad de los registros nativos y los cambios de permisos, economía y palabras de hechizo.',
        '- [ ] Revisar los mods XML AntiBot y First Items por separado. No forman parte de los 1,219 Lua.']
    write(report/'CHECKLIST-1.8.md','\n'.join(summary))
    lines = ['# UID y AID de Angelion', '',
        'La marca indica un registro adaptado. «Simulado» señala una prueba de callback concreta. '
        'Los puntos indican x/y/z y ClientID del objeto. Los portales dinámicos dependen de un jefe, una secuencia o un objeto. '
        'El índice de mapa se conserva en [angelion-map.json](angelion-map.json).', '']
    reviewed=data['batch_r6']
    by_file = defaultdict(set)
    seen = set()
    for kind in ('uid','aid'):
        events = [r for r in data['events'] if r['selector']==kind]
        lines += ['## '+kind.upper(), '']
        for r in sorted(events, key=lambda v:(v['number'],v['kind'])):
            n = r['number']
            done = r['status'] in PORTED
            seen.add((kind,str(n)))
            by_file[r['file']].add(r['status'])
            status = r['status']
            if 'pr' in r:
                status += f" · PR #{r['pr']}"
            if 'reward' in r:
                prize = r['reward']
                status += f" · simulado · storage {prize['key']} · premio {prize['item']} × {prize['count']}"
                if 'aid' in prize:
                    status += f" · llave AID {prize['aid']}"
            elif status == 'Lote previo':
                if kind=='uid':
                    status += f" · simulado · storage {old[n]['storage']} · premio {old[n]['client_prize']} × {old[n]['count']}"
                else:
                    status += ' · simulado · storage '+str({58262:10510,62325:7343}[n])
            if r['file'].endswith('/paradox_questroom.lua'):
                status+=' · simulado · KV angelion-paradox · premios pendientes'
            if (kind,n,r['kind']) in {('uid',11001,'Use'),('aid',11003,'Use'),
                    ('aid',11004,'AddItem'),('aid',11004,'RemoveItem'),('uid',51886,'StepIn'),
                    ('uid',51886,'StepOut'),('uid',14551,'StepIn'),('aid',16772,'StepIn'),
                    ('aid',16773,'StepIn'),('aid',16774,'StepIn')}:
                status+=' · simulado · [R6](CAMBIOS-R6.md)'
            route=data['quest_routes'].get(str(n))
            if (r['kind']=='StepIn' and route and kind==route['selector']) or (
                    r['kind']=='Use' and ((kind=='aid' and n in (11002,11004,11005)) or (kind=='uid' and n==6076))):
                status+=' · simulado · [R7](CAMBIOS-R7.md)'
            if r.get('dynamic'):
                status += ' · temporal'
            coords = ', '.join('/'.join(map(str,p))+f' ({i})' for p,i in r['anchors'])
            if n==24151: coords='Inventario del jugador (10159)'
            if r.get('reserve'): status+=' · variante antigua en reserva' if r.get('coveredBy') else ' · módulo en reserva'
            if r.get('reason'): status+=' · '+r['reason']
            path = r['file'].split('/scripts/')[-1]
            lines.append(f"- [{'x' if done else ' '}] **{n}** · {r['kind']} · `{path}` · {status} · {coords}".rstrip(' ·'))
        lines += ['', '### '+kind.upper()+' sin registro explícito en Actions o Movements', '',
                  'Estos objetos pueden usar un script por tipo de ítem, otra API del motor o datos de una quest.', '']
        for n, entries in sorted(INDEX[kind].items(), key=lambda x:int(x[0])):
            if (kind,n) not in seen:
                coords=', '.join('/'.join(map(str,p))+f' ({i})' for p,i in entries)
                if kind=='aid':
                    count=sum(aid==int(n) for aid,*_ in reviewed['doors'].values())
                    if count:
                        if n=='42535':
                            coords+=' · [Sam y Kroox](CAMBIOS-R3.md) · pendiente en cliente'
                        coords+=f' · [R6 · puertas simuladas {count}/{len(entries)}](REVISION-R6.md#puertas)'
                        if count==len(entries):
                            lines.append(f"- [x] {n} · {coords}")
                            continue
                if kind=='uid' and n in ('46574','46575'):
                    lines.append(f"- [x] {n} · {coords} · Lighthouse por AID 2000 · simulado · [pruebas](CAMBIOS-R4.md)")
                    continue
                if kind=='uid' and n=='64111':
                    lines.append(f"- [x] {n} · {coords} · duplicado atendido por AID 2000 y posición · simulado · [límites](CAMBIOS-R3.md)")
                    continue
                if (kind,n)==('uid','62382'):
                    coords+=' · [Sam y Kroox](CAMBIOS-R3.md) · pendiente en cliente'
                lines.append(f"- [ ] {n} · {coords}"+(' · duplicado' if kind=='uid' and len(entries)>1 else ''))
        lines.append('')
    write(report/'CHECK-UID-AID.md','\n'.join(lines))
    lines=['# R7 · Rutas de Angelion 8.60','',
           'Los 42 registros de movimiento cubren 60 orígenes. Se probaron con dobles. '
           'Las casillas registran la revisión pendiente en el juego. [Alcance y reservas](CAMBIOS-R7.md).','',
           '| Juego | Registro | x/y/z de origen | ClientID | x/y/z de llegada | Regla |',
           '|---|---|---|---:|---|---|']
    for key,route in sorted(data['quest_routes'].items(),key=lambda pair:int(pair[0])):
        row,=[r for r in data['events'] if r['kind']=='StepIn' and r['number']==int(key)
              and r['selector']==route['selector']]
        rule='Paso'
        if 'grant' in route:
            rule=('Temporal 120 s · ' if route.get('temporary') else '')+f"Elevar 56123 a {route['grant']} si es menor"
        if 'minimum' in route:
            rule=f"56123 ≥ {route['minimum']}"
        if 'book' in route:
            rule='Portar Holy Tible 2836'
        for p,cid in row['anchors']:
            start='/'.join(map(str,p))
            end='/'.join(map(str,route['dest']))
            lines.append(f"| ☐ | {row['selector'].upper()} {key} | {start} | {cid} | {end} | {rule} |")
    write(report/'RUTAS-R7.md','\n'.join(lines)+'\n')
    lines = ['# Archivos Lua de Giorox', '', 'La marca indica adaptación incluida en el lote. '
             'Los registros por tipo de ítem pendientes de cotejo se detallan en report.json. '
             'El nombre de la carpeta se conserva aunque el script ahora use una tabla o un evento común.', '']
    for r in data['events']:
        by_file[r['file']].add(r['status'])
    for name, status in sorted(files.items()):
        extra = ''
        if name in reviewed['files']:
            extra=' · [R6](REVISION-R6.md)'
        elif name in data['batch_r5']:
            extra=' · [R5](REVISION-R5.md)'
        elif name in data['batch_r4']:
            extra=' · [R4](REVISION-R4.md)'
        elif name in data['aliases']:
            extra=' · '+data['aliases'][name]
        elif status not in PORTED and name in by_file:
            extra = ' · '+', '.join(sorted(by_file[name]))
        lines.append(f"- [{'x' if status in PORTED else ' '}] `{name}` · {status}{extra}")
    write(report/'CHECK-SCRIPTS.md','\n'.join(lines))
    lines = ['# Revisión de los 108 Lua de R4','',
             'Se parte de los 83 archivos de reserva y los 25 restantes de R3. Cada fila corresponde a una fuente. '
             'Las variantes comparten una función con otro registro y pueden tener diferencias de comportamiento. '
             'Las cifras y [pruebas con coordenadas](CAMBIOS-R4.md) distinguen el código activo en QA de los módulos de reserva.', '']
    def initial(p):
        return data['batch_r5'].get(p,{}).get('before',files[p])
    for status in sorted({initial(p) for p in data['batch_r4']}):
        group=sorted(p for p in data['batch_r4'] if initial(p)==status)
        lines += [f'## {status} ({len(group)})','']
        for path in group:
            lines.append(f"- `{path}` · {data['batch_r4'][path]}")
        lines.append('')
    lines += ['## Máquinas del mapa', '',
              'Las coordenadas indican la primera pieza de cada pareja. La segunda está al este o al sur según la orientación.', '',
              '| x/y/z | Orientación | ClientID iniciales | Viaje |','|---|---|---|---|']
    for x,y,z,cid in json.loads((ROOT/'migration/machines.json').read_text('utf8')):
        direction='Sur' if cid in (844,848) else 'Este'
        travel='Por vocación' if (x,y,z)==(33268,31830,10) else 'Sin viaje'
        lines.append(f'| {x}/{y}/{z} | {direction} | {cid} y {cid+1} | {travel} |')
    write(report/'REVISION-R4.md','\n'.join(lines))
    from batch_r5 import HELD, PARTIAL
    lines=['# Revisión de los 48 Lua de R5','',
           'Inventario a partir de 44 archivos en reserva y cuatro parciales de R4. '
           'Se cuenta cada fuente una vez. La selección de TFS se valida contra sus registros y sus callbacks. '
           'Los módulos históricos se conservan fuera de data. [Escenarios y pruebas](CAMBIOS-R5.md).','']
    for title,states in [('Cubiertos por TFS',{'Variante nativa'}),('Parciales',PARTIAL),('En reserva',HELD)]:
        group=sorted((p,e) for p,e in data['batch_r5'].items() if e['after'] in states)
        lines += [f'## {title} ({len(group)})','']
        for path,e in group:
            owner=' · '+e['native'] if 'native' in e else ''
            lines.append(f"- [{ 'x' if owner else ' ' }] {path} · {e['detail']}{owner}")
        lines.append('')
    write(report/'REVISION-R5.md','\n'.join(lines).rstrip()+'\n')
    lines=['# Revisión de los 44 Lua de R6','',
           'Partimos de 40 reservas y cuatro parciales. Las casillas indican cobertura offline del archivo. '
           'El estado dentro del juego queda pendiente en [la ruta de pruebas](CAMBIOS-R6.md).','']
    for title,states in [('Cobertura nativa',NATIVE),('Parciales',PARTIAL),('En reserva',HELD)]:
        group=sorted((p,e) for p,e in reviewed['files'].items() if e['after'] in states)
        lines += [f'## {title} ({len(group)})','']
        for path,e in group:
            source=e.get('source',e['after'])
            mark='x' if e['after'] in NATIVE else ' '
            lines.append(f"- [{mark}] {path} · {source} · {e['detail']}")
        lines.append('')
    lines+=['## Puertas','',
            'Las 114 posiciones del OTBM se probaron con dobles. Los ID de tipo corresponden al cliente 8.60. '
            'Hay 78 puertas con AID 100 sin marca, 14 que exigen progreso positivo, dos que exigen rango 4 de su orden y 20 junto a buzones que requieren Rank 5 y Door 1. Sin la tabla de Postman se deniega el acceso postal. '
            'Falta verificar cada paso en el cliente.','',
            '| Juego | AID | x/y/z | Cerrada → abierta | Requisito |','|---|---:|---|---|---|']
    for loc,(aid,closed,opened,*mailbox) in sorted(reviewed['doors'].items(),key=lambda r:(r[1][0],r[0])):
        condition='Sin marca' if aid==100 else f'Storage {aid} > 0'
        if aid in (15005,15006):
            condition='[Rango 4 de '+('Nightmare' if aid==15005 else 'Brotherhood')+'](CAMBIOS-R8.md)'
        if mailbox:
            condition='Archpostman · buzón '+'/'.join(map(str,mailbox[0]))
        lines.append(f"| ☐ | {aid} | {loc.replace(',','/')} | {closed} → {opened} | {condition} |")
    write(report/'REVISION-R6.md','\n'.join(lines)+'\n')
    lines = ['# NPC de Angelion', '', 'La marca acredita XML y Lua generados. '
             'El perfil usa NpcSystem de TFS y el cargador XML. No acredita el diálogo ni cada compra o venta.', '']
    for name, value in sorted(data['npcs'].items()):
        lines.append(f"- [{'x' if value.startswith('data/') else ' '}] {name} · {value.rstrip()}")
    lines += ['', '## Ofertas no activadas', '', 'Se conserva la primera oferta válida por producto, dirección y subtipo. '
              'Se excluyen las recompras por encima del precio del mismo vendedor y los ítems fuera del catálogo.', '']
    for npc, direction, reason, offer in data['offers']:
        lines.append(f"- [ ] {npc} · {direction} · {reason} · {', '.join(offer)}")
    write(report/'CHECK-NPC.md','\n'.join(lines))
    lines=['# Excepciones de Angelion tras R7','',
           '## Registros de ítem sin activar','',
           '| Evento | ServerID | ClientID | Archivo | Motivo |','|---|---:|---:|---|---|']
    for row in data['events']:
        if row['selector']=='id' and not row.get('installed') and not row.get('native') and 'itemName' not in row and not row['status'].startswith('Revisar '):
            lines.append(f"| {row['kind']} | {row['number']} | {row['client']} | {row['file']} | {row['status']} |")
    lines+=['','## XML sin posición de activación en este mapa','']
    for row in data['events']:
        if row['status']=='Sin anclaje':
            description=row.get('reason',row.get('reserve','Sin módulo'))
            lines.append(f"- [ ] {row['selector'].upper()} {row['number']} · {row['kind']} · {row['file']} · {description}")
    lines+=['','## Fuentes que requieren decisión o carecen de registro','']
    for path,status in sorted(files.items()):
        if status not in PORTED|NATIVE|RESERVE|{'Biblioteca sin código','Biblioteca heredada','Plantilla compartida','Variante cubierta'}:
            lines.append(f'- [ ] {path} · {status}')
    lines+=['','## Referencias nativas','',
        'El campo native de report.json identifica la fuente del motor cuando se encontró el selector. '
        'Los 346 registros de equipo y campos, incluidos los diez conflictos, se detallan en [Movimientos R3](MOVIMIENTOS-R3.md).','']
    for row in data['native']:
        installed=row.get('installed') or row.get('native') or 'Sin equivalencia'
        lines.append(f"- {row['value']} · {row['file']} → {installed}")
    write(report/'EXCEPCIONES-R2.md','\n'.join(lines))
    lines=['# Equipo y campos de Angelion en TFS 1.8','',
           'Cada fila representa un evento de movements.xml. Los dos identificadores corresponden al servidor original y al catálogo 8.60. '
           'El cotejo es estático. Véanse los [alcances y pendientes](CAMBIOS-R3.md).','',
           '| Evento | ServerID | ClientID | Objeto | Ranura original | Estado | Detalle | Referencia |',
           '|---|---:|---:|---|---|---|---|---|']
    for row in data['events']:
        if 'itemName' in row:
            ref=row.get('installed') or row.get('native') or 'Pendiente'
            lines.append(f"| {row['kind']} | {row['number']} | {row['client']} | {row['itemName']} | "
                         f"{row.get('expectedSlot','')} | {row['status']} | {row['detail']} | {ref} |")
    write(report/'MOVIMIENTOS-R3.md','\n'.join(lines))


if __name__=='__main__':
    generate(Path(sys.argv[1]))

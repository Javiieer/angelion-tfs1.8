"""Render the Angelion migration checklist from a checked QA build."""
from collections import Counter, defaultdict
import json
from pathlib import Path
import sys

from angelion import ROOT, STAGE, INDEX, write
from check_angelion import check

PORTED = {'NPC XML','RevScript','Lote previo','QA previo','Cacerías','Arena','Portales'}
PREVIOUS = {'Lote previo','QA previo'}


def generate(out):
    check(out)
    data = json.loads((out/'report.json').read_text('utf8'))
    report = ROOT/'docs'
    stage = json.loads((STAGE.parents[1]/'actions-stage2-evidence.json').read_text('utf8'))
    old = {r['uid']: r for r in stage['rewards']}
    files = data['files']
    grouped = defaultdict(Counter)
    for path, status in files.items():
        grouped[path.split('/')[1]][status] += 1
    grouped['Total'] = Counter(files.values())
    summary = ['# Checklist de Angelion en TFS 1.8 / 8.60', '',
        'El conteo usa archivos Lua de Giorox. Cada archivo se cuenta una sola vez aunque tenga varios selectores. '
        'La columna «Adaptados» incluye los lotes previos integrados. «Pendientes» incluye los parciales y las fuentes sin registro. '
        'Un archivo adaptado puede conservar llamadas de compatibilidad de Mateuzkl.', '',
        '| Grupo | Originales | Adaptados | De ellos, previos | Pendientes |',
        '|---|---:|---:|---:|---:|']
    for group, counter in sorted(grouped.items(), key=lambda p: (p[0]=='Total',p[0])):
        done = sum(counter[k] for k in PORTED)
        previous = sum(counter[k] for k in PREVIOUS)
        summary.append(f'| {group} | {counter.total()} | {done} | {previous} | {counter.total()-done} |')
    summary += ['', '[UID y AID con coordenadas, premios y storages](CHECK-UID-AID.md) · '
        '[Todos los Lua](CHECK-SCRIPTS.md) · [NPC y ofertas](CHECK-NPC.md) · '
        '[Arranque, decisiones y límites](PRUEBAS-1.8.md)', '',
        '## Pruebas con dobles de la API de TFS', '',
        'Las casillas marcadas acreditan solo el comportamiento descrito en Lua 5.5. '
        'La partida en Astra, el guardado y la reconexión se comprueban por separado.', '',
        '- [x] Recompensas por UID y AID. Sin espacio, reintento, rechazo de posición errónea y segundo uso. '
        'Las elecciones compartidas cierran las demás opciones.',
        '- [x] Isla del Destino. Las tres armas de caballero comparten 61904 y respetan el 61905 antiguo.',
        '- [x] Pits of Inferno. Los siete tronos marcan su storage y el portal de Pumin exige 356 = 2.',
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
        '- [ ] Resolver el UID 64111 duplicado y los UID 10300 a 10303 y 64115 ausentes en el mapa.',
        '- [ ] Revisar los selectores de ítem contra las acciones y movimientos nativos antes de sustituirlos.',
        '- [ ] Completar Azerus, los interruptores de Demon Helmet y Dreamer’s Challenge, el mecanismo de cofres generales y los temporizadores que aún no tienen callback.',
        '- [ ] Comparar hechizos, armas, raids, comandos, eventos y bibliotecas del donante con sus implementaciones nativas.',
        '- [ ] Revisar los mods XML AntiBot y First Items por separado. No forman parte de los 1,219 Lua.']
    write(report/'CHECKLIST-1.8.md','\n'.join(summary))
    lines = ['# UID y AID de Angelion', '',
        'La marca indica un registro adaptado. «Simulado» señala una prueba de callback concreta. '
        'Los puntos indican x/y/z y ClientID del objeto. Los portales temporales aparecen solo al matar al jefe. '
        'El índice de mapa se conserva en [angelion-map.json](angelion-map.json).', '']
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
            if r.get('dynamic'):
                status += ' · temporal'
            coords = ', '.join('/'.join(map(str,p))+f' ({i})' for p,i in r['anchors'])
            path = r['file'].split('/scripts/')[-1]
            lines.append(f"- [{'x' if done else ' '}] **{n}** · {r['kind']} · `{path}` · {status} · {coords}".rstrip(' ·'))
        lines += ['', '### '+kind.upper()+' sin registro explícito en Actions o Movements', '',
                  'Estos objetos pueden usar un script por tipo de ítem, otra API del motor o datos de una quest.', '']
        for n, entries in sorted(INDEX[kind].items(), key=lambda x:int(x[0])):
            if (kind,n) not in seen:
                coords=', '.join('/'.join(map(str,p))+f' ({i})' for p,i in entries)
                lines.append(f"- [ ] {n} · {coords}"+(' · duplicado' if kind=='uid' and len(entries)>1 else ''))
        lines.append('')
    write(report/'CHECK-UID-AID.md','\n'.join(lines))
    lines = ['# Archivos Lua de Giorox', '', 'La marca indica adaptación incluida en el lote. '
             'Los registros por tipo de ítem pendientes de cotejo se detallan en report.json. '
             'El nombre de la carpeta se conserva aunque el script ahora use una tabla o un evento común.', '']
    for r in data['events']:
        by_file[r['file']].add(r['status'])
    for name, status in sorted(files.items()):
        extra = ''
        if status not in PORTED and name in by_file:
            extra = ' · '+', '.join(sorted(by_file[name]))
        lines.append(f"- [{'x' if status in PORTED else ' '}] `{name}` · {status}{extra}")
    write(report/'CHECK-SCRIPTS.md','\n'.join(lines))
    lines = ['# NPC de Angelion', '', 'La marca acredita XML y Lua generados. '
             'El perfil usa NpcSystem de TFS y el cargador XML. No acredita el diálogo ni cada compra o venta.', '']
    for name, value in sorted(data['npcs'].items()):
        lines.append(f"- [{'x' if value.startswith('data/') else ' '}] {name} · {value}")
    lines += ['', '## Ofertas no activadas', '', 'Se conserva la primera oferta válida por producto, dirección y subtipo. '
              'Se excluyen las recompras por encima del precio del mismo vendedor y los ítems fuera del catálogo.', '']
    for npc, direction, reason, offer in data['offers']:
        lines.append(f"- [ ] {npc} · {direction} · {reason} · {', '.join(offer)}")
    write(report/'CHECK-NPC.md','\n'.join(lines))


if __name__=='__main__':
    generate(Path(sys.argv[1]))

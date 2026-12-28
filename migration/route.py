"""Build a playable checklist, with one row per trigger and observed map state."""
import csv
import json
from pathlib import Path
from angelion import ROOT,write
from mechanisms import WALLS,GATES,ROOK_TARGETS,BRIDGES,PUZZLES,PORTALS,coordinates


def xyz(v):
    return ','.join(map(str,v[:3]))


def places(values):
    return ' · '.join(dict.fromkeys(map(xyz,values)))


def produce(port):
    tiles=json.loads((ROOT/'docs/tiles-qa.json').read_text('utf8'))
    trainers=json.loads((ROOT/'qa/trainers/verified-anchors.json').read_text('utf8'))['ready']
    slots={xyz(row['pad']):places(row['qaSlots']) for row in trainers}
    rows=[]
    levers=0
    ids=port.ids
    def details(r,points):
        n,k=r['number'],r['kind']
        if n in WALLS:
            duration,targets=WALLS[n]
            missing=[v for v in targets if ids[v[3]] not in tiles.get(xyz(v),[])]
            pre={8889:'Sin 3050 no abre. Poner uno en 32594,32214,9 y usar. Probar también cierre manual.',
                 6413:'Soltar 2523 en el activador. Antes probar un objeto incorrecto.',
                 6462:'BLOQUEADO en mapa base. Faltan tres árboles 3636. Soltar 6299 o 6300 y comprobar que se conserva.',
                 56222:'Usar. La palanca desaparece y al cierre vuelve con fuego.'}.get(n,'Usar una vez y volver a intentar durante el plazo.')
            if missing:
                assert n==6462
                return 0,places(targets),pre+' Con árboles presentes el plazo es de 15 s.'
            return 1,places(targets),f'{pre} Retirar {len(targets)} pieza{"s" if len(targets)!=1 else ""} durante {duration} s. Cerrar una sola vez cuando esté libre.'
        if n in GATES or n in ROOK_TARGETS:
            cells=GATES.get(n) or ROOK_TARGETS[n]
            assert all(ids[v[3]] in tiles[xyz(v)] for v in cells)
            reset='Apertura de un solo sentido. Restaurar la instantánea al terminar.' if n in (56267,13310) else 'Segundo uso repone el mismo conjunto una vez y respeta ocupación.'
            return 1,places(cells),f'Usar. Retirar {len(cells)} pieza{"s" if len(cells)!=1 else ""} de tipo '+', '.join(map(str,sorted({ids[p[3]] for p in cells})))+'. '+reset
        if n in BRIDGES:
            a,b,cells,_=BRIDGES[n]
            before='Probar en seco, después con charco 2886 en la casilla de la palanca. Cambio de un solo sentido.' if n==8933 else 'Usar de nuevo para recuperar suelo y adornos. Probar con el paso libre.'
            return 1,places(cells),f'Suelo {ids[a]} a {ids[b]}. '+before
        if n in PUZZLES:
            aid,components=PUZZLES[n]
            pre=' · '.join('/'.join(str(ids[a]) for a in v[3:])+' en '+xyz(v) for v in components)
            return 2,xyz(PORTALS[aid]),f'Probar primero sin la última pieza. Completar y usar. Aparece AID {aid}. '+pre
        if n in PORTALS:
            return 2,'32875,32274,14' if n==2222 else '32920,32296,13','Cruzar una vez tras resolver el acertijo. Desaparece el portal.'+(' Vuelven la piedra y el mosaico en 32874–32875,32263–32264,14.' if n==2223 else '')
        if 6551<=n<=6556:
            return 2,'32614,32482,9 → 32614,32483,9','Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s.'
        if 15051<=n<=15053 or 15061<=n<=15063:
            i=(n%10)-1
            return 2,xyz(points[(3 if n>=15061 else 0)+i]),f'Poner diamante 3028 en destino. Usar. Entrega documento {ids[7844+i]}. Sin diamante no hay entrega.'
        if 4830<=n<=4833:
            i=(n-4830)*2
            return 2,xyz(points[i])+' → '+xyz(points[i+1]),'Situar un ayudante en el origen indicado. Accionar y verificar que se mueve solo ese personaje.'
        if 9000<=n<=9004:
            return 4,'','Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión.'
        if n==11004 and k!='Use':
            return 2,'32478,31904,5','Colocar y retirar la caja 2471 en la placa. Debe aparecer y desaparecer una sola escalera.'
        custom={
          60126:'Pythius. Nivel 100 o más, sin 13101. Usar pico 3456 en 32551,31379,15. Se forma el portal. Con la sala libre, entrar y comprobar aparición del jefe y restauración del paso.',
          60048:'Alternar puerta 5107 y 5108 sin personas en el marco.',
          12940:'Generar las dos fichas 6556 y 6557. Usar para preparar 12942.',
          11002:'De oeste a este en y=31900, dejar las seis palancas en 2773, 2773, 2772, 2772, 2773, 2772. Aparece escalera en la última coordenada.',
          11003:'Sin storage 10008, obtener caja 2471 una vez. Llevarla a la placa 11004 del mismo piso.',
          11004:'En y=31900, de oeste a este, colocar 3593, 3587, 3590, 3585, 3592 y 3589. Aparece escalera en 32478,31904,4.',
          11005:'Colocar 3537 y 3543 en 32478,31903,3 y 32479,31903,3. Escalera durante 45 s en 32479,31904,3.',
          13003:'Con 3696 en 32478,31906,7 se transforma la piedra en 32478,31902,7 durante 45 s.',
          42880:'Retirar piedra 1791. Volver a usar o pisar AID 43119 para reponerla.',
          43119:'Tras 42880, pisar. Restaurar piedra en 32849,32282,10 y palanca en 32850,32268,10.',
          14550:'Bajar a 32826,32273,12. Piedra en 32826,32274,11 durante 5 s.',
          10284:'Activar las primeras 15 palancas. Con 14 no abre. La principal retira las dos piedras finales. Volver a usar para cerrar.',
          39511:'Desplazar el tapiz al sur y descubrir espejo 2634.',
          39512:'Usar espejo descubierto. Llegar a 32712,32392,13 y recuperar el tapiz.',
          6665:'Abrir y cerrar portal desde 32233,32276,9 a 32225,32275,10.',
          45221:'Retirar roca en 33314,31592,15 y abrir portal desde 33316,31591,15 hasta 33328,31592,14. Segundo uso revierte.',
          6076:'Comprobar acceso a recompensas. Storage 6079 pasa a 1 una vez.',
          12568:'Usar en ambos estados y verificar destino y efecto.',
          60626:'Depositar 3222 a 3228. Con seis no combinar. Con siete aparece exactamente un 3229.',
          5400:'Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir.',
          5401:'Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo.',
          5408:'Portal del tablero resuelto. Cruce a 32764,32273,14 y reinicio.',
          64446:'Storage 1889 = 22. Depositar un 3083 en cada altar. Con dos no consumir. Con tres aparece un solo The Count.',
          23071:'Reunir sorcerer, druid, paladin y knight respectivamente en los cuatro puestos. Ofrecer 946, 947, 942 y 948 en los cuatro altares. Entrada al piso 12 y Lord of the Elements.',
          1912:'Nivel 20+. Colocar 3264, 3349, 3585 y 648 en los cuatro altares. Knight, paladin, druid y sorcerer en los cuatro puestos siguientes. Verificar traslado de todo el grupo.',
          5000:'Annihilator. Cuatro personajes de nivel 100 o más. Probar primero con tres. Con cuatro trasladar al grupo y crear seis demonios.',
          6232:'Dos jugadores de nivel 80+, sin 4767 completado. Siete oleadas desde 0 hasta 225 s. No admitir otro grupo.',
          58261:'Azerus. Ocho oleadas de 0 a 210 s. Vuelven accesos 9105 y 9106 a los 300 s. Recarga a los 400 s.',
          25025:'Children of the Revolution. Cuatro oleadas cada 30 s. A los 120 s salen participantes a 33349,31412,8 y reciben 8823.',
          6708:'Verificar traslado a 32131,31148,2 solo con Man in the Cave cerca de 32133,31147,2.',
          24152:'Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10.',
          8113:'Primera entrada coloca marcas de Thais. No duplicar en la segunda.',
          189:'Cruzar hacia 33231,31763,2 con velocidad suficiente. Si falla, regresar al origen.',
          190:'Cruzar hacia 33231,31759,2 con velocidad suficiente. Si falla, regresar al origen.',
          60994:'Sin 60999, obtener bolsa y cuatro demonios. Control de capacidad y espera global de 1800 s.',
          18899:'Con 1889 = 26 usar vial 2874 con AID 18899 desde inventario. Aparece Pirate Ghost, roca durante 20 s y storage 27. Verificar origen del vial.',
          24151:'Usar cráneo 10159 con AID 24151 en inventario. Con 17935 = 5 visitar los once puntos a cinco casillas o menos hasta alcanzar 6.',
        }
        if n not in custom:
            return None
        if n==11005: points=[[32478,31903,3],[32479,31903,3],[32479,31904,3]]
        if n==60126:
            if k=='AddItem': return 3,'32560,31404,15','Con el portal de Pythius abierto, depositar un objeto movible. Mover solo ese objeto a destino.'
            points=[[32551,31379,15],[32560,31404,15],[32572,31405,15],[32577,31402,15]]
        if n==58261: points=[[32784,31177,9],[32783,31175,10]]
        if n==25025: points=[[33272,31116,7],[33349,31412,8]]
        return (3 if n in (60126,64446,23071,1912,5000,6232,58261,25025,6708,60994,18899) else 2),places(points) or 'En el activador',custom[n]
    seen=set()
    for r in port.events:
        if r['selector']=='id' or r['status'] not in ('RevScript','Lote previo','Paquete QA'):
            continue
        n,k=r['number'],r['kind']
        lever=k=='Use' and any(a in (2772,2773) for _,a in r['anchors'])
        if lever: levers+=1
        if not lever and n not in (60126,2222,2223,6413,6462,11004,13003,43119,14550,39511,39512,60626,
                   5400,5401,5408,58261,25025,6708,24152,8113,189,190,60994,18899,24151,9000,9001,9002,9003,9004):
            continue
        if k in ('StepOut','RemoveItem') and n!=5408: continue
        points=coordinates(port.source(r['file']))
        spec=details(r,points)
        assert spec,r
        priority,target,check=spec
        for loc,id in r['anchors']:
            if loc[0]!=65535 and not r['dynamic']: assert id in tiles[xyz(loc)],(n,loc)
            origin=xyz(loc) if loc[0]!=65535 else 'Inventario'
            if 9000<=n<=9004: target=slots[origin]
            if n==18899: origin+=' (mapa), usar en inventario'
            key=(r['selector'],n,k,origin)
            assert key not in seen
            seen.add(key)
            rows.append([priority,r['selector'].upper(),n,k,origin,id,target,check,r['file'].split('/scripts/')[-1]])
    rows.sort(key=lambda row:(row[0],row[2],row[4]))
    assert levers==71 and len(rows)==175
    assert len(slots)==60 and sum(row[0]==4 for row in rows)==60
    docs=ROOT/'docs'
    header=['Lote','Tipo','Número','Evento','Activación XYZ','ClientID','Objetivos XYZ','Prueba','Script']
    sheet=docs/'RUTA-DOT.csv'
    table=[['Caso',*header,'Estado','Real','Evidencia','Restauración']]+[
        [f'D{i:03}',*row,'Bloqueado por mapa' if row[0]==0 else 'Sin probar','','',''] for i,row in enumerate(rows,1)]
    # Never erase a manually recorded outcome when regenerating the checklist.
    if sheet.exists():
        with sheet.open(encoding='utf-8-sig',newline='') as handle:
            for prior in list(csv.reader(handle))[1:]:
                if prior and (len(prior)!=len(table[0]) or any(prior[-3:]) or prior[-4] not in ('Sin probar','Bloqueado por mapa')):
                    raise ValueError('RUTA-DOT.csv contiene resultados. Guarda la hoja aparte antes de regenerarla.')
    with sheet.open('w',encoding='utf-8-sig',newline='') as handle:
        csv.writer(handle,lineterminator='\n').writerows(table)
    lines=['# Angelion R2 · recorrido de verificación en el juego','',
           f'{levers} palancas y {len(rows)-levers} casos adicionales. Un caso por activador físico o interacción dinámica. Ninguno está aprobado en el cliente.',
           '', 'Las coordenadas siguen el orden x,y,z. Son posiciones de objetos o placas. Para usar una palanca llega a una casilla adyacente transitable. No te teletransportes sobre una pared, placa ni portal. Los números de objeto son ClientID de este motor salvo donde se indica SID.',
           '', 'Los objetivos pueden incluir requisitos, destinos y reinicios. El orden de los puntos sigue el script cuando importa. Los casos de larga duración pueden solaparse con otras zonas si se conserva el estado de cada prueba.',
           '', '[Hoja de resultados](RUTA-DOT.csv) · [Revisión de código con Dot](PROMPT-DOT.md) · [Todos los registros](CHECK-UID-AID.md)']
    for priority,title in enumerate(['Discrepancia del mapa','Paredes, puentes y cierres','Mecanismos y acertijos','Grupos, combates y misiones','Entrenamiento']):
        lines+=['',f'## {priority} · {title}','','| Caso | Activación | Objetivos o referencias | Qué comprobar |','|---|---|---|---|']
        for i,(group,kind,n,k,origin,id,target,check,file) in enumerate(rows,1):
            if group==priority:
                lines.append(f'| D{i:03} | **{kind} {n}** · {k} · `{origin}` · CID {id} | {target} | {check} |')
    write(docs/'RUTA-DOT.md','\n'.join(lines))
    print('Ruta',len(rows),'casos',levers,'palancas')

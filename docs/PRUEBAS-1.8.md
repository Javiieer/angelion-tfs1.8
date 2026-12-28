# Angelion 1.8 · Alcance de las pruebas del 21 de diciembre de 2026

[Checklist general](CHECKLIST-1.8.md) · [UID y AID](CHECK-UID-AID.md) · [NPC](CHECK-NPC.md) · [Archivos](CHECK-SCRIPTS.md)

Estas cifras corresponden al PR #11. Los listados enlazados se regeneran con la [revisión R2](CAMBIOS-R2.md).

## Qué se pudo comprobar

El lote cubre 782 de los 1,219 archivos Lua de la fuente empaquetada (64.2 %). Integra 28 adaptaciones previas de acciones, movimientos, anuncios y comandos. La cobertura mide fuentes representadas por código adaptado. No mide el porcentaje jugable del servidor. El generador consolida scripts repetidos en tablas y deja en revisión las dependencias que no reconoce.

| Prueba | Evidencia | Límite |
|---|---|---|
| Índice del mapa | 437 colocaciones de UID y 1,302 de AID. SHA-256 del OTBM descomprimido verificado contra el lote previo | No demuestra que los destinos se puedan pisar |
| Eventos | 496 registros de RevScript, 204 de uso y 292 de movimiento. Son 193 UID y 297 AID distintos | Hay IDs con más de un evento. Se incluyen seis portales temporales |
| Recompensas | 120 opciones de premio verificadas en Lua 5.5, incluidas las 22 anteriores | No son 120 quests distintas. Las alternativas pueden compartir storage |
| Diario y tareas | 30 tareas de Grizzly, 76 asociaciones de criatura y contador, 23 entradas XML cotejadas, 12 accesos a jefes simulados | Falta probar la disponibilidad de cada monstruo, diálogo, diario y reingreso en el mundo real |
| NPC | 531 Lua vinculados a 583 definiciones XML. Los 548 nombres distintos de las 596 colocaciones originales tienen definición | La comprobación del nombre no valida la economía ni los diálogos |
| Arranque local | TFS 1.8, protocolo 860, Lua 5.5 y MariaDB desechable. Mapa de 12,996 casillas, una colocación por XML, 583 NPC, 1,808 definiciones de monstruos, SERVER ONLINE | Sin partida en Astra con este lote. El mapa completo solo se ensambló y verificó por separado |
| Regresión | Cuatro pruebas de conversión del mapa, pruebas del lote previo y pruebas nuevas aprobadas | Los dobles de la API no reproducen la persistencia de MariaDB, colisiones ni la capacidad real del jugador |

El arranque final no reportó registros duplicados ni errores de los Lua generados. El motor base sigue reportando un error en `data/scripts/talkactions/gm/condition.lua`, línea 71, al intentar usar la variable global `promote`. El comando de GM quedó sin cambios. Es esperable el aviso de que solo funcionarán NPC XML en este perfil.

## Decisiones que afectan al juego

- Se usa el backend `tfs` y el cargador XML de NpcSystem. En el ensamblado nuevo se excluye `data/npc/lua` del motor porque tiene prioridad sobre los nombres XML. No se deben combinar estos archivos con los NPC de Crystal de la sesión anterior.
- El puente de compatibilidad crea un entorno por script y traduce los argumentos de ítem al catálogo ClientID. Conserva UID, AID, storages, precios y coordenadas. Cuando varios ServerID apuntan al mismo ClientID la consulta inversa usa el menor. Revisar estos alias en juego.
- Los permisos de caballero 61904–61906 comparten 61904 y respetan una elección antigua en 61905. La ciudadanía de Isle of Solitude usa la ciudad 21. Port Hope y Svargrond conservan los destinos del script, distintos de sus templos.
- Las misiones activas se identifican por 64521. Se preservan los contadores 65000–65029 y se reflejan los correspondientes en el diario. Piratas y magos tienen dos encargos cada uno. Se usa el encargo activo para evitar que uno oculte al otro. Raymond usa el contador de piratas 14005.
- Cuando el donante cita una posición de jefe indefinida, se usa el permiso de la sala de `tasks.lua` si existe. Quedan sin destino verificado The Bloodtusk, Thul, Merikh the Slaughterer y Fahim the Wise. Se entregan las demás recompensas de esas tareas. El diario de rango declara fin 6 y solo tiene cinco rangos definidos.
- En Inquisition se reserva el rango de portales 1001–1006 únicamente en las posiciones y el ClientID del portal temporal. Los otros 350 objetos con AID 1001 no abren ese portal. La copia QA desactiva los registros de esos AID de las instancias de forja, imbuements, boss room y dungeon del motor y excluye 19911 y 19914 del rango de reset que se trunca a 16 bits. Los registros de premios y teletransportes genéricos ceden solo los UID reclamados por Angelion.
- Las tiendas de Obi y Willie tenían las direcciones de comercio invertidas o IDs de armas en lugar de alimentos. Se corrigieron en la copia QA. Las 31 ofertas retenidas por precio, duplicación o falta de equivalencia se detallan en la lista de NPC. El banco usa las operaciones nativas de TFS. Quedan por probar transferencias en línea, fuera de línea y cambio de monedas.
- No se activan automáticamente los 1,787 selectores de ítem de Actions y Movements que requieren comparación con TFS. Otros 117 registros de UID/AID están pendientes, incluidos 59 sin anclaje. Los comandos de privilegios, hechizos, armas, raids y mods originales requieren revisión aparte.

## Cómo reproducir

Usar una carpeta de destino nueva. El proceso normal de preparación sigue disponible sin el lote. El perfil de migración exige Python 3 y Lupa con Lua 5.5. Usa el mapa y las revisiones de `upstream.json`.

```powershell
python -m pip install lupa==2.9
python migration/prepare.py --output out/qa-nueva --angelion-scripts
python migration/checklist.py out/qa-nueva/migration-report/angelion
python -m unittest discover -s migration -p "test_*.py" -v
```

Para regenerar solo los scripts y las listas desde la copia local del motor, sin descargar ni convertir el mundo, se pueden ejecutar estos comandos desde la raíz. El primer comando reconstruye el índice y solo es necesario si se vuelve a comprobar el mapa.

```powershell
$env:PYTHONPATH = ".work/python"
python migration/map_bindings.py
python migration/angelion.py --target qa/fuentes/engine/data --output out/lote-nuevo
python migration/checklist.py out/lote-nuevo
```

El directorio del lote contiene solo la superposición para una instancia nueva, el informe detallado y, en la ejecución local, el registro de arranque. En esta máquina, la carpeta `out/Angelion-TFS-1.8-QA` contiene el datapack ensamblado con el mundo original, el esquema y la plantilla de configuración. Se omiten ejecutables, llaves, usuarios y datos de jugadores. La plantilla no es una instancia activa. Para una partida de prueba se requiere una base aislada y puertos libres.

## Evidencia histórica

Los registros locales de la sesión anterior documentan interacciones en Astra con Doublet, Small Axe, Banana Palm, dos movimientos, RH Buyer y los formularios de Pumin. Correspondían al servidor anterior con Crystal. No se contabilizaron como pruebas en partida del nuevo ensamblado.

# Rookgaard: palancas y honey flower (QA optativo)

Nueve scripts de origen adaptados; uno auditado y excluido de la activación. Fuente: Giorox/AngelionOT-Repo `028bc7b6e7060204075641a397456662ee898dd6`; destino Mateuz TFS 1.8 `f160f12ccf65532e64fd71e0972a4e4b68779db9`; mapa convertido SHA-256 `e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc`. Las posiciones y ClientID leídos del mapa constan en `anchors.json`. UID/AID son los originales.

| Clave del catálogo | Script original | Alcance |
|---|---|---|
| Action-0041–0044 | tarena/bug, wolf, troll, spider | Cuatro palancas, UID 4501–4504; cuatro muros separados |
| Action-0045 | trainwall.lua | UID 4505; muro en (32095,32173,8); distinto de los Alvo de Trainers |
| Action-0047 | bearroom.lua | UID 4507; roca en (32145,32101,11) |
| Action-0048 | katanaquestdoor.lua | UID 60048; puerta 5107→5108 y palanca de sentido inverso |
| Action-0222 | quests/HoneyFlower.lua | AID 1800 en (32005,32139,3); entrega 2984, la flor que recibe Lee’Delle |
| Action-0001–0004 | vocdoor.lua | Los cuatro accesos tienen muros este/oeste y casillas caminables norte/sur. Vocación base y promovida; rechaza laterales, diagonales y destino ocupado. |
| Movement-0017–0018 | premium.lua | Sin portar: las dos baldosas forman un cuello de paso este/oeste y los dos destinos originales al este tienen suelo no sólido. Falta rechazo en juego con dos jugadores y comprobar que la apariencia no deje el puente en un estado incorrecto; el XML original sólo registra StepIn, aunque el archivo declara StepOut. |

Las palancas no cierran sobre un jugador o criatura y conservan la posición de la palanca si falla la operación de la puerta. La flor se guarda por personaje, con una clave propia y sólo tras entregarla en el inventario; un fallo no consume la oportunidad. No migra datos de cuentas antiguas ni cambia a Lee’Delle.

Prueba reproducible desde esta carpeta: `lua test.lua .`. Ejecutada con Lua 5.5 usando dobles, no con Astra ni el servidor. Para QA local, instalar sólo los tres Lua de `data/scripts/actions` en la instancia QA del mapa fijado, con la sesión libre; verificar abrir/cerrar y cierre ocupado en cada palanca, recoger con inventario lleno, reintentar, reloguear y comprobar entrega a Lee’Delle. Para las puertas: `lua test_vocation_doors.lua .` pasa 72 combinaciones de vocación/lado y 40 guardas en Lua con dobles. Falta pasarlas con Astra desde ambos lados sin alterar la puerta nativa. No es una instalación en producción.

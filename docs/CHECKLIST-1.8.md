# Checklist de Angelion en TFS 1.8 / 8.60

El conteo usa archivos Lua de Giorox. Cada archivo se cuenta una sola vez aunque tenga varios selectores. «Adaptados» incluye los lotes previos. «Motor» identifica registros o funciones nativas con paridad jugable pendiente. «Compartidos» agrupa plantillas y variantes cubiertas por otro registro. «Reserva» queda fuera de data sin activación. «Otros» incluye seis archivos sin lógica y tres parciales, dos de ellos con selectores excluidos por catálogo. Un archivo adaptado puede conservar llamadas de compatibilidad de Mateuzkl.

| Grupo | Originales | Adaptados | De ellos, previos | Motor | Compartidos | Reserva | Otros |
|---|---:|---:|---:|---:|---:|---:|---:|
| actions | 265 | 203 | 32 | 44 | 7 | 9 | 2 |
| creaturescripts | 14 | 7 | 0 | 5 | 0 | 1 | 1 |
| globalevents | 10 | 5 | 1 | 4 | 0 | 0 | 1 |
| lib | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| movements | 170 | 134 | 7 | 6 | 11 | 18 | 1 |
| npc | 591 | 541 | 0 | 5 | 41 | 4 | 0 |
| raids | 2 | 0 | 0 | 0 | 0 | 1 | 1 |
| spells | 91 | 3 | 0 | 82 | 0 | 6 | 0 |
| talkactions | 56 | 23 | 3 | 28 | 2 | 1 | 2 |
| weapons | 4 | 0 | 0 | 3 | 0 | 0 | 1 |
| Total | 1219 | 932 | 43 | 177 | 61 | 40 | 9 |

[UID y AID con coordenadas, premios y storages](CHECK-UID-AID.md) · [Todos los Lua](CHECK-SCRIPTS.md) · [NPC y ofertas](CHECK-NPC.md) · [R7 · rutas y verificaciones](CAMBIOS-R7.md) · [60 orígenes y destinos](RUTAS-R7.md) · [Revisión de 44 Lua de R6](REVISION-R6.md) · [Pruebas y coordenadas de R6](CAMBIOS-R6.md) · [Revisión de 48 Lua de R5](REVISION-R5.md) · [Pruebas y coordenadas de R5](CAMBIOS-R5.md) · [Revisión de 108 Lua de R4](REVISION-R4.md) · [Pruebas y coordenadas de R4](CAMBIOS-R4.md) · [Cambios y pruebas R3](CAMBIOS-R3.md) · [Equipo y campos](MOVIMIENTOS-R3.md) · [Verificación offline R2](CAMBIOS-R2.md) · [Lista con coordenadas](RUTA-DOT.md) · [Excepciones](EXCEPCIONES-R2.md)

- [x] Dobles de Lua. Nueve mecanismos temporizados, 18 controles de barreras, seis palancas de muros del PR #10 y cinco cambios de suelo.
- [x] Dobles de Lua. Portales de DCQ, entrada de Pythius, Paradox, piedra de POI, espejo de Bazir y controles de acceso a comandos.
- [x] R3 con dobles de Lua. Sam, Kroox, Rose, Aldo, cofres 64111, llaves, entradas y módulos en reserva. Verificación del contenido de tres cofres en el OTBM.
- [x] R4 con dobles de Lua. Puente de Rookgaard, 91 máquinas, caña, comandos, cola de NPC, dos variantes de addons, ocho hechizos, Koshei, lava, Lighthouse, Banuta, doce placas de Paradox y permisos de jefe.
- [x] R5 con dobles de Lua. Cíclope y amuleto de Koshei, caña mecánica, cuatro equivalencias nativas, accesos de jefes, Paradox y separación de perfiles Postman.
- [x] R6 con dobles de Lua. 114 puertas, incluidas 20 postales, 60 transformaciones de ventana, cuatro alimentos, una vela, /cliport, POI y Paradox.
- [x] R7 con dobles de Lua. 42 registros de movimiento, seis portales de Inquisition, palanca 6076 y tres mecanismos de Paradox.
- [ ] Las verificaciones dentro del juego quedan a cargo del dueño.

## Pruebas con dobles de la API de TFS

Las casillas marcadas acreditan solo el comportamiento descrito en Lua 5.5. La partida en Astra, el guardado y la reconexión se comprueban por separado.

- [x] [R8 · Brotherhood y Nightmare](CAMBIOS-R8.md). Dos maestros, dos puertas, seis palancas y tres documentos sin compartir progreso con las cacerías.
- [x] Recompensas por UID y AID. Sin espacio, reintento, rechazo de posición errónea y segundo uso. Las elecciones compartidas cierran las demás opciones.
- [x] Isla del Destino. Las tres armas de caballero comparten 61904 y respetan el 61905 antiguo.
- [x] Pits of Inferno. Los siete tronos registran el avance en KV y el portal de Pumin exige 356 = 2.
- [x] Arena de Svargrond. Tres niveles, diez encuentros cada uno y rechazo de una muerte ajena.
- [x] Annihilator. Entrada de cuatro jugadores de nivel 100, seis demonios, bloqueo de sala ocupada y reinicio.
- [x] Lazaran. La entrega del cráneo avanza 17935 de 2 a 3 solo si cabe.
- [x] Ciudadanía. Las 14 casillas cambian la ciudad y el destino previsto.
- [x] Banco. Confirmaciones de depósito y retiro con saldo simulado, sin repetir el depósito.
- [ ] Inquisition. Probar los seis portales temporales, los gemelos y el vencimiento en el mapa completo.
- [ ] Verificar en Astra cada recorrido, inventario lleno, segundo jugador y persistencia tras reconectar.
- [ ] Validar diálogos, tiendas, transferencias, llaves, efectos, combate y temporizadores en QA.

## Killing in the Name of…

Las 30 tareas del NPC y las 23 entradas del diario tienen listas distintas. Las pruebas recorren aceptación, especies, descarte de invocaciones, última baja, tope, informe y repetición. Las salas con UID también se prueban ocupadas y libres con dobles. El mapa real queda por recorrer.

- [x] 1. Trolls × 100 · inicio 1510 · contador 65000
- [x] 2. Goblins × 150 · inicio 1511 · contador 65001
- [x] 3. Rotworms × 300 · inicio 1512 · contador 65002
- [x] 4. Cyclops × 500 · inicio 1513 · contador 65003
- [x] 5. Crocodiles × 300 · inicio 1514 · contador 65004 · diario 14007 · sala UID 14007
- [x] 6. Tarantulas × 300 · inicio 1515 · contador 65005 · diario 14008 · sala UID 14008
- [x] 7. Carniphilas × 150 · inicio 1516 · contador 65006 · diario 14009
- [x] 8. Stone Golems × 200 · inicio 1517 · contador 65007 · diario 14010
- [x] 9. Mammoths × 300 · inicio 1518 · contador 65008 · diario 14011
- [x] 10. Ice Golems × 300 · inicio 1519 · contador 65009 · diario 14012 · sala UID 14012
- [x] 11. Quaras Scout × 300 · inicio 1520 · contador 65010 · diario 14013
- [x] 12. Quaras × 300 · inicio 1521 · contador 65011 · diario 14014
- [x] 13. Water Elementals × 70 · inicio 1522 · contador 65012 · diario 14015
- [x] 14. Earth Elementals × 70 · inicio 1523 · contador 65013 · diario 14016
- [x] 15. Energy Elementals × 70 · inicio 1524 · contador 65014 · diario 14017
- [x] 16. Fire Elementals × 70 · inicio 1525 · contador 65015 · diario 14018
- [x] 17. Mutated Rats × 200 · inicio 1526 · contador 65016 · diario 14019 · sala UID 14019
- [x] 18. Giant Spiders × 500 · inicio 1527 · contador 65017 · diario 14020 · sala UID 14020
- [x] 19. Hydras × 2000 · inicio 1528 · contador 65018 · diario 14021 · sala UID 14021
- [x] 20. Sea Serpents × 2000 · inicio 1529 · contador 65019 · diario 14001 · sala UID 14001
- [x] 21. Behemoths × 2000 · inicio 1530 · contador 65020 · diario 14022 · sala UID 14022
- [x] 22. Serpents Spawn × 1500 · inicio 1531 · contador 65021 · diario 14002 · sala UID 14002
- [x] 23. Green Djinns × 500 · inicio 1532 · contador 65022
- [x] 24. Blue Djinns × 500 · inicio 1533 · contador 65023
- [x] 25. Pirates × 3000 · inicio 1534 · contador 65024 · sala UID 14005
- [x] 26. Pirates × 3000 · inicio 1535 · contador 65025
- [x] 27. Minotaurs × 5000 · inicio 1536 · contador 65026 · diario 14004 · sala UID 14004
- [x] 28. Magicians × 4000 · inicio 1537 · contador 65027 · diario 14003 · sala UID 14003
- [x] 29. Magicians × 1000 · inicio 1538 · contador 65028
- [x] 30. Demons × 6666 · inicio 1539 · contador 65029 · diario 14006

### Las 23 misiones del XML

El inicio usa 14503. Los puntos se reflejan en 14501 y el rango en 14502. El XML define rango máximo 6, pero solo hay cinco ascensos en el diálogo original. Queda por verificar la visualización y el cierre de cada misión en el cliente.

- [ ] Paw and Fur - Hunting Elite · storage 14501 · 0 a 100
- [ ] Paw and Fur - Rank · storage 14502 · 0 a 6
- [ ] Paw and Fur: Energy Elementals · storage 14017 · 0 a 70
- [ ] Paw and Fur: Mutated Rats · storage 14019 · 0 a 200
- [ ] Paw and Fur: Earth Elementals · storage 14016 · 0 a 70
- [ ] Paw and Fur: Carniphilas · storage 14009 · 0 a 150
- [ ] Paw and Fur: Quara Scouts · storage 14013 · 0 a 300
- [ ] Paw and Fur: Demons · storage 14006 · 0 a 6666
- [ ] Paw and Fur: Behemoths · storage 14022 · 0 a 2000
- [ ] Paw and Fur: Giant Spiders · storage 14020 · 0 a 500
- [ ] Paw and Fur: Serpent Spawns · storage 14002 · 0 a 1500
- [ ] Paw and Fur: Water Elementals · storage 14015 · 0 a 70
- [ ] Paw and Fur: Hydras · storage 14021 · 0 a 2000
- [ ] Paw and Fur: Stone Golems · storage 14010 · 0 a 200
- [ ] Paw and Fur: Quaras · storage 14014 · 0 a 300
- [ ] Paw and Fur: Sea Serpents · storage 14001 · 0 a 2000
- [ ] Turmoil of War · storage 14004 · 0 a 5000
- [ ] Paw and Fur: Crocodiles · storage 14007 · 0 a 300
- [ ] Paw and Fur: Fire Elementals · storage 14018 · 0 a 70
- [ ] Paw and Fur: Ice Golems · storage 14012 · 0 a 300
- [ ] Paw and Fur: Tarantulas · storage 14008 · 0 a 300
- [ ] Paw and Fur: Mammoths · storage 14011 · 0 a 300
- [ ] Lugri: Necromancers and Priestesses · storage 14003 · 0 a 4000

## Pendientes prioritarios

- [ ] Validar los dos cofres 64111 en el cliente. Faltan los UID 10300 a 10303 y 64115 en el mapa.
- [ ] Quedan 7 selectores de uso excluidos o retenidos y 10 conflictos de equipo y campos. Verificar la creación de campos fuera del combate.
- [ ] Validar en el cliente los mecanismos de R2. AID 6462 conserva el anillo mientras falten los árboles.
- [ ] Verificar la paridad de los registros nativos y los cambios de permisos, economía y palabras de hechizo.
- [ ] Revisar los mods XML AntiBot y First Items por separado. No forman parte de los 1,219 Lua.

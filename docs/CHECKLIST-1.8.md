# Checklist de Angelion en TFS 1.8 / 8.60

El conteo usa archivos Lua de Giorox. Cada archivo se cuenta una sola vez aunque tenga varios selectores. La columna «Adaptados» incluye los lotes previos integrados. «Pendientes» incluye los parciales y las fuentes sin registro. Un archivo adaptado puede conservar llamadas de compatibilidad de Mateuzkl.

| Grupo | Originales | Adaptados | De ellos, previos | Pendientes |
|---|---:|---:|---:|---:|
| actions | 265 | 137 | 22 | 128 |
| creaturescripts | 14 | 3 | 0 | 11 |
| globalevents | 10 | 1 | 1 | 9 |
| lib | 16 | 1 | 0 | 15 |
| movements | 170 | 106 | 2 | 64 |
| npc | 591 | 531 | 0 | 60 |
| raids | 2 | 0 | 0 | 2 |
| spells | 91 | 0 | 0 | 91 |
| talkactions | 56 | 3 | 3 | 53 |
| weapons | 4 | 0 | 0 | 4 |
| Total | 1219 | 782 | 28 | 437 |

[UID y AID con coordenadas, premios y storages](CHECK-UID-AID.md) · [Todos los Lua](CHECK-SCRIPTS.md) · [NPC y ofertas](CHECK-NPC.md) · [Arranque, decisiones y límites](PRUEBAS-1.8.md)

## Pruebas con dobles de la API de TFS

Las casillas marcadas acreditan solo el comportamiento descrito en Lua 5.5. La partida en Astra, el guardado y la reconexión se comprueban por separado.

- [x] Recompensas por UID y AID. Sin espacio, reintento, rechazo de posición errónea y segundo uso. Las elecciones compartidas cierran las demás opciones.
- [x] Isla del Destino. Las tres armas de caballero comparten 61904 y respetan el 61905 antiguo.
- [x] Pits of Inferno. Los siete tronos marcan su storage y el portal de Pumin exige 356 = 2.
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

- [ ] Resolver el UID 64111 duplicado y los UID 10300 a 10303 y 64115 ausentes en el mapa.
- [ ] Revisar los selectores de ítem contra las acciones y movimientos nativos antes de sustituirlos.
- [ ] Completar Azerus, los interruptores de Demon Helmet y Dreamer’s Challenge, el mecanismo de cofres generales y los temporizadores que aún no tienen callback.
- [ ] Comparar hechizos, armas, raids, comandos, eventos y bibliotecas del donante con sus implementaciones nativas.
- [ ] Revisar los mods XML AntiBot y First Items por separado. No forman parte de los 1,219 Lua.

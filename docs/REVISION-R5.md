# Revisión de los 48 Lua de R5

Inventario a partir de 44 archivos en reserva y cuatro parciales de R4. Se cuenta cada fuente una vez. La selección de TFS se valida contra sus registros y sus callbacks. Los módulos históricos se conservan fuera de data. [Escenarios y pruebas](CAMBIOS-R5.md).

## Cubiertos por TFS (4)

- [x] data/actions/scripts/other/present.lua · Regalo explosivo 906. TFS muestra fuego en el jugador y consume el regalo. · data/scripts/actions/others/explosive_present.lua
- [x] data/movements/scripts/pythius1.lua · Maceta 306 a 316. TFS acepta solo semillas 647. El nombre del archivo no corresponde al jefe. · data/scripts/movements/others/seeds.lua
- [x] data/spells/scripts/attack/strong energy strike.lua · Strong Energy Strike · exori gran vis · ID 151. Se mantienen las fórmulas y restricciones nativas. · data/scripts/spells/attack/sorcerer/strong_energy_strike.lua
- [x] data/spells/scripts/attack/strong ice strike.lua · Strong Ice Strike · exori gran frigo · ID 152. Se mantienen las fórmulas y restricciones nativas. · data/scripts/spells/attack/druid/strong_ice_strike.lua

## Parciales (4)

- [ ] data/actions/scripts/foods/food.lua · Usos compatibles. Excluidos 8040 (velvet mantle).
- [ ] data/actions/scripts/other/doors.lua · Usos compatibles. Excluidos 5747 (earth pile), 8267 (stone wall), 8268 (stone wall), 9569 (limestone window).
- [ ] data/actions/scripts/other/windows.lua · Usos compatibles. Excluidos 5304 (white stone railing).
- [ ] data/talkactions/scripts/gamemaster.lua · /cliport ya es nativo. /squelch requiere un filtro anterior al envío de mensajes privados en C++.

## En reserva (40)

- [ ] data/actions/scripts/other/LavaLever.lua · Sin activar · Use UID 56330, Use UID 56331 · En 32915/32215/15 ya está Infernatil 10286 y falta la segunda palanca.
- [ ] data/actions/scripts/other/czerwone drzwi.lua · Falta puerta con AID 42261. La orientación sola no identifica una puerta.
- [ ] data/actions/scripts/other/skrot_poidrzwi.lua · Falta la puerta AID 61133 para el atajo de POI.
- [ ] data/actions/scripts/other/yalahar drzwi.lua · Falta la puerta AID 58266. El Lua exige 102500, distinto del progreso 58266 de Azerus y Palimuth.
- [ ] data/actions/scripts/paradox_actions/paradox_reward.lua · Falta vincular los cuatro cofres sin UID con sus premios. Las placas indican huevo, oro, talons y varita. El Lua ofrece talons, oro, varita y llave. Los AID 9901–9904 quedan sin entrega.
- [ ] data/actions/scripts/quests/fanfare_quest.lua · Sin activar · Use UID 57346 · AID 3520 identifica tres puertas de destino, no el cofre de la llave.
- [ ] data/actions/scripts/quests/key.lua · Callback independiente. Falta el registro XML original. El original dice llave pero entrega 400 monedas de cristal.
- [ ] data/actions/scripts/quests/lastdoor.lua · Faltan registro y UID 5999. El Lua exige ocho marcas y el perfil POI conserva siete tronos.
- [ ] data/actions/scripts/tools/fishin2g.lua · Sin selector XML. Las cañas 3483 y 9306 tienen manejadores. Las probabilidades y la tabla incompleta de botín no permiten sustituirlos.
- [ ] data/creaturescripts/scripts/enter.lua · Falta registro Login y autorización para anunciar conexiones de personal.
- [ ] data/movements/scripts/Koshei the Deathless.lua · AID 21190/21191 ausentes. El spawn de 33271/32406/12 ya crea al jefe. Falta un disparador de entrada sin duplicar el spawn.
- [ ] data/movements/scripts/PythiusTheRotten/PythiusTheRotten_Exit.lua · Sin activar · AddItem UID 60127, StepIn UID 60127 · El destino del original pertenece a otro mapa.
- [ ] data/movements/scripts/dcq/teleport_tower.lua · Sin activar · StepIn AID 9631 · 32369/32241/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower1.lua · Sin activar · StepIn AID 9632 · 32753/32344/14 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower2.lua · Sin activar · StepIn AID 9633 · 32360/31782/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower3.lua · Sin activar · StepIn AID 9634 · 32732/31634/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower4.lua · Sin activar · StepIn AID 9635 · 32649/31925/11 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower5.lua · Sin activar · StepIn AID 9636 · 32153/32457/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower6.lua · Sin activar · StepIn AID 9637 · 33213/32454/1 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower7.lua · Sin activar · StepIn AID 9638 · 32479/32102/15 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower8.lua · Sin activar · StepIn AID 9639 · 33194/32853/8 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/holyicon.lua · Falta el UID 7232 de origen. 32716/32347/7 es el destino con coste de un icono.
- [ ] data/movements/scripts/poilast.lua · Falta la casilla de llegada, la octava marca y el uso confirmado de 83422.
- [ ] data/movements/scripts/pythius.lua · Falta el AID 14061 de origen. El destino 32578/31405/15 difiere del portal de entrada vigente.
- [ ] data/movements/scripts/rokbridge.lua · Faltan los UID 10300–10303. El mapa actual asigna Rookgaard a la ciudad 6 y el Lua indica 15.
- [ ] data/movements/scripts/task/demodras.lua · UID 14506 en 32769/32290/10. Falta la concesión del permiso 14506. La variante antigua pide 16730 y marca 16733.
- [ ] data/movements/scripts/task/revange.lua · UID 14505 en 32877/32583/7. Falta la concesión del permiso 14505. La variante antigua pide 16693 y marca 16694.
- [ ] data/movements/scripts/trainingmonk.lua · Sin activar · StepIn UID 16000 · Faltan las 123 plazas de entrenamiento con UID 17000–17122.
- [ ] data/npc/scripts/Sell/food.lua · Tienda sin NPC asignado.
- [ ] data/npc/scripts/Sell/tools.lua · Tienda sin NPC asignado.
- [ ] data/npc/scripts/The Bone Master.lua · Variante sin activar. Los XML usan otra progresión.
- [ ] data/npc/scripts/The Dream Master.lua · Variante sin activar. Los XML usan otra progresión.
- [ ] data/raids/scripts/raidevent.lua · Ejemplo sin incursión ni intervalo definidos.
- [ ] data/spells/scripts/attack/apocalypse.lua · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/attack/combustion.lua · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/attack/manadepleter.lua · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/attack/strong death strike.lua · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/support/drunk.lua · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/support/magic prison.lua · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/talkactions/scripts/bantime.lua · Faltan palabra y registro del comando. El ban nativo tiene otra duración.

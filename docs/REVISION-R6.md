# Revisión de los 44 Lua de R6

Partimos de 40 reservas y cuatro parciales. Las casillas indican cobertura offline del archivo. El estado dentro del juego queda pendiente en [la ruta de pruebas](CAMBIOS-R6.md).

## Cobertura nativa (1)

- [x] data/actions/scripts/other/windows.lua · Selector nativo · 60 transformaciones nativas en ambos sentidos. El ServerID 5305 devuelve false en el Lua original y la barandilla 5304 queda sin registro.

## Parciales (3)

- [ ] data/actions/scripts/foods/food.lua · Selectores válidos · Cuatro alimentos y la vela usan la API de TFS. Los seis helados conservan la duración nativa. El 8040 es una armadura y queda excluido.
- [ ] data/actions/scripts/other/doors.lua · Selectores válidos · 114 puertas verificadas offline, incluidas 20 junto a buzones. Quedan fuera 5747 (tierra), 8267 y 8268 (muros) y 9569 (ventana). Otras categorías conservan su lógica nativa.
- [ ] data/talkactions/scripts/gamemaster.lua · Parcial · /cliport ya es nativo. /squelch requiere un filtro anterior al envío de mensajes privados en C++.

## En reserva (40)

- [ ] data/actions/scripts/other/LavaLever.lua · Use UID 56330, Use UID 56331 · En 32915/32215/15 ya está Infernatil 10286 y falta la segunda palanca.
- [ ] data/actions/scripts/other/czerwone drzwi.lua · Use AID 42261 · Falta puerta con AID 42261. La orientación sola no identifica una puerta.
- [ ] data/actions/scripts/other/skrot_poidrzwi.lua · Use AID 61133 · Falta la puerta AID 61133 para el atajo de POI.
- [ ] data/actions/scripts/other/yalahar drzwi.lua · Use AID 58266 · Palimuth y Azerus escriben 102500 y 58266. La puerta exige 102500 y falta el AID físico 58266.
- [ ] data/actions/scripts/paradox_actions/paradox_reward.lua · Use AID 9901, Use AID 9902, Use AID 9903, Use AID 9904 · Falta vincular los cuatro cofres sin UID con sus premios. Las placas indican huevo, oro, talons y varita. El Lua ofrece talons, oro, varita y llave. Los AID 9901–9904 quedan sin entrega.
- [ ] data/actions/scripts/quests/fanfare_quest.lua · Use UID 57346 · AID 3520 identifica tres puertas de destino, no el cofre de la llave.
- [ ] data/actions/scripts/quests/key.lua · Sin XML · Callback independiente. Falta el registro XML original. El original dice llave pero entrega 400 monedas de cristal.
- [ ] data/actions/scripts/quests/lastdoor.lua · Sin XML · Faltan registro y UID 5999. El Lua exige ocho marcas y el perfil POI conserva siete tronos. Ningún otro Lua menciona 10006. El módulo rechaza el acceso incluso con los siete tronos.
- [ ] data/actions/scripts/tools/fishin2g.lua · Sin XML · Sin selector XML. Las cañas 3483 y 9306 tienen manejadores. Las probabilidades y la tabla incompleta de botín no permiten sustituirlos.
- [ ] data/creaturescripts/scripts/enter.lua · Sin XML · Anuncio de conexión del personal sin registro Login.
- [ ] data/movements/scripts/Koshei the Deathless.lua · StepIn AID 21190, StepIn AID 21191 · AID 21190/21191 ausentes. El spawn de 33271/32406/12 ya crea al jefe. Falta un disparador de entrada sin duplicar el spawn.
- [ ] data/movements/scripts/PythiusTheRotten/PythiusTheRotten_Exit.lua · AddItem UID 60127, StepIn UID 60127 · El destino del original pertenece a otro mapa.
- [ ] data/movements/scripts/dcq/teleport_tower.lua · StepIn AID 9631 · 32369/32241/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower1.lua · StepIn AID 9632 · 32753/32344/14 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower2.lua · StepIn AID 9633 · 32360/31782/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower3.lua · StepIn AID 9634 · 32732/31634/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower4.lua · StepIn AID 9635 · 32649/31925/11 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower5.lua · StepIn AID 9636 · 32153/32457/7 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower6.lua · StepIn AID 9637 · 33213/32454/1 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower7.lua · StepIn AID 9638 · 32479/32102/15 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/dcq/teleport_tower8.lua · StepIn AID 9639 · 33194/32853/8 es destino. Falta el origen del viaje de pago.
- [ ] data/movements/scripts/holyicon.lua · StepIn UID 7232 · Falta el UID 7232 de origen. 32716/32347/7 es el destino con coste de un icono.
- [ ] data/movements/scripts/poilast.lua · Sin XML · Falta la casilla de llegada, la octava marca y el uso confirmado de 83422. Ningún otro Lua menciona 10006. El módulo rechaza el acceso incluso con los siete tronos.
- [ ] data/movements/scripts/pythius.lua · StepIn AID 14061 · Falta el AID 14061 de origen. El destino 32578/31405/15 difiere del portal de entrada vigente.
- [ ] data/movements/scripts/rokbridge.lua · StepIn UID 10300, StepIn UID 10301, StepIn UID 10302, StepIn UID 10303 · Faltan los UID 10300–10303. El mapa actual asigna Rookgaard a la ciudad 6 y el Lua indica 15.
- [ ] data/movements/scripts/task/demodras.lua · StepIn AID 16345 · UID 14506 en 32769/32290/10. Falta la concesión del permiso 14506. La variante antigua pide 16730 y marca 16733. Ninguna de las 30 tareas concede este UID.
- [ ] data/movements/scripts/task/revange.lua · StepIn AID 16335 · UID 14505 en 32877/32583/7. Falta la concesión del permiso 14505. La variante antigua pide 16693 y marca 16694. Ninguna de las 30 tareas concede este UID.
- [ ] data/movements/scripts/trainingmonk.lua · StepIn UID 16000 · Faltan las 123 plazas de entrenamiento con UID 17000–17122.
- [ ] data/npc/scripts/Sell/food.lua · Sin XML · Tienda sin NPC asignado.
- [ ] data/npc/scripts/Sell/tools.lua · Sin XML · Tienda sin NPC asignado.
- [ ] data/npc/scripts/The Bone Master.lua · Sin XML · Variante sin activar. Los XML usan otra progresión.
- [ ] data/npc/scripts/The Dream Master.lua · Sin XML · Variante sin activar. Los XML usan otra progresión.
- [ ] data/raids/scripts/raidevent.lua · Sin XML · Ejemplo sin incursión ni intervalo definidos.
- [ ] data/spells/scripts/attack/apocalypse.lua · Sin XML · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/attack/combustion.lua · Sin XML · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/attack/manadepleter.lua · Sin XML · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/attack/strong death strike.lua · Sin XML · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/support/drunk.lua · Sin XML · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/spells/scripts/support/magic prison.lua · Sin XML · Sin registro XML ni equivalente confirmado. Faltan el tipo de lanzamiento, coste y restricciones de uso.
- [ ] data/talkactions/scripts/bantime.lua · Sin XML · Faltan palabra y registro del comando. El ban nativo tiene otra duración.

## Puertas

Las 114 posiciones del OTBM se probaron con dobles. Los ID de tipo corresponden al cliente 8.60. Hay 78 puertas con AID 100 sin marca, 14 que exigen progreso positivo, dos que exigen rango 4 de su orden y 20 junto a buzones que requieren Rank 5 y Door 1. Sin la tabla de Postman se deniega el acceso postal. Falta verificar cada paso en el cliente.

| Juego | AID | x/y/z | Cerrada → abierta | Requisito |
|---|---:|---|---|---|
| ☐ | 0 | 32059/32733/13 | 5289 → 5290 | Archpostman · buzón 32059/32732/13 |
| ☐ | 0 | 32535/31970/7 | 1644 → 1645 | Archpostman · buzón 32535/31969/7 |
| ☐ | 0 | 33201/31064/9 | 9874 → 9875 | Archpostman · buzón 33200/31064/9 |
| ☐ | 100 | 31921/32652/8 | 5122 → 5123 | Archpostman · buzón 31921/32651/8 |
| ☐ | 100 | 31934/32838/7 | 5287 → 5288 | Sin marca |
| ☐ | 100 | 31978/32856/3 | 5287 → 5288 | Sin marca |
| ☐ | 100 | 32008/32863/5 | 5289 → 5290 | Archpostman · buzón 32008/32862/5 |
| ☐ | 100 | 32084/32776/11 | 5745 → 5746 | Sin marca |
| ☐ | 100 | 32101/31264/7 | 7040 → 7041 | Archpostman · buzón 32101/31263/7 |
| ☐ | 100 | 32134/31095/6 | 7040 → 7041 | Sin marca |
| ☐ | 100 | 32148/31122/11 | 7049 → 7050 | Archpostman · buzón 32147/31122/11 |
| ☐ | 100 | 32169/31933/7 | 1644 → 1645 | Sin marca |
| ☐ | 100 | 32171/31936/7 | 1642 → 1643 | Sin marca |
| ☐ | 100 | 32223/31872/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32223/31875/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32223/31878/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32223/31881/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32223/31884/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32223/31887/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32223/31890/14 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32246/31861/14 | 5113 → 5114 | Sin marca |
| ☐ | 100 | 32246/31862/14 | 5113 → 5114 | Sin marca |
| ☐ | 100 | 32316/32264/8 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 32369/32796/10 | 1644 → 1645 | Sin marca |
| ☐ | 100 | 32386/32951/7 | 5289 → 5290 | Archpostman · buzón 32386/32950/7 |
| ☐ | 100 | 32423/32096/15 | 5104 → 5105 | Archpostman · buzón 32423/32095/15 |
| ☐ | 100 | 32441/31912/12 | 5113 → 5114 | Sin marca |
| ☐ | 100 | 32448/31965/10 | 5104 → 5105 | Archpostman · buzón 32448/31964/10 |
| ☐ | 100 | 32453/31975/10 | 5113 → 5114 | Archpostman · buzón 32454/31975/10 |
| ☐ | 100 | 32455/31975/10 | 5113 → 5114 | Archpostman · buzón 32454/31975/10 |
| ☐ | 100 | 32459/31965/10 | 5104 → 5105 | Archpostman · buzón 32459/31964/10 |
| ☐ | 100 | 32542/32143/7 | 1642 → 1643 | Sin marca |
| ☐ | 100 | 32576/31923/12 | 7723 → 7724 | Sin marca |
| ☐ | 100 | 32615/31435/7 | 5289 → 5290 | Archpostman · buzón 32615/31434/7 |
| ☐ | 100 | 32673/31121/7 | 5287 → 5288 | Sin marca |
| ☐ | 100 | 32681/31992/14 | 7723 → 7724 | Sin marca |
| ☐ | 100 | 32693/31085/7 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32699/31184/9 | 8361 → 8362 | Sin marca |
| ☐ | 100 | 32700/31123/7 | 5287 → 5288 | Sin marca |
| ☐ | 100 | 32771/31355/5 | 6260 → 6261 | Sin marca |
| ☐ | 100 | 32783/31193/8 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32786/31286/8 | 5287 → 5288 | Sin marca |
| ☐ | 100 | 32801/31220/7 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32802/31314/7 | 5287 → 5288 | Sin marca |
| ☐ | 100 | 32803/31220/7 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32821/31112/7 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32822/31112/7 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32862/32519/11 | 5122 → 5123 | Sin marca |
| ☐ | 100 | 32869/31105/7 | 1674 → 1675 | Sin marca |
| ☐ | 100 | 32869/31106/7 | 1674 → 1675 | Sin marca |
| ☐ | 100 | 32879/31260/8 | 8363 → 8364 | Sin marca |
| ☐ | 100 | 32885/31259/10 | 8363 → 8364 | Sin marca |
| ☐ | 100 | 32902/31292/10 | 8363 → 8364 | Sin marca |
| ☐ | 100 | 32906/31209/14 | 8261 → 8262 | Sin marca |
| ☐ | 100 | 32939/31775/9 | 6260 → 6261 | Sin marca |
| ☐ | 100 | 32948/31465/7 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32950/31203/13 | 8363 → 8364 | Sin marca |
| ☐ | 100 | 32950/31207/13 | 8363 → 8364 | Sin marca |
| ☐ | 100 | 32950/31464/6 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32950/31474/6 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32953/31450/6 | 8261 → 8262 | Sin marca |
| ☐ | 100 | 32953/31451/4 | 8261 → 8262 | Sin marca |
| ☐ | 100 | 32953/31460/7 | 8261 → 8262 | Sin marca |
| ☐ | 100 | 32953/31469/7 | 8261 → 8262 | Sin marca |
| ☐ | 100 | 32956/31446/8 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32956/31468/6 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32956/31481/6 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32958/31465/7 | 8259 → 8260 | Sin marca |
| ☐ | 100 | 32962/31487/6 | 8261 → 8262 | Archpostman · buzón 32962/31486/6 |
| ☐ | 100 | 32965/31205/14 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32971/31778/7 | 1642 → 1643 | Archpostman · buzón 32970/31778/7 |
| ☐ | 100 | 32975/31148/14 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 32982/31439/3 | 6260 → 6261 | Sin marca |
| ☐ | 100 | 32990/31547/4 | 6260 → 6261 | Sin marca |
| ☐ | 100 | 32995/32447/7 | 5104 → 5105 | Archpostman · buzón 32995/32446/7 |
| ☐ | 100 | 33034/32620/6 | 1674 → 1675 | Sin marca |
| ☐ | 100 | 33038/32632/1 | 1674 → 1675 | Sin marca |
| ☐ | 100 | 33046/31302/7 | 6260 → 6261 | Sin marca |
| ☐ | 100 | 33047/31295/7 | 6258 → 6259 | Sin marca |
| ☐ | 100 | 33047/32626/6 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 33060/31529/10 | 7723 → 7724 | Sin marca |
| ☐ | 100 | 33061/31529/10 | 7723 → 7724 | Sin marca |
| ☐ | 100 | 33062/31529/10 | 7723 → 7724 | Sin marca |
| ☐ | 100 | 33076/31212/7 | 11248 → 11249 | Archpostman · buzón 33075/31212/7 |
| ☐ | 100 | 33083/32185/8 | 5104 → 5105 | Archpostman · buzón 33083/32184/8 |
| ☐ | 100 | 33097/32531/1 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 33100/32518/7 | 1676 → 1677 | Sin marca |
| ☐ | 100 | 33106/32532/6 | 1674 → 1675 | Sin marca |
| ☐ | 100 | 33122/32765/14 | 1662 → 1663 | Sin marca |
| ☐ | 100 | 33161/31264/10 | 9874 → 9875 | Sin marca |
| ☐ | 100 | 33161/31265/10 | 9874 → 9875 | Sin marca |
| ☐ | 100 | 33165/31600/15 | 5113 → 5114 | Sin marca |
| ☐ | 100 | 33184/32665/15 | 1660 → 1661 | Sin marca |
| ☐ | 100 | 33216/31671/13 | 5113 → 5114 | Sin marca |
| ☐ | 100 | 33247/32534/8 | 6258 → 6259 | Sin marca |
| ☐ | 100 | 33271/31657/8 | 5104 → 5105 | Archpostman · buzón 33271/31656/8 |
| ☐ | 100 | 33307/32291/7 | 5104 → 5105 | Sin marca |
| ☐ | 100 | 33348/31412/8 | 9874 → 9875 | Sin marca |
| ☐ | 4767 | 33061/31025/7 | 9865 → 9866 | Storage 4767 > 0 |
| ☐ | 6079 | 32320/32258/9 | 5104 → 5105 | Storage 6079 > 0 |
| ☐ | 8647 | 33080/31019/2 | 9865 → 9866 | Storage 8647 > 0 |
| ☐ | 10510 | 32780/31205/7 | 1674 → 1675 | Storage 10510 > 0 |
| ☐ | 10510 | 32780/31208/7 | 1674 → 1675 | Storage 10510 > 0 |
| ☐ | 13059 | 32872/31957/11 | 5104 → 5105 | Storage 13059 > 0 |
| ☐ | 15005 | 32839/32226/14 | 5113 → 5114 | [Rango 4 de Nightmare](CAMBIOS-R8.md) |
| ☐ | 15006 | 32787/32227/14 | 5113 → 5114 | [Rango 4 de Brotherhood](CAMBIOS-R8.md) |
| ☐ | 25235 | 32953/31460/9 | 8259 → 8260 | Storage 25235 > 0 |
| ☐ | 32700 | 32360/32808/6 | 1674 → 1675 | Storage 32700 > 0 |
| ☐ | 32700 | 32500/31622/6 | 1642 → 1643 | Storage 32700 > 0 |
| ☐ | 32700 | 32815/32328/8 | 1644 → 1645 | Storage 32700 > 0 |
| ☐ | 32700 | 32817/32328/8 | 1644 → 1645 | Storage 32700 > 0 |
| ☐ | 36205 | 33269/32446/12 | 5131 → 5132 | Storage 36205 > 0 |
| ☐ | 39561 | 33330/31411/8 | 9874 → 9875 | Storage 39561 > 0 |
| ☐ | 42535 | 32455/31967/14 | 1644 → 1645 | Storage 42535 > 0 |

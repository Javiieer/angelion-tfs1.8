# Revisión de los 108 Lua de R4

Se parte de los 83 archivos de reserva y los 25 restantes de R3. Cada fila corresponde a una fuente. Las variantes comparten una función con otro registro y pueden tener diferencias de comportamiento. Las cifras y [pruebas con coordenadas](CAMBIOS-R4.md) distinguen el código activo en QA de los módulos de reserva.

## Anclaje recuperado (2)

- `data/actions/scripts/quests/lighthouse.lua` · Lighthouse · AID antiguo 12901 · AID 2000 y UID 46574 en 32225/32265/10 · premio 3305 · storage 5601
- `data/actions/scripts/quests/lighthouse2.lua` · Lighthouse · AID antiguo 12902 · AID 2000 y UID 46575 en 32226/32265/10 · premio 3421 · storage 5600

## Biblioteca adaptada (7)

- `data/actions/lib/actions.lua` · Listas de herramientas y adaptador de destroyItem al jugador y objeto de TFS.
- `data/lib/000-constant.lua` · Constantes del motor y tablas de pesca y encantamiento en ServerID original.
- `data/lib/050-function.lua` · Nombres, propiedades de objetos, posición, vocación y grupo.
- `data/lib/100-compat.lua` · Alias de diálogo, posición y storage en el entorno privado de cada script.
- `data/npc/lib/npc.lua` · NpcSystem, tienda, posición y distancia al NPC en el entorno de Angelion.
- `data/npc/lib/npcsystem/queue.lua` · Cola por instancia que descarta jugadores desconectados y duplicados.
- `data/spells/lib/spells.lua` · 19 áreas de combate originales disponibles localmente sin sustituir las globales.

## Biblioteca nativa (5)

- `data/npc/lib/npcsystem/keywordhandler.lua` · El perfil XML usa el cargador y las clases de data/npc/lib/npcsystem de TFS 1.8.
- `data/npc/lib/npcsystem/main.lua` · El perfil XML usa el cargador y las clases de data/npc/lib/npcsystem de TFS 1.8.
- `data/npc/lib/npcsystem/modules.lua` · El perfil XML usa el cargador y las clases de data/npc/lib/npcsystem de TFS 1.8.
- `data/npc/lib/npcsystem/npchandler.lua` · El perfil XML usa el cargador y las clases de data/npc/lib/npcsystem de TFS 1.8.
- `data/npc/lib/npcsystem/npcsystem.lua` · El perfil XML usa el cargador y las clases de data/npc/lib/npcsystem de TFS 1.8.

## Biblioteca sin código (6)

- `data/creaturescripts/lib/creaturescripts.lua` · Archivo vacío o formado por comentarios.
- `data/globalevents/lib/globalevents.lua` · Archivo vacío o formado por comentarios.
- `data/movements/lib/movements.lua` · Archivo vacío o formado por comentarios.
- `data/raids/lib/raids.lua` · Archivo vacío o formado por comentarios.
- `data/talkactions/lib/talkactions.lua` · Archivo vacío o formado por comentarios.
- `data/weapons/lib/weapons.lua` · Archivo vacío o formado por comentarios.

## Comando (3)

- `data/globalevents/scripts/uptime.lua` · !uptime · Tiempo y jugadores a petición del usuario. Sin inventar un intervalo de anuncios.
- `data/talkactions/scripts/pvpinfo.lua` · !pvp info consulta las reglas de este mundo. La calavera negra reemplaza el antiguo límite de ban.
- `data/talkactions/scripts/vipinfo.lua` · !serverinfo · Muestra la tasa de aparición sin anunciar una compra VIP inexistente.

## Comando GM (1)

- `data/talkactions/scripts/notations.lua` · /notations lee las últimas 20 entradas KV de la cuenta por mundo. Lectura de bans en un solo mundo.

## Compilado sin XML (17)

- `data/actions/scripts/other/present.lua` · Callback independiente. Falta el registro XML original.
- `data/actions/scripts/quests/key.lua` · Callback independiente. Falta el registro XML original. El original dice llave pero entrega 400 monedas de cristal.
- `data/actions/scripts/quests/lastdoor.lua` · Callback independiente. Falta el registro XML original.
- `data/actions/scripts/tools/fishin2g.lua` · Callback independiente. Falta el registro XML original.
- `data/creaturescripts/scripts/enter.lua` · Callback independiente. Falta el registro XML original.
- `data/movements/scripts/poilast.lua` · Callback independiente. Falta el registro XML original.
- `data/movements/scripts/pythius1.lua` · Callback independiente. Falta el registro XML original.
- `data/raids/scripts/raidevent.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/attack/apocalypse.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/attack/combustion.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/attack/manadepleter.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/attack/strong death strike.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/attack/strong energy strike.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/attack/strong ice strike.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/support/drunk.lua` · Callback independiente. Falta el registro XML original.
- `data/spells/scripts/support/magic prison.lua` · Callback independiente. Falta el registro XML original.
- `data/talkactions/scripts/bantime.lua` · Callback independiente. Falta el registro XML original.

## Compilado sin anclaje (23)

- `data/actions/scripts/other/LavaLever.lua` · Sin activar · Use UID 56330, Use UID 56331 · En 32915/32215/15 ya está Infernatil 10286 y falta la segunda palanca.
- `data/actions/scripts/other/czerwone drzwi.lua` · Sin activar · Use AID 42261
- `data/actions/scripts/other/skrot_poidrzwi.lua` · Sin activar · Use AID 61133
- `data/actions/scripts/other/yalahar drzwi.lua` · Sin activar · Use AID 58266
- `data/actions/scripts/paradox_actions/paradox_reward.lua` · Sin activar · Use AID 9901, Use AID 9902, Use AID 9903, Use AID 9904 · Cuatro cofres vacíos sin UID en 32477–32480/31900/1. El Lua usa 5045–5048 y los premios difieren de las placas.
- `data/actions/scripts/quests/fanfare_quest.lua` · Sin activar · Use UID 57346 · AID 3520 identifica tres puertas de destino, no el cofre de la llave.
- `data/movements/scripts/Koshei the Deathless.lua` · Sin activar · StepIn AID 21190, StepIn AID 21191
- `data/movements/scripts/PythiusTheRotten/PythiusTheRotten_Exit.lua` · Sin activar · AddItem UID 60127, StepIn UID 60127 · El destino del original pertenece a otro mapa.
- `data/movements/scripts/dcq/teleport_tower.lua` · Sin activar · StepIn AID 9631
- `data/movements/scripts/dcq/teleport_tower1.lua` · Sin activar · StepIn AID 9632
- `data/movements/scripts/dcq/teleport_tower2.lua` · Sin activar · StepIn AID 9633
- `data/movements/scripts/dcq/teleport_tower3.lua` · Sin activar · StepIn AID 9634
- `data/movements/scripts/dcq/teleport_tower4.lua` · Sin activar · StepIn AID 9635
- `data/movements/scripts/dcq/teleport_tower5.lua` · Sin activar · StepIn AID 9636
- `data/movements/scripts/dcq/teleport_tower6.lua` · Sin activar · StepIn AID 9637
- `data/movements/scripts/dcq/teleport_tower7.lua` · Sin activar · StepIn AID 9638
- `data/movements/scripts/dcq/teleport_tower8.lua` · Sin activar · StepIn AID 9639
- `data/movements/scripts/holyicon.lua` · Sin activar · StepIn UID 7232
- `data/movements/scripts/pythius.lua` · Sin activar · StepIn AID 14061
- `data/movements/scripts/rokbridge.lua` · Sin activar · StepIn UID 10300, StepIn UID 10301, StepIn UID 10302, StepIn UID 10303
- `data/movements/scripts/task/demodras.lua` · Demodras · AID anterior 16345 · UID 14506 en 32769/32290/10 · salida 32748/32286/10 · Falta una fuente comprobada para el permiso 14506.
- `data/movements/scripts/task/revange.lua` · Tiquandas Revenge · AID anterior 16335 · UID 14505 en 32877/32583/7 · salida 32888/32578/4 · Falta una fuente comprobada para el permiso 14505.
- `data/movements/scripts/trainingmonk.lua` · Sin activar · StepIn UID 16000 · Faltan las 123 plazas de entrenamiento con UID 17000–17122.

## Parcial (1)

- `data/talkactions/scripts/gamemaster.lua` · /cliport ya es nativo. /squelch requiere un filtro anterior al envío de mensajes privados en C++.

## Por posición (1)

- `data/actions/scripts/other/rats.lua` · Palancas sin AID en 32098/32204/8 y 32104/32204/8. Se comprueban los tres tramos.

## Programación del motor (1)

- `data/globalevents/scripts/start.lua` · startup.lua limpia jugadores y guerras pendientes al iniciar, sin esperar 48 h. guild_war_expire.lua cierra las vencidas.

## Registrado por ítem (1)

- `data/actions/scripts/machine.lua` · Ocho piezas de 91 máquinas. Solo la de 33268–33269/31830/10 permite el viaje.

## Selectores válidos (3)

- `data/actions/scripts/foods/food.lua` · Usos compatibles. Excluidos 8040 (velvet mantle).
- `data/actions/scripts/other/doors.lua` · Usos compatibles. Excluidos 5747 (earth pile), 8267 (stone wall), 8268 (stone wall), 9569 (limestone window).
- `data/actions/scripts/other/windows.lua` · Usos compatibles. Excluidos 5304 (white stone railing).

## Sin XML activo (4)

- `data/npc/scripts/Sell/food.lua` · Tienda sin NPC asignado.
- `data/npc/scripts/Sell/tools.lua` · Tienda sin NPC asignado.
- `data/npc/scripts/The Bone Master.lua` · Variante sin activar. Los XML usan otra progresión.
- `data/npc/scripts/The Dream Master.lua` · Variante sin activar. Los XML usan otra progresión.

## Variante cubierta (22)

- `data/actions/scripts/dcq/tp.lua` · DCQ usa el portal del mapa. Se descarta el transformador sin destino · AID 33227 · data/movements/scripts/dcq/go.lua
- `data/actions/scripts/foods/Copy of veggie_casserole.lua` · Copia idéntica de la receta registrada · ID 9997 · data/actions/scripts/foods/veggie_casserole.lua
- `data/actions/scripts/other/grave.lua` · Espejo de Bazir · AID 39512 · data/actions/scripts/other/BazirMirror1.lua
- `data/actions/scripts/quests/edron.lua` · Fanfare, script idéntico con storage 30584 · UID 8441 · data/actions/scripts/quests/fanfare.lua
- `data/actions/scripts/quests/honeyFlowerRook.lua` · Honeyflower del PR #10 · AID 1800 · data/actions/scripts/quests/HoneyFlower.lua
- `data/actions/scripts/quests/verse.lua` · El piano enseña los cuatro versos y conserva 6087–6090 · AID 33216 · data/actions/scripts/piano.lua
- `data/actions/scripts/tools/sickle.lua` · La hoz solo corta caña madura y crea el producto 5466 · ID 2405 · data/actions/scripts/rozjebka.lua
- `data/movements/scripts/1.lua` · Carlin · AID 30025 · data/movements/scripts/Hometown/Carlin_Citizen.lua
- `data/movements/scripts/2.lua` · Darashia · AID 30029 · data/movements/scripts/Hometown/Darashia_Citizen.lua
- `data/movements/scripts/3.lua` · Ab’Dendriel · AID 30024 · data/movements/scripts/Hometown/Ab Dendriel_Citizen.lua
- `data/movements/scripts/4.lua` · Ankrahmun · AID 30027 · data/movements/scripts/Hometown/Ankrahmun_Citizen.lua
- `data/movements/scripts/alterstp.lua` · Los altares 7801–7805 ya tienen destinos locales en Thais y Venore · AID 7801 · data/movements/scripts/alters/alterstpthais.lua
- `data/movements/scripts/banuta.lua` · Banuta · el AID anterior 32772 comparte destino con 62375 en 32890/32632/11. Se exige el permiso 62378.
- `data/movements/scripts/paradox_movements/paradox_box.lua` · Paradox, caja y escalera al colocar y retirar · AID 11004 · data/movements/scripts/paradox_movements/paradox_lvl3.lua
- `data/movements/scripts/task/fox.lua` · The Horned Fox · AID anterior 16337 · UID 14004 en 32450/31988/9 · salida 32457/31992/9 · tarea 27 · permiso 14104. Se conserva la selección de jefe de tasks.lua.
- `data/movements/scripts/task/necropharus.lua` · Necropharus · AID anterior 16340 · UID 14003 en 33046/32439/11 · salida 33028/32429/12 · tarea 28 · permiso 14103. Se conserva la selección de jefe de tasks.lua.
- `data/movements/scripts/task/nexious.lua` · The Noxious Spawn · AID anterior 16350 · UID 14002 en 32842/32660/11 · salida 32842/32666/11 · tarea 22 · permiso 14102. Se conserva la selección de jefe de tasks.lua.
- `data/movements/scripts/task/pirate.lua` · Lethal Lissy · AID anterior 16339 · UID 14005 en 31977/32853/1 · salida 31974/32896/0 · tarea 25 · permiso 14105. Se conserva la selección de jefe de tasks.lua.
- `data/npc/scripts/bootmaker.lua` · Misma reparación de Soft Boots, mismo callback. · data/npc/scripts/Aldo.lua
- `data/npc/scripts/oracle.lua` · Se conserva el oráculo de Isla del Destino. Varak, Rhyves y Jorvik no son ciudades de Angelion. · data/npc/scripts/The Oracle.lua
- `data/talkactions/scripts/spell.lua` · El comando !spell ya lista los hechizos del jugador.
- `data/talkactions/scripts/spellsinfo.lua` · El comando !spell ya lista los hechizos del jugador.

## Variante nativa (11)

- `data/actions/scripts/default.lua` · Destrucción por arma según el catálogo nativo · data/scripts/actions/others/destroy.lua
- `data/actions/scripts/other/partytrumpet.lua` · Trompeta 6572 a 6573 con retorno por decay · data/scripts/actions/others/music.lua
- `data/actions/scripts/other/spellwand.lua` · Varita 651. Se conservan la protección y probabilidades de TFS · data/scripts/actions/others/spellwand.lua
- `data/actions/scripts/other/spideregg.lua` · Huevo 233. El motor omite la invocación de Giant Spider al sacar 100 · data/scripts/actions/others/spider_egg.lua
- `data/actions/scripts/other/stuffeddragon.lua` · Dragón 6566 con las frases y efectos de TFS · data/scripts/actions/others/dolls.lua
- `data/actions/scripts/tools/skinning.lua` · Cuchillo y estaca con las tablas de TFS · data/scripts/actions/tools/skinning.lua
- `data/creaturescripts/scripts/firstitems.lua` · FirstItems usa el equipo de TFS por vocación en el primer acceso. Se evita una segunda entrega.
- `data/globalevents/scripts/record.lua` · PlayerRecord anuncia el récord. No instala un segundo contador.
- `data/movements/scripts/yellowpillow.lua` · Almohada 2397, con exclusión de jugadores invisibles · data/scripts/movements/others/yellow_pillow.lua
- `data/talkactions/scripts/highscores.lua` · Clasificación disponible por !rank con filtros de TFS · data/scripts/talkactions/player/misc/rank.lua
- `data/talkactions/scripts/ranks.lua` · Clasificación disponible por !rank con filtros de TFS · data/scripts/talkactions/player/misc/rank.lua

## Máquinas del mapa

Las coordenadas indican la primera pieza de cada pareja. La segunda está al este o al sur según la orientación.

| x/y/z | Orientación | ClientID iniciales | Viaje |
|---|---|---|---|
| 32536/31887/13 | Este | 842 y 843 | Sin viaje |
| 32542/31859/14 | Este | 842 y 843 | Sin viaje |
| 32546/31858/14 | Este | 842 y 843 | Sin viaje |
| 32548/31858/14 | Este | 842 y 843 | Sin viaje |
| 32550/31858/14 | Este | 842 y 843 | Sin viaje |
| 32552/31858/14 | Este | 842 y 843 | Sin viaje |
| 32553/31902/12 | Este | 846 y 847 | Sin viaje |
| 32554/31858/14 | Este | 846 y 847 | Sin viaje |
| 32555/31902/12 | Este | 846 y 847 | Sin viaje |
| 32557/31902/12 | Este | 846 y 847 | Sin viaje |
| 32559/31857/14 | Sur | 844 y 845 | Sin viaje |
| 32559/31863/14 | Sur | 844 y 845 | Sin viaje |
| 32559/31902/12 | Este | 846 y 847 | Sin viaje |
| 32567/31902/12 | Este | 846 y 847 | Sin viaje |
| 32568/31848/14 | Este | 846 y 847 | Sin viaje |
| 32568/31872/14 | Este | 846 y 847 | Sin viaje |
| 32569/31902/12 | Este | 846 y 847 | Sin viaje |
| 32571/31902/12 | Este | 846 y 847 | Sin viaje |
| 32572/31910/12 | Este | 846 y 847 | Sin viaje |
| 32573/31902/12 | Este | 846 y 847 | Sin viaje |
| 32575/31910/12 | Este | 846 y 847 | Sin viaje |
| 32578/31910/12 | Este | 842 y 843 | Sin viaje |
| 32580/31848/14 | Este | 846 y 847 | Sin viaje |
| 32580/31872/14 | Este | 842 y 843 | Sin viaje |
| 32581/31857/14 | Este | 846 y 847 | Sin viaje |
| 32628/31149/8 | Sur | 844 y 845 | Sin viaje |
| 32628/31154/8 | Sur | 844 y 845 | Sin viaje |
| 32636/31146/8 | Este | 846 y 847 | Sin viaje |
| 32654/31124/9 | Sur | 848 y 849 | Sin viaje |
| 32657/31178/9 | Sur | 844 y 845 | Sin viaje |
| 32657/31183/9 | Sur | 844 y 845 | Sin viaje |
| 32657/31188/9 | Sur | 844 y 845 | Sin viaje |
| 32660/31173/9 | Este | 842 y 843 | Sin viaje |
| 32663/31957/15 | Sur | 848 y 849 | Sin viaje |
| 32664/31173/9 | Este | 842 y 843 | Sin viaje |
| 32668/31173/9 | Este | 842 y 843 | Sin viaje |
| 32671/31130/9 | Sur | 844 y 845 | Sin viaje |
| 32673/31125/9 | Sur | 848 y 849 | Sin viaje |
| 32678/31160/6 | Este | 846 y 847 | Sin viaje |
| 32680/31128/8 | Sur | 848 y 849 | Sin viaje |
| 32685/31126/8 | Sur | 844 y 845 | Sin viaje |
| 32685/31133/9 | Sur | 844 y 845 | Sin viaje |
| 32691/31123/9 | Este | 842 y 843 | Sin viaje |
| 32691/31180/9 | Este | 842 y 843 | Sin viaje |
| 32696/31306/8 | Este | 842 y 843 | Sin viaje |
| 32707/31129/8 | Este | 842 y 843 | Sin viaje |
| 32744/31306/8 | Este | 842 y 843 | Sin viaje |
| 32817/31078/7 | Sur | 848 y 849 | Sin viaje |
| 32817/31090/7 | Sur | 848 y 849 | Sin viaje |
| 32818/31077/7 | Este | 846 y 847 | Sin viaje |
| 32845/31129/6 | Este | 842 y 843 | Sin viaje |
| 32850/31130/6 | Sur | 844 y 845 | Sin viaje |
| 32858/31264/10 | Sur | 844 y 845 | Sin viaje |
| 32872/31292/8 | Sur | 848 y 849 | Sin viaje |
| 32872/31292/9 | Sur | 848 y 849 | Sin viaje |
| 32875/31289/9 | Este | 846 y 847 | Sin viaje |
| 32876/31289/8 | Este | 846 y 847 | Sin viaje |
| 32876/31294/7 | Este | 842 y 843 | Sin viaje |
| 32877/31266/5 | Este | 842 y 843 | Sin viaje |
| 32884/31248/8 | Este | 846 y 847 | Sin viaje |
| 32888/31319/7 | Este | 846 y 847 | Sin viaje |
| 32900/31258/7 | Sur | 844 y 845 | Sin viaje |
| 32900/31260/7 | Sur | 848 y 849 | Sin viaje |
| 32900/31262/7 | Sur | 844 y 845 | Sin viaje |
| 32900/31264/7 | Sur | 844 y 845 | Sin viaje |
| 32900/31266/7 | Sur | 844 y 845 | Sin viaje |
| 32902/31257/10 | Este | 846 y 847 | Sin viaje |
| 32925/31246/10 | Sur | 848 y 849 | Sin viaje |
| 32925/31250/10 | Sur | 848 y 849 | Sin viaje |
| 32925/31257/10 | Sur | 848 y 849 | Sin viaje |
| 32925/31261/10 | Sur | 848 y 849 | Sin viaje |
| 32926/31246/7 | Este | 842 y 843 | Sin viaje |
| 32933/31246/7 | Este | 846 y 847 | Sin viaje |
| 32969/31481/3 | Sur | 848 y 849 | Sin viaje |
| 32991/31538/1 | Este | 842 y 843 | Sin viaje |
| 32991/31538/4 | Este | 842 y 843 | Sin viaje |
| 32993/31546/4 | Este | 842 y 843 | Sin viaje |
| 33029/31552/10 | Sur | 848 y 849 | Sin viaje |
| 33055/31526/10 | Este | 846 y 847 | Sin viaje |
| 33061/31526/10 | Este | 846 y 847 | Sin viaje |
| 33148/31759/15 | Sur | 844 y 845 | Sin viaje |
| 33153/31751/15 | Este | 842 y 843 | Sin viaje |
| 33158/31751/15 | Este | 846 y 847 | Sin viaje |
| 33242/31831/12 | Este | 842 y 843 | Sin viaje |
| 33256/31824/8 | Sur | 848 y 849 | Sin viaje |
| 33259/31821/8 | Este | 846 y 847 | Sin viaje |
| 33263/31810/12 | Sur | 844 y 845 | Sin viaje |
| 33263/31860/12 | Sur | 844 y 845 | Sin viaje |
| 33268/31830/10 | Este | 846 y 847 | Por vocación |
| 33291/31831/12 | Este | 842 y 843 | Sin viaje |
| 33314/31988/15 | Sur | 848 y 849 | Sin viaje |

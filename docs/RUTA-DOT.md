# Angelion R2 · recorrido de verificación en el juego

71 palancas y 104 casos adicionales. Un caso por activador físico o interacción dinámica. Ninguno está aprobado en el cliente.

Las coordenadas siguen el orden x,y,z. Son posiciones de objetos o placas. Para usar una palanca llega a una casilla adyacente transitable. No te teletransportes sobre una pared, placa ni portal. Los números de objeto son ClientID de este motor salvo donde se indica SID.

Los objetivos pueden incluir requisitos, destinos y reinicios. El orden de los puntos sigue el script cuando importa. Los casos de larga duración pueden solaparse con otras zonas si se conserva el estado de cada prueba.

[Hoja de resultados](RUTA-DOT.csv) · [Revisión de código con Dot](PROMPT-DOT.md) · [Todos los registros](CHECK-UID-AID.md)

## 0 · Discrepancia del mapa

| Caso | Activación | Objetivos o referencias | Qué comprobar |
|---|---|---|---|
| D001 | **AID 6462** · AddItem · `32857,32225,11` · CID 563 | 32857,32231,11 · 32857,32232,11 · 32857,32233,11 | BLOQUEADO en mapa base. Faltan tres árboles 3636. Soltar 6299 o 6300 y comprobar que se conserva. Con árboles presentes el plazo es de 15 s. |

## 1 · Paredes, puentes y cierres

| Caso | Activación | Objetivos o referencias | Qué comprobar |
|---|---|---|---|
| D002 | **UID 3333** · Use · `32914,32078,5` · CID 2772 | 32915,32076,6 · 32915,32080,6 | Usar. Retirar 2 piezas de tipo 388. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D003 | **UID 3991** · Use · `32778,32232,8` · CID 2772 | 32780,32231,8 | Usar. Retirar 1 pieza de tipo 389. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D004 | **UID 4444** · Use · `32227,32278,8` · CID 2772 | 32225,32276,8 | Suelo 351 a 411. Usar de nuevo para recuperar suelo y adornos. Probar con el paso libre. |
| D005 | **UID 4501** · Use · `32088,32148,9` · CID 2772 | 32088,32149,10 | Usar. Retirar 1 pieza de tipo 1282. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D006 | **UID 4502** · Use · `32090,32148,9` · CID 2772 | 32090,32149,10 | Usar. Retirar 1 pieza de tipo 1282. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D007 | **UID 4503** · Use · `32092,32148,9` · CID 2772 | 32092,32149,10 | Usar. Retirar 1 pieza de tipo 1282. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D008 | **UID 4504** · Use · `32094,32148,9` · CID 2772 | 32094,32149,10 | Usar. Retirar 1 pieza de tipo 1282. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D009 | **UID 4505** · Use · `32093,32174,8` · CID 2772 | 32095,32173,8 | Usar. Retirar 1 pieza de tipo 1271. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D010 | **UID 4507** · Use · `32148,32105,11` · CID 2772 | 32145,32101,11 | Usar. Retirar 1 pieza de tipo 1791. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D011 | **UID 5511** · Use · `33172,31896,8` · CID 2772 | 33171,31897,8 | Usar. Retirar 1 pieza de tipo 1772. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D012 | **AID 6413** · AddItem · `32614,32209,10` · CID 351 | 32614,32206,10 | Soltar 2523 en el activador. Antes probar un objeto incorrecto. Retirar 1 pieza durante 600 s. Cerrar una sola vez cuando esté libre. |
| D013 | **UID 6778** · Use · `32573,32121,7` · CID 2772 | 32566,32119,7 | Usar. Retirar 1 pieza de tipo 1270. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D014 | **UID 8889** · Use · `32594,32212,9` · CID 2772 | 32604,32216,9 | Sin 3050 no abre. Poner uno en 32594,32214,9 y usar. Probar también cierre manual. Retirar 1 pieza durante 120 s. Cerrar una sola vez cuando esté libre. |
| D015 | **UID 8933** · Use · `32800,32339,11` · CID 2772 | 32801,32336,11 | Suelo 622 a 5770. Probar en seco, después con charco 2886 en la casilla de la palanca. Cambio de un solo sentido. |
| D016 | **AID 10286** · Use · `32915,32215,15` · CID 2772 | 32912,32209,15 · 32912,32210,15 · 32913,32209,15 · 32913,32210,15 | Suelo 727 a 410. Usar de nuevo para recuperar suelo y adornos. Probar con el paso libre. |
| D017 | **UID 12941** · Use · `32836,32278,14` · CID 2772 | 32835,32285,14 · 32836,32285,14 · 32837,32285,14 · 32838,32285,14 | Usar. Retirar 4 piezas de tipo 2153. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D018 | **AID 12965** · Use · `33240,31722,11` · CID 2772 | 33226,31721,11 · 33227,31721,11 · 33228,31721,11 · 33229,31721,11 · 33230,31721,11 · 33231,31721,11 · 33232,31721,11 · 33233,31721,11 · 33234,31721,11 · 33235,31721,11 · 33236,31721,11 · 33237,31721,11 · 33238,31721,11 | Usar. Retirar 13 piezas de tipo 2162. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D019 | **AID 12966** · Use · `33224,31722,11` · CID 2772 | 33223,31724,11 · 33223,31725,11 · 33223,31726,11 · 33223,31727,11 · 33223,31728,11 · 33223,31729,11 · 33223,31730,11 · 33223,31731,11 · 33223,31732,11 | Usar. Retirar 9 piezas de tipo 2164. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D020 | **AID 12967** · Use · `33224,31734,11` · CID 2772 | 33226,31735,11 · 33227,31735,11 · 33228,31735,11 · 33229,31735,11 · 33230,31735,11 · 33231,31735,11 · 33232,31735,11 · 33233,31735,11 · 33234,31735,11 · 33235,31735,11 · 33236,31735,11 · 33237,31735,11 · 33238,31735,11 | Usar. Retirar 13 piezas de tipo 2162. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D021 | **AID 12968** · Use · `33240,31734,11` · CID 2772 | 33241,31724,11 · 33241,31725,11 · 33241,31726,11 · 33241,31727,11 · 33241,31728,11 · 33241,31729,11 · 33241,31730,11 · 33241,31731,11 · 33241,31732,11 | Usar. Retirar 9 piezas de tipo 2164. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D022 | **UID 13228** · Use · `32862,32312,11` · CID 2772 | 32861,32305,11 | Suelo 727 a 1771. Usar de nuevo para recuperar suelo y adornos. Probar con el paso libre. |
| D023 | **UID 13229** · Use · `32851,32308,11` · CID 2772 | 32860,32313,11 | Usar. Retirar 1 pieza de tipo 388. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D024 | **UID 13309** · Use · `32315,31910,12` · CID 2772 | 32259,31890,10 · 32259,31891,10 | Usar una vez y volver a intentar durante el plazo. Retirar 2 piezas durante 1800 s. Cerrar una sola vez cuando esté libre. |
| D025 | **UID 13310** · Use · `32266,31861,11` · CID 2772 | 32266,31860,11 | Usar. Retirar 1 pieza de tipo 2129. Apertura de un solo sentido. Restaurar la instantánea al terminar. |
| D026 | **UID 13444** · Use · `32625,31698,11` · CID 2772 | 32627,31699,10 · 32628,31699,10 · 32629,31699,10 | Suelo 622 a 5770. Usar de nuevo para recuperar suelo y adornos. Probar con el paso libre. |
| D027 | **UID 30001** · Use · `32820,32321,10` · CID 2772 | 32831,32333,11 | Usar. Retirar 1 pieza de tipo 6288. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D028 | **UID 30002** · Use · `32847,32327,10` · CID 2772 | 32833,32333,11 | Usar. Retirar 1 pieza de tipo 6288. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D029 | **UID 30003** · Use · `32847,32339,10` · CID 2772 | 32835,32333,11 | Usar. Retirar 1 pieza de tipo 6288. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D030 | **UID 30004** · Use · `32820,32345,10` · CID 2772 | 32837,32333,11 | Usar. Retirar 1 pieza de tipo 6288. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D031 | **UID 33210** · Use · `32862,32557,11` · CID 2772 | 32864,32556,11 · 32865,32556,11 | Usar. Retirar 2 piezas de tipo 1563, 1564. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D032 | **UID 41191** · Use · `32761,32289,14` · CID 2772 | 32761,32288,14 · 32762,32288,14 · 32763,32288,14 · 32764,32288,14 | Usar una vez y volver a intentar durante el plazo. Retirar 4 piezas durante 5 s. Cerrar una sola vez cuando esté libre. |
| D033 | **UID 41192** · Use · `32761,32291,14` · CID 2772 | 32760,32289,14 · 32760,32290,14 · 32760,32291,14 · 32760,32292,14 · 32760,32288,14 | Usar una vez y volver a intentar durante el plazo. Retirar 5 piezas durante 5 s. Cerrar una sola vez cuando esté libre. |
| D034 | **UID 41193** · Use · `32763,32291,14` · CID 2772 | 32761,32292,14 · 32762,32292,14 · 32763,32292,14 · 32764,32292,14 | Usar una vez y volver a intentar durante el plazo. Retirar 4 piezas durante 5 s. Cerrar una sola vez cuando esté libre. |
| D035 | **UID 41194** · Use · `32763,32289,14` · CID 2772 | 32764,32289,14 · 32764,32290,14 · 32764,32291,14 | Usar una vez y volver a intentar durante el plazo. Retirar 3 piezas durante 5 s. Cerrar una sola vez cuando esté libre. |
| D036 | **UID 42881** · Use · `32853,32318,9` · CID 2772 | 32852,32319,9 | Usar. Retirar 1 pieza de tipo 1791. Segundo uso repone el mismo conjunto una vez y respeta ocupación. |
| D037 | **AID 56222** · Use · `32180,31633,8` · CID 2772 | 32186,31626,8 · 32187,31626,8 · 32188,31626,8 · 32189,31626,8 | Usar. La palanca desaparece y al cierre vuelve con fuego. Retirar 4 piezas durante 600 s. Cerrar una sola vez cuando esté libre. |
| D038 | **AID 56267** · Use · `33290,31715,12` · CID 2772 | 33295,31677,15 · 33296,31677,15 · 33297,31677,15 · 33298,31677,15 · 33299,31677,15 | Usar. Retirar 5 piezas de tipo 1791. Apertura de un solo sentido. Restaurar la instantánea al terminar. |

## 2 · Mecanismos y acertijos

| Caso | Activación | Objetivos o referencias | Qué comprobar |
|---|---|---|---|
| D039 | **AID 189** · StepIn · `33231,31760,2` · CID 470 | 33231,31759,2 · 33231,31763,2 | Cruzar hacia 33231,31763,2 con velocidad suficiente. Si falla, regresar al origen. |
| D040 | **AID 190** · StepIn · `33231,31762,2` · CID 470 | 33231,31759,2 · 33231,31763,2 | Cruzar hacia 33231,31759,2 con velocidad suficiente. Si falla, regresar al origen. |
| D041 | **AID 2222** · StepIn · `32836,32288,14` · CID 1949 | 32875,32274,14 | Cruzar una vez tras resolver el acertijo. Desaparece el portal. |
| D042 | **AID 2223** · StepIn · `32881,32270,14` · CID 1949 | 32920,32296,13 | Cruzar una vez tras resolver el acertijo. Desaparece el portal. Vuelven la piedra y el mosaico en 32874–32875,32263–32264,14. |
| D043 | **AID 4830** · Use · `32992,31539,1` · CID 2772 | 32991,31539,1 → 32991,31539,4 | Situar un ayudante en el origen indicado. Accionar y verificar que se mueve solo ese personaje. |
| D044 | **AID 4831** · Use · `32992,31539,4` · CID 2773 | 32991,31539,4 → 32991,31539,1 | Situar un ayudante en el origen indicado. Accionar y verificar que se mueve solo ese personaje. |
| D045 | **AID 4832** · Use · `32994,31547,4` · CID 2773 | 32993,31547,4 → 33061,31527,10 | Situar un ayudante en el origen indicado. Accionar y verificar que se mueve solo ese personaje. |
| D046 | **AID 4833** · Use · `33062,31527,10` · CID 2773 | 33061,31527,10 → 32993,31547,4 | Situar un ayudante en el origen indicado. Accionar y verificar que se mueve solo ese personaje. |
| D047 | **AID 5400** · StepIn · `32816,32334,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir. |
| D048 | **AID 5400** · StepIn · `32816,32335,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir. |
| D049 | **AID 5400** · StepIn · `32816,32336,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir. |
| D050 | **AID 5400** · StepIn · `32816,32337,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir. |
| D051 | **AID 5400** · StepIn · `32816,32338,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir. |
| D052 | **AID 5400** · StepIn · `32816,32339,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar fila del tablero 6×6 desde 32818,32334,9. La placa se restablece al salir. |
| D053 | **AID 5401** · StepIn · `32818,32332,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo. |
| D054 | **AID 5401** · StepIn · `32819,32332,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo. |
| D055 | **AID 5401** · StepIn · `32820,32332,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo. |
| D056 | **AID 5401** · StepIn · `32821,32332,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo. |
| D057 | **AID 5401** · StepIn · `32822,32332,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo. |
| D058 | **AID 5401** · StepIn · `32823,32332,9` · CID 431 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Rotar columna. Completar cuadrantes 3×3 con SID 1686 y 1688 arriba, 1687 y 1689 abajo. |
| D059 | **AID 5408** · StepOut · `32826,32347,9` · CID 1949 | 32826,32347,9 · 32764,32273,14 · 32818,32334,9 | Portal del tablero resuelto. Cruce a 32764,32273,14 y reinicio. |
| D060 | **UID 6076** · Use · `33104,31724,11` · CID 2772 | En el activador | Comprobar acceso a recompensas. Storage 6079 pasa a 1 una vez. |
| D061 | **UID 6551** · Use · `33055,32487,13` · CID 2772 | 32614,32482,9 → 32614,32483,9 | Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s. |
| D062 | **UID 6552** · Use · `33036,32507,13` · CID 2772 | 32614,32482,9 → 32614,32483,9 | Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s. |
| D063 | **UID 6553** · Use · `33077,32507,13` · CID 2772 | 32614,32482,9 → 32614,32483,9 | Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s. |
| D064 | **UID 6554** · Use · `33089,32514,13` · CID 2772 | 32614,32482,9 → 32614,32483,9 | Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s. |
| D065 | **UID 6555** · Use · `33104,32514,13` · CID 2772 | 32614,32482,9 → 32614,32483,9 | Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s. |
| D066 | **UID 6556** · Use · `33130,32489,13` · CID 2772 | 32614,32482,9 → 32614,32483,9 | Activar las seis UID 6551–6556. Desactivar una como control. Solo con las seis aparece el portal durante 600 s. |
| D067 | **UID 6665** · Use · `32225,32285,10` · CID 2772 | 32233,32276,9 · 32225,32275,10 | Abrir y cerrar portal desde 32233,32276,9 a 32225,32275,10. |
| D068 | **AID 8113** · StepIn · `32369,32241,7` · CID 410 | 32369,32241,7 · 32376,32200,7 · 32343,32229,7 · 32346,32224,7 · 32362,32198,7 · 32342,32282,7 · 32283,32265,7 · 32431,32225,7 · 32368,32178,7 | Primera entrada coloca marcas de Thais. No duplicar en la segunda. |
| D069 | **AID 10284** · Use · `32848,32335,12` · CID 2772 | 32874,32334,12 · 32891,32328,14 · 32843,32352,14 · 32889,32349,15 · 32887,32330,12 · 32846,32318,12 · 32887,32355,13 · 32853,32359,14 · 32843,32359,12 · 32847,32332,13 · 32886,32337,13 · 32874,32365,13 · 32850,32366,13 · 32859,32364,13 · 32874,32354,14 · 32851,32333,12 · 32852,32333,12 | Activar las primeras 15 palancas. Con 14 no abre. La principal retira las dos piedras finales. Volver a usar para cerrar. |
| D070 | **AID 11002** · Use · `32479,31905,6` · CID 2772 | 32476,31900,6 · 32477,31900,6 · 32478,31900,6 · 32479,31900,6 · 32480,31900,6 · 32481,31900,6 · 32476,31904,6 | De oeste a este en y=31900, dejar las seis palancas en 2773, 2773, 2772, 2772, 2773, 2772. Aparece escalera en la última coordenada. |
| D071 | **AID 11003** · Use · `32481,31904,5` · CID 2772 | 32479,31900,5 | Sin storage 10008, obtener caja 2471 una vez. Llevarla a la placa 11004 del mismo piso. |
| D072 | **AID 11004** · AddItem · `32476,31900,5` · CID 431 | 32478,31904,5 | Colocar y retirar la caja 2471 en la placa. Debe aparecer y desaparecer una sola escalera. |
| D073 | **AID 11004** · Use · `32479,31905,4` · CID 2772 | 32476,31900,4 · 32477,31900,4 · 32478,31900,4 · 32479,31900,4 · 32480,31900,4 · 32481,31900,4 · 32478,31904,4 | En y=31900, de oeste a este, colocar 3593, 3587, 3590, 3585, 3592 y 3589. Aparece escalera en 32478,31904,4. |
| D074 | **AID 11005** · Use · `32478,31904,3` · CID 2772 | 32478,31903,3 · 32479,31903,3 · 32479,31904,3 | Colocar 3537 y 3543 en 32478,31903,3 y 32479,31903,3. Escalera durante 45 s en 32479,31904,3. |
| D075 | **UID 12568** · Use · `32199,32362,7` · CID 2772 | En el activador | Usar en ambos estados y verificar destino y efecto. |
| D076 | **UID 12940** · Use · `32838,32263,14` · CID 2772 | 32838,32264,14 | Generar las dos fichas 6556 y 6557. Usar para preparar 12942. |
| D077 | **AID 12942** · Use · `32834,32285,14` · CID 2772 | 32836,32288,14 | Probar primero sin la última pieza. Completar y usar. Aparece AID 2222. 6556 en 32840,32268,14 · 6557 en 32840,32269,14 · 6556 en 32841,32269,14 · 6556 en 32842,32267,14 · 6557 en 32843,32268,14 · 6557 en 32843,32266,14 · 6557 en 32844,32267,14 · 6557 en 32845,32264,14 · 6557 en 32845,32268,14 |
| D078 | **AID 13003** · StepIn · `32481,31905,7` · CID 431 | 32478,31902,7 · 32478,31906,7 | Con 3696 en 32478,31906,7 se transforma la piedra en 32478,31902,7 durante 45 s. |
| D079 | **UID 14550** · StepIn · `32826,32273,11` · CID 431 | 32826,32274,11 · 32826,32273,12 | Bajar a 32826,32273,12. Piedra en 32826,32274,11 durante 5 s. |
| D080 | **AID 15051** · Use · `32784,32230,14` · CID 2772 | 32784,32229,14 | Poner diamante 3028 en destino. Usar. Entrega documento 768. Sin diamante no hay entrega. |
| D081 | **AID 15052** · Use · `32781,32225,14` · CID 2772 | 32782,32225,14 | Poner diamante 3028 en destino. Usar. Entrega documento 769. Sin diamante no hay entrega. |
| D082 | **AID 15053** · Use · `32785,32222,14` · CID 2772 | 32785,32223,14 | Poner diamante 3028 en destino. Usar. Entrega documento 770. Sin diamante no hay entrega. |
| D083 | **AID 15061** · Use · `32836,32229,14` · CID 2772 | 32836,32228,14 | Poner diamante 3028 en destino. Usar. Entrega documento 768. Sin diamante no hay entrega. |
| D084 | **AID 15062** · Use · `32833,32224,14` · CID 2772 | 32834,32224,14 | Poner diamante 3028 en destino. Usar. Entrega documento 769. Sin diamante no hay entrega. |
| D085 | **AID 15063** · Use · `32837,32221,14` · CID 2772 | 32837,32222,14 | Poner diamante 3028 en destino. Usar. Entrega documento 770. Sin diamante no hay entrega. |
| D086 | **AID 24151** · Use · `Inventario` · CID 10159 | 33268,31835,1 · 32711,31669,1 · 32536,31773,1 · 33213,32454,1 · 33150,32843,2 · 32581,32742,4 · 32346,32809,2 · 32790,31238,3 · 32236,31095,2 · 32344,32264,0 · 32318,31753,0 | Usar cráneo 10159 con AID 24151 en inventario. Con 17935 = 5 visitar los once puntos a cinco casillas o menos hasta alcanzar 6. |
| D087 | **AID 24152** · StepIn · `32990,31496,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D088 | **AID 24152** · StepIn · `32990,31497,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D089 | **AID 24152** · StepIn · `32990,31498,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D090 | **AID 24152** · StepIn · `32991,31496,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D091 | **AID 24152** · StepIn · `32991,31497,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D092 | **AID 24152** · StepIn · `32991,31498,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D093 | **AID 24152** · StepIn · `32992,31496,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D094 | **AID 24152** · StepIn · `32992,31497,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D095 | **AID 24152** · StepIn · `32992,31498,1` · CID 10195 | 32991,31497,1 | Con 17935 = 9 seguir las luces desde el centro. Un error reinicia. Secuencia completa deja 17935 en 10. |
| D096 | **AID 39511** · Use · `32739,32392,14` · CID 6433 | 32739,32392,14 · 32739,32393,14 | Desplazar el tapiz al sur y descubrir espejo 2634. |
| D097 | **AID 39512** · Use · `32739,32392,14` · CID 2634 | 32739,32392,14 · 32739,32393,14 · 32712,32392,13 | Usar espejo descubierto. Llegar a 32712,32392,13 y recuperar el tapiz. |
| D098 | **AID 42880** · Use · `32850,32268,10` · CID 2772 | 32849,32282,10 | Retirar piedra 1791. Volver a usar o pisar AID 43119 para reponerla. |
| D099 | **AID 43119** · StepIn · `32848,32277,9` · CID 431 | 32849,32282,10 · 32850,32268,10 | Tras 42880, pisar. Restaurar piedra en 32849,32282,10 y palanca en 32850,32268,10. |
| D100 | **UID 45221** · Use · `33330,31591,15` · CID 2772 | 33314,31592,15 · 33316,31591,15 · 33328,31592,14 | Retirar roca en 33314,31592,15 y abrir portal desde 33316,31591,15 hasta 33328,31592,14. Segundo uso revierte. |
| D101 | **AID 51061** · Use · `32873,32263,14` · CID 2772 | 32881,32270,14 | Probar primero sin la última pieza. Completar y usar. Aparece AID 2223. 2886 en 32878,32270,14 · 6299/6300 en 32881,32273,14 · 2123 en 32884,32270,14 · 3052 en 32881,32267,14 |
| D102 | **UID 60048** · Use · `32182,32145,11` · CID 2773 | 32177,32148,11 | Alternar puerta 5107 y 5108 sin personas en el marco. |
| D103 | **AID 60626** · AddItem · `33198,32876,11` · CID 2344 | En el activador | Depositar 3222 a 3228. Con seis no combinar. Con siete aparece exactamente un 3229. |

## 3 · Grupos, combates y misiones

| Caso | Activación | Objetivos o referencias | Qué comprobar |
|---|---|---|---|
| D104 | **UID 1912** · Use · `32673,32086,8` · CID 2772 | 32673,32094,8 · 32673,32083,8 · 32667,32089,8 · 32679,32089,8 · 32673,32093,8 · 32673,32085,8 · 32669,32089,8 · 32677,32089,8 · 32671,32069,8 · 32672,32069,8 · 32671,32070,8 · 32672,32070,8 | Nivel 20+. Colocar 3264, 3349, 3585 y 648 en los cuatro altares. Knight, paladin, druid y sorcerer en los cuatro puestos siguientes. Verificar traslado de todo el grupo. |
| D105 | **UID 5000** · Use · `33226,31671,13` · CID 2772 | 33220,31657,13 · 33222,31657,13 · 33219,31661,13 · 33221,31661,13 · 33223,31659,13 · 33224,31659,13 · 33225,31671,13 · 33224,31671,13 · 33223,31671,13 · 33222,31671,13 · 33222,31659,13 · 33221,31659,13 · 33220,31659,13 · 33219,31659,13 · 33225,31659,13 | Annihilator. Cuatro personajes de nivel 100 o más. Probar primero con tres. Con cuatro trasladar al grupo y crear seis demonios. |
| D106 | **UID 6232** · Use · `33079,31014,2` · CID 2773 | 33080,31014,2 · 33081,31014,2 · 33059,31032,3 · 33057,31034,3 · 33064,31033,3 · 33065,31034,3 · 33064,31032,3 · 33063,31035,3 | Dos jugadores de nivel 80+, sin 4767 completado. Siete oleadas desde 0 hasta 225 s. No admitir otro grupo. |
| D107 | **UID 6708** · StepIn · `32130,31146,3` · CID 6584 | 32133,31147,2 · 32131,31148,2 | Verificar traslado a 32131,31148,2 solo con Man in the Cave cerca de 32133,31147,2. |
| D108 | **AID 18899** · Use · `32256,32790,7 (mapa), usar en inventario` · CID 1910 | 32256,32790,7 · 32257,32791,7 | Con 1889 = 26 usar vial 2874 con AID 18899 desde inventario. Aparece Pirate Ghost, roca durante 20 s y storage 27. Verificar origen del vial. |
| D109 | **UID 23071** · Use · `33269,31835,10` · CID 2772 | 33268,31830,11 · 33268,31838,11 · 33272,31834,11 · 33264,31834,11 · 33268,31829,11 · 33268,31839,11 · 33273,31834,11 · 33263,31834,11 · 33263,31831,12 · 33272,31831,12 · 33263,31840,12 · 33272,31840,12 · 33267,31835,12 · 33268,31835,10 | Reunir sorcerer, druid, paladin y knight respectivamente en los cuatro puestos. Ofrecer 946, 947, 942 y 948 en los cuatro altares. Entrada al piso 12 y Lord of the Elements. |
| D110 | **AID 25025** · StepIn · `33265,31115,7` · CID 10180 | 33272,31116,7 · 33349,31412,8 | Children of the Revolution. Cuatro oleadas cada 30 s. A los 120 s salen participantes a 33349,31412,8 y reciben 8823. |
| D111 | **AID 58261** · Use · `32783,31166,10` · CID 8852 | 32784,31177,9 · 32783,31175,10 | Azerus. Ocho oleadas de 0 a 210 s. Vuelven accesos 9105 y 9106 a los 300 s. Recarga a los 400 s. |
| D112 | **AID 60126** · AddItem · `32551,31376,15` · CID 1949 | 32560,31404,15 | Con el portal de Pythius abierto, depositar un objeto movible. Mover solo ese objeto a destino. |
| D113 | **AID 60126** · StepIn · `32551,31376,15` · CID 1949 | 32551,31379,15 · 32560,31404,15 · 32572,31405,15 · 32577,31402,15 | Pythius. Nivel 100 o más, sin 13101. Usar pico 3456 en 32551,31379,15. Se forma el portal. Con la sala libre, entrar y comprobar aparición del jefe y restauración del paso. |
| D114 | **AID 60994** · Use · `33063,31624,15` · CID 2474 | 33060,31623,15 · 33066,31623,15 · 33060,31627,15 · 33066,31627,15 | Sin 60999, obtener bolsa y cuatro demonios. Control de capacidad y espera global de 1800 s. |
| D115 | **UID 64446** · Use · `32779,31978,9` · CID 2772 | 32777,31982,9 · 32779,31977,9 · 32781,31982,9 · 32780,31980,9 | Storage 1889 = 22. Depositar un 3083 en cada altar. Con dos no consumir. Con tres aparece un solo The Count. |

## 4 · Entrenamiento

| Caso | Activación | Objetivos o referencias | Qué comprobar |
|---|---|---|---|
| D116 | **AID 9000** · StepIn · `32247,32211,10` · CID 410 | 32247,32210,10 · 32248,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D117 | **AID 9000** · StepIn · `32249,32209,8` · CID 410 | 32249,32208,8 · 32250,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D118 | **AID 9000** · StepIn · `32249,32210,11` · CID 410 | 32249,32209,11 · 32250,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D119 | **AID 9000** · StepIn · `32249,32211,9` · CID 410 | 32249,32210,9 · 32250,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D120 | **AID 9000** · StepIn · `32250,32211,10` · CID 410 | 32250,32210,10 · 32251,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D121 | **AID 9000** · StepIn · `32252,32210,11` · CID 410 | 32252,32209,11 · 32253,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D122 | **AID 9000** · StepIn · `32253,32211,10` · CID 410 | 32253,32210,10 · 32254,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D123 | **AID 9000** · StepIn · `32255,32209,8` · CID 410 | 32255,32208,8 · 32256,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D124 | **AID 9000** · StepIn · `32255,32210,11` · CID 410 | 32255,32209,11 · 32256,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D125 | **AID 9000** · StepIn · `32255,32211,9` · CID 410 | 32255,32210,9 · 32256,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D126 | **AID 9000** · StepIn · `32256,32211,10` · CID 410 | 32256,32210,10 · 32257,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D127 | **AID 9000** · StepIn · `32258,32210,11` · CID 410 | 32258,32209,11 · 32259,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D128 | **AID 9000** · StepIn · `32261,32209,8` · CID 410 | 32261,32208,8 · 32262,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D129 | **AID 9000** · StepIn · `32261,32210,11` · CID 410 | 32261,32209,11 · 32262,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D130 | **AID 9000** · StepIn · `32261,32211,9` · CID 410 | 32261,32210,9 · 32262,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D131 | **AID 9000** · StepIn · `32264,32210,11` · CID 410 | 32264,32209,11 · 32265,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D132 | **AID 9000** · StepIn · `32267,32210,11` · CID 410 | 32267,32209,11 · 32268,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D133 | **AID 9000** · StepIn · `32270,32210,11` · CID 410 | 32270,32209,11 · 32271,32209,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D134 | **AID 9000** · StepIn · `32275,32211,9` · CID 410 | 32275,32210,9 · 32276,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D135 | **AID 9001** · StepIn · `32250,32223,9` · CID 410 | 32249,32224,9 · 32250,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D136 | **AID 9001** · StepIn · `32256,32223,9` · CID 410 | 32255,32224,9 · 32256,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D137 | **AID 9001** · StepIn · `32262,32223,9` · CID 410 | 32261,32224,9 · 32262,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D138 | **AID 9001** · StepIn · `32268,32223,9` · CID 410 | 32267,32224,9 · 32268,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D139 | **AID 9001** · StepIn · `32274,32223,9` · CID 410 | 32273,32224,9 · 32274,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D140 | **AID 9002** · StepIn · `32247,32209,8` · CID 410 | 32246,32208,8 · 32247,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D141 | **AID 9002** · StepIn · `32247,32211,9` · CID 410 | 32246,32210,9 · 32247,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D142 | **AID 9002** · StepIn · `32253,32209,8` · CID 410 | 32252,32208,8 · 32253,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D143 | **AID 9002** · StepIn · `32253,32211,9` · CID 410 | 32252,32210,9 · 32253,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D144 | **AID 9002** · StepIn · `32259,32209,8` · CID 410 | 32258,32208,8 · 32259,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D145 | **AID 9002** · StepIn · `32259,32211,9` · CID 410 | 32258,32210,9 · 32259,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D146 | **AID 9002** · StepIn · `32264,32211,10` · CID 410 | 32263,32210,10 · 32264,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D147 | **AID 9002** · StepIn · `32265,32209,8` · CID 410 | 32264,32208,8 · 32265,32208,8 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D148 | **AID 9002** · StepIn · `32265,32211,9` · CID 410 | 32264,32210,9 · 32265,32210,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D149 | **AID 9002** · StepIn · `32267,32211,10` · CID 410 | 32266,32210,10 · 32267,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D150 | **AID 9002** · StepIn · `32270,32211,10` · CID 410 | 32269,32210,10 · 32270,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D151 | **AID 9002** · StepIn · `32273,32211,10` · CID 410 | 32272,32210,10 · 32273,32210,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D152 | **AID 9003** · StepIn · `32246,32223,9` · CID 410 | 32246,32224,9 · 32247,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D153 | **AID 9003** · StepIn · `32247,32220,10` · CID 410 | 32247,32221,10 · 32248,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D154 | **AID 9003** · StepIn · `32249,32225,11` · CID 410 | 32249,32226,11 · 32250,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D155 | **AID 9003** · StepIn · `32250,32220,10` · CID 410 | 32250,32221,10 · 32251,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D156 | **AID 9003** · StepIn · `32252,32223,9` · CID 410 | 32252,32224,9 · 32253,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D157 | **AID 9003** · StepIn · `32252,32225,11` · CID 410 | 32252,32226,11 · 32253,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D158 | **AID 9003** · StepIn · `32253,32220,10` · CID 410 | 32253,32221,10 · 32254,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D159 | **AID 9003** · StepIn · `32255,32225,11` · CID 410 | 32255,32226,11 · 32256,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D160 | **AID 9003** · StepIn · `32256,32220,10` · CID 410 | 32256,32221,10 · 32257,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D161 | **AID 9003** · StepIn · `32258,32223,9` · CID 410 | 32258,32224,9 · 32259,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D162 | **AID 9003** · StepIn · `32258,32225,11` · CID 410 | 32258,32226,11 · 32259,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D163 | **AID 9003** · StepIn · `32259,32220,10` · CID 410 | 32259,32221,10 · 32260,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D164 | **AID 9003** · StepIn · `32261,32225,11` · CID 410 | 32261,32226,11 · 32262,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D165 | **AID 9003** · StepIn · `32262,32220,10` · CID 410 | 32262,32221,10 · 32263,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D166 | **AID 9003** · StepIn · `32264,32223,9` · CID 410 | 32264,32224,9 · 32265,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D167 | **AID 9003** · StepIn · `32264,32225,11` · CID 410 | 32264,32226,11 · 32265,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D168 | **AID 9003** · StepIn · `32265,32220,10` · CID 410 | 32265,32221,10 · 32266,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D169 | **AID 9003** · StepIn · `32267,32225,11` · CID 410 | 32267,32226,11 · 32268,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D170 | **AID 9003** · StepIn · `32268,32220,10` · CID 410 | 32268,32221,10 · 32269,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D171 | **AID 9003** · StepIn · `32270,32223,9` · CID 410 | 32270,32224,9 · 32271,32224,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D172 | **AID 9003** · StepIn · `32270,32225,11` · CID 410 | 32270,32226,11 · 32271,32226,11 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D173 | **AID 9003** · StepIn · `32271,32220,10` · CID 410 | 32271,32221,10 · 32272,32221,10 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D174 | **AID 9004** · StepIn · `32283,32211,9` · CID 429 | 32284,32210,9 · 32284,32211,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |
| D175 | **AID 9004** · StepIn · `32283,32214,9` · CID 429 | 32284,32213,9 · 32284,32214,9 | Entrar y salir. Aparecen dos Alvo si hay espacio. Solo desaparecen los de esta sesión. |

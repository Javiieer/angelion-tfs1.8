# Angelion R4 para TFS 1.8

El lote parte de `71355b0` del PR #14, integrado en main mediante `3cce1e4`, y revisa los 83 Lua en reserva y los 25 clasificados como otros en R3. Solo cambia el perfil de QA que genera la migración. El mapa y la base de datos siguen intactos.

[Revisión de cada archivo y las 91 máquinas](REVISION-R4.md) · [Total por grupo](CHECKLIST-1.8.md) · [UID y AID](CHECK-UID-AID.md) · [Excepciones](EXCEPCIONES-R2.md)

## Resultado de los 108 archivos

| Resultado | Archivos | Alcance |
|---|---:|---|
| Adaptados en el perfil | 15 | Siete bibliotecas, cuatro comandos, la máquina, el puente de Rookgaard y dos cofres de Lighthouse. |
| Cubiertos por TFS | 17 | Cinco bibliotecas de NpcSystem, el arranque y once variantes nativas. |
| Cubiertos por otro script del perfil | 22 | Ciudadanías, misiones, herramientas, NPC, comandos, Banuta y cuatro salas de cacería con otro registro. |
| En reserva | 44 | 23 sin anclaje utilizable, 17 sin registro XML y cuatro variantes de NPC sin XML activo. |
| Parciales | 4 | Comida, puertas, ventanas y comandos de GM. |
| Sin código | 6 | Archivos vacíos o con comentarios. |

El total adaptado pasa de 917 a **932 de 1.219**. Los 39 cubiertos por otro registro se cuentan aparte. Su comportamiento puede diferir del original. Por ejemplo, FirstItems sigue entregando el equipo de TFS y la varita conserva las probabilidades de TFS. Los 44 archivos en reserva y los 44 selectores sin ubicación son dos recuentos distintos. Hay fuentes con varios selectores y otras sin ninguno.

## Siete fuentes revisadas con ubicaciones del OTBM

Las variantes de los AID antiguos siguen archivadas fuera de data. El perfil usa únicamente el registro actual de cada ubicación. La verificación lee el mapa empaquetado, compara los nodos de objeto y sus posiciones y simula las llamadas de Lua. La última columna queda pendiente en partida.

| Caso | Registro real y posición x/y/z | Comprobación manual |
|---|---|---|
| Lighthouse, AID anterior 12901 | AID 2000, UID 46574 en 32225/32265/10 | Martillo 3305. Con inventario lleno conservar UID y storage 5601. Reintentar y recoger una sola vez. |
| Lighthouse, AID anterior 12902 | AID 2000, UID 46575 en 32226/32265/10 | Escudo 3421. Con progreso previo en UID o storage 5600 el cofre debe estar vacío. |
| Banuta, AID anterior 32772 | AID 62375 en 32890/32632/11 | Sin permiso volver al origen. Con 62378 en 1 llegar a 32886/32632/11. |
| The Noxious Spawn, tarea 22 | UID 14002 en 32842/32660/11 | Permiso 14102. Salida en 32842/32666/11. |
| Piratas, tarea 25 | UID 14005 en 31977/32853/1 | Permiso 14105. Salida en 31974/32896/0. Lethal Lissy es una de las opciones aleatorias. |
| The Horned Fox, tarea 27 | UID 14004 en 32450/31988/9 | Permiso 14104. Salida en 32457/31992/9. |
| Necropharus, tarea 28 | UID 14003 en 33046/32439/11 | Permiso 14103. Salida en 33028/32429/12. |

- [ ] En Banuta, usar el objeto 9606 propio en una de las cuatro piezas del altar 62378, de 32887/32633/11 a 32888/32634/11. Un segundo intento debe conservar el objeto. Probar también 62376 en 32888/32632/11 hacia 32892/32632/11 y 62377 en 32858/32667/8 hacia 32858/32666/9.
- [ ] En las salas, comprobar rechazo sin permiso y con ocupante. Un fallo de entrada debe retirar al jefe y conservar el permiso. Una entrada correcta consume el permiso una vez. Los UID 14505 y 14506 ya tienen sala y salida, pero falta identificar quién concede acceso a Tiquandas Revenge y Demodras. Sus variantes antiguas siguen bloqueadas.
- [ ] En Paradox, comprobar las doce placas 11006–11009 en 32476–32481/31902–31903/1. Las marcas se guardan por jugador en KV bajo angelion-paradox. Se conservan intactos 1013 y 1014 de Demon Oak. Los cuatro cofres de 32477–32480/31900/1 están vacíos y carecen de UID. Los premios siguen bloqueados porque el XML indica 9901–9904, el Lua busca 5045–5048 y la lista de las placas propone otros objetos.

## Pruebas manuales pendientes

Las siguientes comprobaciones corresponden al perfil generado. Las posiciones usan x/y/z.

- [ ] **Rookgaard** en 32098/32204/8 y 32104/32204/8. Alternar las palancas de los extremos y comprobar la sincronización de los tres tramos desde 32099/32205/8 hasta 32101/32205/8. Con un jugador o un objeto en el puente debe rechazar el cambio sin moverlos. El mapa carece del AID 1133. El manejador de palancas usa ambas posiciones.
- [ ] **Máquina de viaje** en 33268/31830/10 y 33269/31830/10. Con 19 puntos en el storage 65102 debe conservar el saldo. Con 20 debe descontarlos solo tras un viaje correcto. Repetir con vocaciones básicas y promovidas.
- [ ] **Máquinas decorativas** en 32628/31149/8 y 32628/31150/8. Accionar las dos mitades en ambos sentidos, comprobar las imágenes y confirmar que no haya viaje ni descuento. La orientación se dedujo de las parejas presentes en el mapa.
- [ ] **Hoz** 3293 sobre caña madura 5463. Debe producir un manojo 5466 y dejar la planta 5462 en recuperación. Un segundo uso inmediato no debe producir otro manojo.
- [ ] **Comandos**. Comparar `!pvp` y `!pvp info`, verificar la tasa de aparición en `!serverinfo` y consultar el tiempo y jugadores con `!uptime`. Probar `/notations` con permisos de administración y con un usuario normal.

## Límites y decisiones

Las bibliotecas cubren las funciones usadas por el perfil. El entorno de Angelion contiene las áreas de combate y los identificadores originales. Las clases de diálogo y tienda siguen siendo las del motor.

`/notations` es de solo lectura y conserva los requisitos de cuenta y grupo de administración. Busca el personaje o la cuenta en el mundo actual. Lee hasta 20 entradas recientes en KV, bajo `angelion-notes`, mundo, cuenta e índice. El contador de cuenta es `latest`. Cada índice contiene `active` booleano, `comment`, `author`, `reason` y `added` en segundos Unix. El comando requiere notas ya cargadas. No importa datos ni crea tablas. En un solo mundo puede consultar la tabla antigua de anotaciones si existe y falta el contador KV.

El generador comprueba las seis exclusiones contra el código original, el catálogo y los registros de uso. Comida excluye 8040 (armadura), ventanas excluye 5304 (barandilla) y puertas excluye 5747, 8267, 8268 y 9569 (montículo, dos muros y ventana). Las transformaciones adicionales de puerta se limitan a 5745, 5746, 6800 y 6802. Queda otra pareja de IDs en conflicto por separado. `/cliport` usa el comando nativo. `/squelch` sigue pendiente porque el motor entrega los mensajes privados antes del callback de Lua.

El mecanismo alternativo de lava necesitaría dos palancas. La primera posición ya corresponde a Infernatil y falta la segunda. Los módulos de Koshei, lava, los dos maestros de addons, las tiendas alternativas y ocho hechizos permanecen fuera de `data`. Las variantes de los maestros usan storages diferentes a los de los NPC activos. No se añadieron palabras de hechizo, premios, ciudades ni puntos de aparición sin registro.

## Verificación offline

La base incluye la corrección de David Brassacres en main (1d94bac). El perfil deja intacto el NPC de Crystal. La regresión ejecuta su callback de Postman 3 con dos jugadores, confirmación cancelada, entrega sin factura, reintento y segundo uso.

El verificador coteja las piezas, el puente, los cofres, los portales y el altar con el OTBM empaquetado, compila los Lua y ejecuta pruebas con dobles. Simula casillas ocupadas, fallos y reversión, el cobro del viaje, datos de administración ficticios, confirmaciones por jugador, capacidad insuficiente, recompensas repetidas y temporizadores. Comprueba la carga de callbacks de reserva sin registrarlos. Estas pruebas no validan una partida.

Desde la raíz, con Lupa 2.9 y un directorio de salida nuevo, se puede repetir la comprobación.

```powershell
python migration/angelion.py --target data --output out/r4
python migration/check_angelion.py out/r4
python -m unittest discover -s migration -p 'test_*.py'
```

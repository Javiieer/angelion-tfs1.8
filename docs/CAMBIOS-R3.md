# Angelion R3 para TFS 1.8

Este lote parte de `7fbebd0` del PR #13. Solo modifica el generador del perfil de QA, sus pruebas y la documentación. No modifica el mapa, la base de datos ni el servidor activo.

De los 1.219 Lua originales, 917 están adaptados en el perfil, 155 se clasifican como nativos, 39 comparten una plantilla, 83 quedan en reserva y 25 requieren otra revisión o carecen de código. La diferencia de 903 a 917 corresponde a once bibliotecas, la carga única de Arena y los diálogos propios de Sam y Rose. Las correcciones sobre scripts ya adaptados no aumentan el total.

[Checklist general](CHECKLIST-1.8.md) · [UID y AID](CHECK-UID-AID.md) · [Archivos](CHECK-SCRIPTS.md) · [NPC](CHECK-NPC.md) · [Excepciones](EXCEPCIONES-R2.md) · [Equipo y campos](MOVIMIENTOS-R3.md)

## Lista para el dueño del servidor

Las coordenadas son x/y/z del mapa y del archivo de aparición. Los NPC pueden caminar. Todas las casillas de juego están pendientes.

| Juego | Lugar | Coordenadas | Qué comprobar |
|---|---|---|---|
| [ ] | Sam | 32361/32198/7 | Decir `old backpack`. Rechazar una mochila con contenido. Entregar una vacía 3244, marcar 18256 y evitar otra entrega. |
| [ ] | Kroox | 32651/31887/9 | Probar antes y después de Sam. Aceptar `Sam send me` y `Sam sent me` y conceder 42535 tras la entrega. |
| [ ] | Puerta AID 42535 | 32455/31967/14 | Verificar el bloqueo sin permiso y el paso con permiso. Puerta nativa 1644. |
| [ ] | Cofre UID 62382 | 32455/31968/14 | Entregar una dwarven armor 3397 por personaje. Probar sin capacidad, reintentar y reconectar. |
| [ ] | Rose | 32971/32034/6 | Decir `rose` y comprobar la tienda original. |
| [ ] | Aldo | 32953/32110/6 | Decir `soft boots` y confirmar. Cobrar 10.000 de oro por un par gastado o con carga parcial. Rechazar las botas de cuero 3123 y las de carga completa. |
| [ ] | Cofre UID 64111, AID 2000 | 32130/32066/12 | Contenedor 2473. Una caña 3483, independiente de la katana. |
| [ ] | Cofre UID 64111, AID 2000 | 32174/32149/11 | Contenedor 4240. Una katana 3300, independiente de la caña. Probar el orden inverso con otro personaje. |

El UID 64111 sigue repetido en el mapa y puede producir una advertencia del motor. El script identifica cada cofre por posición, AID, contenedor y contenido. Guarda los dos premios por separado en `angelion-chests`. Si la entrega falla por espacio se puede reintentar. **Un personaje con el valor antiguo 64111 positivo queda bloqueado en ambos cofres** porque ese dato no permite saber qué recibió. Pendiente de decisión para personajes antiguos.

## Comprobaciones sin abrir el juego

- [x] Verificar en el OTBM los tres pares de contenedor y premio, y cotejar las coordenadas del índice.
- [x] Simular Sam, Kroox, Rose y Aldo con dobles de Lua. Aldo usa la duración del catálogo, conserva el objeto y devuelve el pago si falla la reparación.
- [x] Simular los dos cofres 64111, reintentos y rechazo de duplicados.
- [x] Comparar las 39 plantillas de NPC con `default.lua` por texto normalizado y código compilado. No se registra un segundo diálogo. Se conservan las tiendas XML.
- [x] Integrar las funciones heredadas de clases, espera, resultados de consultas, cadenas, tablas, vocaciones, posiciones, IP, agotamiento, storages y guerras en el entorno de Angelion. Las consultas se simularon.
- [x] Comprobar el registro de las llaves 9113 y 9172 y el cierre de entradas 6800 y 6802 con protección de casas y casillas ocupadas.
- [x] Simular módulos en reserva para DCQ, Rookgaard, Holy Icon, POI y seis jefes de tareas. El perfil no registra accesos sin ubicación.

## Equipo y campos

De 278 registros de equipo, 271 coinciden con el motor y uno se resuelve al transformar 9393 en 9392. Se retienen seis por conflictos de ranura o tipo en 9394, 9042 y 11705. Se mantienen las restricciones del catálogo de destino.

De 68 registros de campos, 29 entradas ya tienen evento y tres usan ahora el manejador nativo de pisada para 2140, 10181 y 10182. En 32 casos, el combate aplica el efecto al crear el campo sobre una criatura. Un segundo evento podría duplicar el daño. Queda pendiente la creación por otras vías. Los cuatro registros restantes corresponden a 7359 y 7360, que el catálogo no define como campos mágicos.

## Límites del lote

- [ ] Quedan 11 selectores de uso retenidos y 10 conflictos de equipo y campos. Consultar los motivos por ID en las tablas enlazadas.
- [ ] Faltan anclajes para 52 selectores. Hay 51 módulos de reserva asociados. El UID 10560 carece de rama en el Lua original de POI. No se inventaron posiciones ni premios.
- [ ] Los accesos de jefes en reserva comprueban destino y aparición. El diálogo antiguo menciona diez minutos, pero faltan límites de sala para aplicar una expulsión segura. En las dos puertas finales de POI se usan los siete tronos del perfil.
- [ ] Seis XML de NPC carecen de script de origen. El comando de anotaciones depende de la tabla de sanciones de 0.4. Las bibliotecas base heredadas requieren cotejo con las de TFS.
- [ ] Quedan pendientes persistencia, recarga del mapa, combate y pruebas con dos jugadores. La [ruta de 175 casos](RUTA-DOT.md) sigue disponible para los mecanismos anteriores.

Para reproducir la revisión, usar un directorio de salida nuevo con Lupa 2.9 desde la raíz del repositorio.

```powershell
python migration/angelion.py --target data --output out/r3
python migration/check_angelion.py out/r3
python -m unittest discover -s migration -p 'test_*.py'
```

## Integración con el perfil de main

La base comprobada es `b02aacc0057b8e109ee76aff8188748df480f4fe`. El README y los árboles de data, qa, src y artifacts se mantienen idénticos a esa base. Se compararon los 39 archivos de data modificados desde `7fbebd0` con la salida generada. El único solapamiento es `scripts/actions/others/doors.lua`, que recibe las llaves 9113 y 9172 antes del registro. El verificador exige que se conserve el resto del archivo.

La comprobación habitual del perfil ejecuta también `migration/test_seymour.lua` y `migration/check_main.lua`. Esta última carga las puertas generadas y las acciones de main con dobles de Lua. Comprueba los límites de las misiones de Waldo y Santa, la puerta de Sam, llaves incorrectas y correctas, falta de espacio, reintentos, propiedad de la carta y reversión del contrato de Bozo. El perfil de NPC XML de Angelion se genera por separado. Estas pruebas no validan los recorridos de Crystal en partida.

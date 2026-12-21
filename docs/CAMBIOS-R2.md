# Angelion Global · Revisión R2 para TFS 1.8 y 8.60

La revisión incorpora 121 Lua originales más al grupo adaptado. Pasó de 782 a 903. El recuento sigue los archivos de origen. Varias funciones se agrupan en un solo archivo de destino y algunas conservan la capa de compatibilidad del motor.

| Estado | Lua originales | Alcance |
|---|---:|---|
| Adaptados | 903 | Incluye 43 de paquetes anteriores, 537 scripts de NPC y las ampliaciones de esta revisión. |
| Cubiertos por el motor | 155 | 147 con selector equivalente, 5 implementaciones C++, 2 tareas del motor y 1 hechizo con palabras distintas. Falta confirmar paridad en partida. |
| Reserva | 124 | 47 NPC sin XML activo, 46 scripts sin registro y 31 sin anclaje válido. Compilados fuera de la carga de data. |
| Otros | 37 | 24 bibliotecas antiguas, 6 vacías, 5 adaptaciones parciales y 2 dependencias obsoletas. |
| Total | 1219 | Cada Lua de origen cuenta una sola vez. Los mods XML y las seis definiciones de criaturas convertidas desde XML se contabilizan aparte. |

[Checklist](CHECKLIST-1.8.md) · [Detalle por archivo](CHECK-SCRIPTS.md) · [UID y AID](CHECK-UID-AID.md) · [Excepciones](EXCEPCIONES-R2.md) · [Coordenadas](RUTA-DOT.md) · [CSV para el dueño](RUTA-DOT.csv) · [Prompt de revisión de código](PROMPT-DOT.md)

## Relación con los PR anteriores

Este cambio parte del primer lote del PR #11 en 74cafc7. El generador actúa solo sobre una salida nueva. No hay que copiar manualmente los paquetes incluidos. Se mantienen los 496 registros de acciones y movimientos del primer lote. Los 61 adicionales se reparten entre 51 de R2 y 10 de Trainers. De los 122 archivos que pasan a adaptados, 120 tienen adaptación propia y dos corresponden a movimientos del PR #9.

| PR | Decisión |
|---|---|
| #1 y #2 | Se conservan las 22 recompensas, dos movimientos y la estructura del servidor. |
| #3, #4 y #12 | Los paquetes Crystal quedan separados del perfil XML. No se cambian el alta, el tutorial de Santiago ni los spawns. |
| #5 | Se aplica el parche existente de seis duraciones al único registro de comida del motor en la salida. |
| #6 y #8 | Beholder y el catálogo se mantienen independientes. |
| #7 | Se reutilizan el portal de Pumin y los 14 UID de tronos y salidas. El progreso de los siete tronos usa KV en angelion-poi/thrones y evita colisiones con Forge y Paradox. |
| #9 | Las puertas y las 60 baldosas usan el paquete de Alvo. Dos objetivos por cabina, incluidas las dos salas 9004. |
| #10 | Se reutilizan las siete palancas, la flor, las puertas de vocación y el puente Premium. Honey Flower conserva el objeto 2984 y pasa a KV angelion-rook/honey-flower. |

El perfil es para una instancia nueva. No importa valores de progreso numéricos de la versión anterior. El mapa, la configuración y los datos activos del checkout quedan intactos. En el AID 11004 el uso corresponde a la palanca 2772 y los eventos de objetos corresponden a la placa 431. También se corrige en la copia el registro de /condition que usaba una variable de otro comando.

El archivo generado `out/r2/report.json` indica qué registros pertenecen a los paquetes previos. El inventario nativo está en docs/registry-1.8.json y corresponde al motor fijado. Al cambiar de versión hay que volver a cotejarlo. La carpeta reserve queda fuera de data.

## Mecanismos y misiones

- Se verifican UID, AID, posición, piso y tipo de objeto antes de transformar o retirar piezas. Hay controles de ocupación y repetición para paredes, palancas, puentes, portales y cambios de suelo. Los identificadores de objetos de 0.4 se traducen a ClientID.
- En Pythius se adaptaron el pico, la entrada, el control de duplicados y la restauración del piso. La salida UID 60127 sigue en reserva porque 922,1258,15 corresponde a otro mapa.
- AID 6462 en 32857,32225,11 conserva el anillo si faltan los tres árboles en 32857,32231–32233,11. El caso D001 queda bloqueado con el mapa base.
- UID 64111 está duplicado en 32130,32066,12 y 32174,32149,11. Faltan los UID 10300–10303 y 64115. El XML de POI menciona 10560 y su Lua carece de la rama correspondiente. No se inventaron premios ni ubicaciones.
- AID 18899 requiere usar desde inventario el vial 2874 con ese AID y storage 1889 en 26. La referencia física en 32256,32790,7 es 1910. Queda por confirmar dónde se obtiene el vial.
- Se adaptaron el espejo de Bazir, la piedra de POI, los portales de DCQ y las oleadas. Children of the Revolution cuenta a quienes pisan el AID.
- Los plazos elegidos son 600 segundos para el portal de las seis palancas 6551–6556 y 1800 segundos de espera global para 60994. Los intervalos heredados de incursiones se interpretaron en segundos, 1200 para jefes aleatorios y 28800 para Zzaion.
- Se generaron seis tipos desde sus XML originales con conversión de velocidad, cadáver, botín, ataques, defensas e invocaciones. Son Lizard Gate Guardian, Hatebreeder, Flamecaller Zazrak, The Old Whopper, Azerus1 y Azerus3. Se conservan Azerus y Azerus2 del motor. Las variantes 1 y 3 usan 7500 de vida y cadáver 8823. La transición al pisar el cadáver requiere verificación manual. No se registró el evento de muerte antiguo sin definición. En Hatebreeder se corrigió el cierre XML de defensas y se limitó la probabilidad superior al máximo a 100000.

## Registros y pendientes técnicos

Los 557 registros únicos por evento, UID o AID incluyen 493 generados, 40 reutilizados de los PR #7, #9 y #10 y 24 del PR #1. De los 52 selectores sin anclaje o rama, 51 tienen módulo en reserva. Un mismo archivo puede tener varios selectores. Para ítems se consolidaron 328 registros en 269 manejadores y se ampliaron 14 registros nativos. Se identificaron 1084 coincidencias nativas de acciones y movimientos. Quedan 278 registros de equipo y 68 de campos para cotejar con el comportamiento del motor.

Los 15 selectores conflictivos se detallan en [Excepciones](EXCEPCIONES-R2.md). Comida, máquina, puertas, ventanas y gamemaster quedaron parciales. El motor carece de la función antigua para /squelch. /notations comprueba si existe la estructura histórica de bans antes de leer notas. El archivo original `data/globalevents/scripts/start.lua` contiene SQL obsoleto y carece de registro XML. Se dejó fuera de la carga. Sharpshooter conserva las palabras nativas `utori con` en lugar de `utito tempo san`.

Los comandos de administración requieren cuenta de tipo 6 y acceso de grupo. /reports consulta reportes nuevos guardados en KV desde el callback del motor. !aol cuesta 50000 de oro, !changender consume tres días premium y !addon usa la muñeca de addon. Falta validar el balance y la paridad de permisos en partida.

## Comprobaciones locales

Se compiló el Lua activo y de reserva con Lua 5.5. Las pruebas usan dobles de la API y el registrador Lua del motor para las seis criaturas. Cubren, entre otros casos, 97 recompensas más Honey Flower del PR #10, 30 tareas, tres niveles de arena, Annihilator, Lazaran, nueve mecanismos temporizados, 18 controles de barreras y seis palancas de muros de Rookgaard, cinco cambios de suelo, Pythius y 269 manejadores de ítem. Se comprobaron referencias de las 589 plantillas XML de NPC. Otras seis definiciones sin script quedan fuera y ninguna colocación del mapa queda sin NPC.

Las marcas de código no certifican una partida. La hoja [RUTA-DOT.csv](RUTA-DOT.csv) es la plantilla inicial de 175 casos, incluidas 71 palancas. La evidencia histórica de una versión anterior se documenta [por separado](PRUEBAS-1.8.md).

### Correcciones verificadas en QA

- **Katana (D102, UID 60048):** adaptación nativa del enlace entre palanca y puerta, sin convertir un objetivo que no usa el script. En TFS 1.8 local con el mapa Global y un Scout normal nivel 300, la palanca abrió, el Scout cruzó sin teletransportarse a través de la puerta y la segunda activación restauró ambos objetos. Conserva el par 5107/5108 y no cierra el paso si hay una criatura en el marco.
- **Firewalker:** los ClientID 2118, 2119, 2123 y 2124 quedaron con un solo registro StepIn por campo, el nativo del catálogo. El arranque combinado ya no reporta esos duplicados. En prueba nativa con movimiento real del motor, el daño inicial con botas equipadas pasó de 20 a 2 en 2118 y de 10 a 1 en los otros tres campos. El calendario y el número de pulsos siguen siendo los de TFS 1.8; no certifica paridad con 0.4. Regenera en una carpeta de salida nueva para no arrastrar el Lua de Firewalker de una salida anterior.

- **Venore (D002, UID 3333):** con Dustrunner y Lightfoot en el paso, el cierre no tocó las rocas. Al quedar libres las dos casillas, el Scout volvió a usar la palanca, ambas rocas reaparecieron y la palanca recuperó su estado. No requirió cambio de código.
- **Estalagmitas (D023, UID 13229):** el único acceso constatado en el mapa base es el puente temporal que abre la placa AID 43200. No se movió la palanca ni se editó el OTBM. El flujo anterior eliminaba el suelo original al salir de la placa. La adaptación restaura el suelo 727 sólo después de que el puente y la placa se desocupan. El motor, sin cliente ni base, comprobó entrada a la placa, cruce a pie, dos usos de la palanca y restauración del terreno. La variante con varios personajes sobre la placa y un cruce ocupado se cubrió con la prueba Lua, no con dos clientes.

- **Pythius (AID 60126):** una apertura abandonada se restaura tras 120 s. Si todavía hay criaturas en el paso, la restauración espera y reintenta sin cerrar encima de ellas. Luego desaparece el portal y se reponen el suelo mixto, la roca y el sello para que otro jugador pueda abrir. La ventana de recuperación es nueva y no se atribuye al datapack 0.4. En el motor se comprobó que el plazo real de 120 s respeta un paso ocupado; otra prueba nativa aceleró sólo el plazo inicial para verificar el cierre al despejarse el paso y la reapertura. Lua también cubre entrada normal, fallo parcial y temporizador de una apertura anterior.

No se desplegó al VPS. Esta prueba no certifica los demás mecanismos, temporizadores ni la persistencia global.

Con Python y Lupa 2.9 instalados, ejecutar desde la raíz del repositorio con una ruta de salida nueva. El segundo comando ejecuta las verificaciones locales y regenera los listados. Si la hoja CSV ya contiene resultados, el generador se detiene para conservarlos.

```powershell
python migration/angelion.py --target data --output out/r2
python migration/checklist.py out/r2
lua migration/test_blightwalker_bridge.lua migration/lua/blightwalker_bridge.lua
lua migration/test_pythius_restore.lua out/r2/data/angelion/pythius.lua
```

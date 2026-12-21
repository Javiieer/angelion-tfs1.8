# Catálogo de migración: Angelion TFS 1.8 / 8.60

Este catálogo organiza la migración desde el datapack original. No describe Angelion OTZ ni el VPS. Los CSV tienen una fila por registro, misión, definición o librería, con estado, evidencia y siguiente paso. En Actions y Movements, filtra por `subsección` para ver **UID, AID y ClientID** sin duplicar filas. Los estados de QA cubren sólo el caso citado, no todo el archivo.

**Fuentes:** [Angelion original](https://github.com/Giorox/AngelionOT-Repo/tree/028bc7b6e7060204075641a397456662ee898dd6) · [Mateuz TFS](https://github.com/Mateuzkl/forgottenserver-downgrade-1.8-8.60/tree/f160f12ccf65532e64fd71e0972a4e4b68779db9). Corte: 21 de diciembre de 2026, después del primer lote de 10 scripts de Rookgaard.

| Sección | Registros | Rutas de origen distintas | Primer frente |
|---|---:|---:|---|
| [Action](Action.csv) | 625 | 247 | Recompensas únicas; después palancas, comida y puertas. UID/AID separados de ClientID. |
| [Movement](Movement.csv) | 770 | 160 | Puertas de nivel, ciudadanía y tronos. Probar entrada, salida y segundo intento. |
| [NPC](NPC.csv) | 595 | 537 | Primero colocados: comercio, misiones y transportes. Mantener un solo registro por nombre. |
| [Monstruo](Monstruo.csv) | 507 | 507 | Beholder/Elder, alias de POI y luego criaturas con loot básico. Separar nombre, spawn y combate. |
| [Magia](Magia.csv) | 132 | 82 | Primero las 4 sin candidato, luego Sudden Death, campos y conjuraciones. |
| [Arma](Arma.csv) | 218 | 3 | Tres callbacks; después varitas/rod y armas cuyo tipo no coincide. |
| [CreatureEvent](CreatureEvent.csv) | 11 | 11 | Primero login, death/kill e Inquisition; validar registro o asociación a criatura. |
| [GlobalEvent](GlobalEvent.csv) | 6 | 6 | No duplicar guardado/limpieza; validar anuncios y raids en reloj QA. |
| [TalkAction](TalkAction.csv) | 66 | 48 | Primero comandos informativos. No portar permisos antiguos por número. |
| [Raid](Raid.csv) | 86 | 86 | Parear cada XML con criatura, mapa y scheduler; probar la secuencia y el final. |
| [Mod](Mod.csv) | 8 | 0 | AntiBot y First Items siguen desactivados en TFS. Arranque sin equipo regalado. |
| [Quest](Quest.csv) | 23 | 0 | Rastrear productor y lector de storage. Acabar POI y después retomar quests por mapa. |
| [Librería](Librería.csv) | 16 | 16 | Rastrear quién carga cada Lua; portar sólo dependencias que se utilicen. |
| [Configuración](Configuración.csv) | 6 | 0 | Grupos, canales, outfits, vocaciones, etapas y servidores se comparan; no se copian. |
| [Mapa](Mapa.csv) | 4 | 0 | Cargar mapa, spawn y casas; confirmar anclajes, ClientID y mapa convertido. |

**Cómo contar.** Los registros son filas, no funciones únicas ni un porcentaje de migración. Un mismo Lua puede atender varios IDs y tener varios callbacks. La columna de rutas incluye el XML cuando la definición vive en XML; cero no significa que falte el archivo. En Actions y Movements, los 1 395 registros se expanden a 2 400 enlaces; un enlace no equivale a otro script. En NPC hay 595 definiciones, 548 nombres colocados y 596 colocaciones. En Quests hay 23 entradas de misión dentro de un registro de quest, no 23 cadenas jugables comprobadas.

## Estado y regla de cierre

- **QA en juego:** el caso citado pasó en Astra. En [PR #1](https://github.com/Javiieer/angelion-tfs1.8/pull/1), Doublet entregó una vez y rechazó el segundo uso; Banana pasó falta de espacio, reintento y reconexión; Small Axe entregó una vez y dejó ítem/storage; los AID 62325/58262 guardaron sus storages, con texto aún pendiente. En [PR #3](https://github.com/Javiieer/angelion-tfs1.8/pull/3) se vendió una Rapier por 5 gp. En [PR #4](https://github.com/Javiieer/angelion-tfs1.8/pull/4) se completaron los cuatro formularios; el recorrido físico no se validó.
- **Nativo comprobado:** el caso funciona sin port nuevo, con el alcance citado. **Candidato nativo** sólo significa que hay un registro comparable; no prueba equivalencia.
- **QA de código** o **Conversión probada:** pasó una prueba Lua o de datos; no implica que esté activo. [Comida #5](https://github.com/Javiieer/angelion-tfs1.8/pull/5), [Beholder #6](https://github.com/Javiieer/angelion-tfs1.8/pull/6) y [POI #7](https://github.com/Javiieer/angelion-tfs1.8/pull/7) siguen pendientes de sus pruebas en juego. Lo mismo aplica a [Trainers #9](https://github.com/Javiieer/angelion-tfs1.8/pull/9) y [Rookgaard #10](https://github.com/Javiieer/angelion-tfs1.8/pull/10): diez scripts originales de Rookgaard tienen pruebas Lua, no validación en Astra.
- **Bloqueo / Sin anclaje / No activar:** retener en su fila con el motivo. No borrar registros ni mover coordenadas para que cuadren.

## Orden de ejecución

1. Arranque limpio con la estructura integrada; confirmar mapa, registros y MariaDB de QA. Sin cambios en VPS ni en Angelion OTZ.
2. Cerrar en Astra Trainers, Rookgaard, Pumin + portal, alimento, Beholder y los cofres pendientes. Anotar paso concreto, rollback y evidencia después de reconectar.
3. Luego revisar quests por cadena completa: selector original → callback → storage → recompensa → repetición y persistencia. Resolver dependencias y conflictos antes de activar.
4. Actualizar la misma fila al terminar cada módulo. Para CSV en Excel usa delimitador punto y coma y UTF-8. No transformar UID/AID, storages o efectos como números de ítems.

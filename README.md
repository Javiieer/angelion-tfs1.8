# Angelion Global Server · TFS 1.8 / 8.60

Servidor Angelion original de Giorox, sobre el motor TFS 1.8 de Mateuz. Esta rama reúne el código del motor y los datos necesarios para preparar el servidor desde un solo checkout. No es Angelion OTZ.

| Ruta | Contenido |
| --- | --- |
| `src/`, `cmake/`, `vc18/`, `vcpkg*.json` | Fuentes de Mateuz y proyectos de compilación para Linux/WSL y Windows |
| `data/` | Datos del motor, catálogo ClientID y diario original de Angelion |
| `artifacts/` | Mapa ClientID comprimido, spawns, casas y datapack original sin activar |
| `schema.sql` | Esquema MySQL/MariaDB de la revisión fijada; no contiene jugadores del servidor |
| `migration/` | Materialización del mundo y herramientas para reproducir la migración |
| `docs/`, `licenses/` | Guías, revisión del estado y licencias de cada origen |

## Preparar y arrancar localmente

1. Desde la raíz, ejecuta `python3 migration/install_world.py` (Windows: `py -3 migration/install_world.py`). Comprueba hashes antes de instalar y nunca sustituye mapas distintos.
2. Sigue la [guía local de compilación y arranque](docs/ARRANQUE-LOCAL.md): compila el motor, importa el esquema en una base QA separada y usa la plantilla de configuración local.
3. Arranca desde la raíz del servidor y conecta Astra 8.60 a `127.0.0.1:17171`. Valida el mapa cargado en consola, registra un personaje QA y prueba paso/relog antes de probar quests.

El [estado de la migración](docs/ESTADO.md) distingue mapa convertido de gameplay verificado. Los lotes de scripts se publican mediante PR y no se activan por copiar todo el XML/Lua legado.

[Revisiones fijadas](upstream.json) · [Integridad entre ramas](docs/INTEGRIDAD.md) · [README original del motor](README.mateuz.md)

## Migración de scripts a TFS 1.8

**Solo QA:** el lote no se activa por defecto ni combina sus NPC XML con Crystal. No usar en un servidor activo; falta jugar con el mapa completo en Astra.

La [revisión R2](docs/CAMBIOS-R2.md) documenta los cambios desde el primer lote, los paquetes reutilizados y las [175 comprobaciones manuales](docs/RUTA-DOT.md).

La [revisión R4](docs/CAMBIOS-R4.md) detalla [los 108 Lua revisados y las coordenadas de 91 máquinas](docs/REVISION-R4.md). Las pruebas dentro del juego quedan pendientes.

La [revisión R3](docs/CAMBIOS-R3.md) incluye diálogos, bibliotecas, cofres, accesos y el [desglose de 346 movimientos](docs/MOVIMIENTOS-R3.md).

El [checklist de migración](docs/CHECKLIST-1.8.md) distingue los registros adaptados, los que pasaron pruebas de callback y las pruebas pendientes en partida. Incluye [UID y AID](docs/CHECK-UID-AID.md), [NPC](docs/CHECK-NPC.md) y [los 1,219 archivos Lua originales](docs/CHECK-SCRIPTS.md).

Para crear una instancia nueva con los scripts adaptados, instala Lupa 2.9 y ejecuta el perfil de QA. Este perfil usa NpcSystem de TFS en modo XML y reserva los registros del mapa Angelion. Consulta las [pruebas y decisiones de R2](docs/CAMBIOS-R2.md) antes de usarlo.

```sh
python -m pip install lupa==2.9
python migration/prepare.py --output out/qa-nueva --angelion-scripts
```

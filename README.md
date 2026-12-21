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

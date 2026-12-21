# Angelion OT original · TFS 1.8 / 8.60

Base de migración de [Angelion OT original de Giorox](https://github.com/Giorox/AngelionOT-Repo) al [motor de Mateuzkl](https://github.com/Mateuzkl/forgottenserver-downgrade-1.8-8.60). Se usan las revisiones exactas de [upstream.json](upstream.json). No incluye código ni cambios de Angelion-OTZ, parches de juego nuevos, clientes, llaves o bases de jugadores.

## Archivos publicados

El [mapa ClientID, casas, spawns y datapack original](artifacts/) están en el repositorio. El motor se obtiene de la revisión fijada de Mateuzkl durante la preparación; no se empaqueta un ejecutable.

## Preparar

Con Git y Python 3:

```sh
python3 migration/prepare.py --output out/angelion-tfs
python3 -m unittest discover -s migration -p 'test_*.py' -v
```

Esto obtiene ambas revisiones, prepara el motor en una carpeta nueva, convierte el mapa a ClientID, conserva los XML de casas/spawns e instala el diario de quests original. El contenido legado de Giorox (actions, movements, NPCs, monstruos, etc.) queda intacto en `original-giorox/`, separado de los registros activos de TFS. El motor usa CMake/C++ y Lua 5.5; sigue su README incluido en la carpeta preparada. Para QA usa una base MySQL/MariaDB nueva con el esquema de TFS y la configuración de ejemplo `config.angelion-qa.lua.dist`.

**Estado:** mapa completo convertido y verificado estructuralmente. Esto no significa que las quests y NPCs estén jugables en TFS: la activación de Lua legado requiere portarlo y probarlo. Consulta [los hallazgos de compatibilidad](docs/ESTADO.md) antes de usar esta base.

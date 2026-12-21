# Compilar y arrancar Angelion TFS 1.8 en QA local

Usa un checkout limpio del servidor, Git y Python 3.11 o posterior. Ejecuta el materializador de mundo desde la raíz y confirma que imprimió el resultado. Los puertos de QA son **17171 login/estado y 17172 juego**, ambos en loopback. No uses la base ni la configuración del VPS.

## Windows (x64)

Instala el toolset de Visual Studio compatible con la solución fijada, C++ y vcpkg. El [README de Mateuz](../README.mateuz.md#compilation) indica las versiones y cómo integrar vcpkg. Abre `vc18/theforgottenserver.sln` en Release/x64. Conserva el ejecutable y sus DLL de ejecución juntos y arranca poniendo el directorio de trabajo en la raíz del servidor, no en la carpeta de compilación. Usa `py -3 migration/install_world.py` para materializar el mapa si prefieres el lanzador de Python de Windows.

## Linux y WSL

Compila con los pasos del [motor fijado](../README.mateuz.md#compilation), desde la raíz del checkout. El script `build.sh` del motor puede instalar dependencias de compilación en la máquina local; revisa sus pasos antes de ejecutarlo. Ejecuta el binario resultante con la raíz del servidor como directorio de trabajo.

## Base, configuración y prueba de arranque

- Importa `schema.sql` del motor en una **nueva** base MySQL/MariaDB. Configura un usuario dedicado para esa base, no el usuario raíz. No importes el SQLite de TFS 0.4 ni bases de jugadores.
- Copia `config.angelion-qa.lua.dist` a `config.lua` local y sustituye la contraseña de ejemplo. Revisa puerto de MariaDB, rutas y usuario en tu equipo. La plantilla selecciona Crystal, deshabilita el puerto de administración y deja apagado Account Manager. Crea una cuenta específica de QA con el flujo documentado por Mateuz antes de jugar.
- El motor requiere su configuración de login compatible con el cliente; sigue la guía original fijada del servidor y no agregues llaves o credenciales a Git.
- Verifica `SERVER ONLINE`, carga de `Angelion-ClientID`, puerto de juego 17172 y login en Astra. Un buen arranque no demuestra que los scripts legados sean funcionales. Al probar recompensas, registra si funcionó el segundo uso, la falta de espacio y el relog.

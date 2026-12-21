# Integridad del árbol del servidor

Los archivos de compilación provienen de la revisión fijada de Mateuz. Se preserva su estructura `src/`, `data/`, `vc18/`, `cmake/`, `scripts/`, `tools/` y vcpkg; el README original se guarda como `README.mateuz.md`. El diario de muestra de Mateuz se conserva en `docs/mateuz/quests-ejemplo.xml` y `data/XML/quests.xml` contiene el diario original de Giorox. Tener el diario no habilita automáticamente su lógica.

No se importan las llaves, la configuración personal, bases activas, ejecutables, automatizaciones de publicación de upstream ni scripts de despliegue. El mundo original comprimido es la fuente canónica; `migration/install_world.py` materializa y verifica el OTBM y sus dos XML sin modificar una instalación con datos distintos. Los tres resultados se ignoran en Git. Las licencias de los dos componentes se mantienen por separado.

Al abrir otro PR, parte de `main`, mantén su árbol completo, no reemplaces ramas con archivos de un ZIP y revisa `git diff --name-status origin/main...HEAD` para detectar borrados y renombres inesperados. Un PR de scripts no debe eliminar `src/`, el catálogo o el mapa. Conserva las adaptaciones verificables por lotes y documenta sus requisitos de QA.

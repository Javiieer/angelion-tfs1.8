# Dot · revisión de código sin entrar al juego

Trabaja en la raíz del repositorio Javiieer/angelion-tfs1.8, en la rama de la revisión R2. Revisa exclusivamente el código de los mecanismos de Angelion Global en TFS 1.8 y cliente 8.60. No hagas scouts, no abras el cliente, no conectes personajes, no inicies servicios ni modifiques la base de datos o el servidor en uso. El dueño hará las pruebas dentro del juego.

Usa `docs/RUTA-DOT.csv` y `docs/RUTA-DOT.md` como referencias de coordenadas, junto con `docs/tiles-qa.json`, `docs/angelion-map.json` y `out/r2/report.json`. Trabaja por caso y comprueba las coordenadas, UID y AID, el piso, la conversión ServerID a ClientID, los requisitos, el cierre, la repetición y el manejo de casillas ocupadas. Revisa que no se borren objetos de terceros ni se consuman requisitos al fallar. Para 6462 conserva el anillo si faltan los árboles. No inventes ubicaciones ni edites el mapa.

Corrige los defectos reproducibles en las fuentes de `migration`. Conserva los cambios del usuario. Puedes comprobar sintaxis y ejecutar pruebas unitarias locales con dobles de la API de TFS. No ejecutes pruebas en el juego. Entrega los archivos modificados y los casos que requieren prueba manual con sus coordenadas. No marques ninguna prueba del cliente como aprobada.

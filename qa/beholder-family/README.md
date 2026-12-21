# Beholder y Elder Beholder (Angelion 8.60)

Lote optativo de dos criaturas adaptadas del [Angelion original, revisión fijada](https://github.com/Giorox/AngelionOT-Repo/tree/028bc7b6e7060204075641a397456662ee898dd6). Incluye los nombres que ya exige el mapa: 241 Beholder y 38 Elder Beholder. No modifica `spawn.xml` y no renombra ni sustituye a Bonelord, Elder Bonelord u Old Beholder del motor. [Licencia de origen](../../licenses/Giorox-GPL-3.0.txt).

- Beholder: look 17, 260 HP, 170 XP, hasta seis Skeleton.
- Elder Beholder: look 108, 500 HP, 280 XP, hasta seis invocaciones Gazer/Crypt Shambler en total.
- Se conservan la lista, el tipo físico/elemental, el intervalo, la probabilidad y los rangos de ataques del donante, y los contenidos de las bolsas de loot. Las velocidades Lua 75/85 siguen los valores de la base TFS para estas criaturas equivalentes; la velocidad efectiva, mitigación y selección de objetivo requieren contraste en juego.
- Excepción semántica de loot: el ServerID antiguo 2175 se llama `spellbook`, pero su sprite antiguo convierte a ClientID 648, que TFS cataloga como `nature magic spellbook`. Usamos ClientID 3059, el `spellbook` real de la base, sin afirmar equivalencia de atributos. No se cambiaron nombres ni estadísticas de ítems globales.

## QA

Instalar sólo los dos Lua de `data/monsters/angelion_legacy/` en la carpeta equivalente del servidor de QA, verificando antes que no existan otros registros **Beholder** o **Elder Beholder**. No se requiere reemplazar archivos nativos. Probar:

```sh
lua /ruta/qa/beholder-family/test_register.lua /ruta/qa/beholder-family/data/monsters/angelion_legacy /ruta/a/servidor
```

Pasa con el registrador Lua real y dobles de la API C++: dos nombres distintos, HP/XP/look/cadáver, orden y tipo de ataques, invocaciones y loot anidado. Prueba de juego pendiente: cargar el mundo en una instancia QA aislada y comprobar que al arrancar no falten los dos registros; observar spawns en (32968,31484,5) y (32971,31481,3), verificar daño/ataques, muerte, cadáver e invocaciones y confirmar el loot en un entorno controlado. No se aplicó al servidor activo.

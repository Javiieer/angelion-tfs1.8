# Pits of Inferno: portal y siete tronos
Lote optativo de QA para Angelion TFS 1.8/8.60. No está cargado por defecto ni toca el mapa.

- **Portal UID 9900:** solo deja pasar con los cuatro formularios terminados (storage 356 exactamente 2, escrito por los NPC del PR #4). Desde (32732,32264,15) va a (32786,32308,15); si no, vuelve a la casilla anterior. Para un origen inválido al reconectar usa la aproximación sur (32732,32265,15). El destino nativo del item es cero en el mapa original y en el convertido.
- **Tronos y salidas:** los siete tronos y siete verificaciones existentes mantienen sus 14 UID, coordenadas, destinos y efectos. Bazir teletransporta desde la primera visita, como el donante. Para comprobar cada ubicación, véanse los dos reportes JSON.
- **No se reutilizan los storages numéricos de los tronos.** El 10001 es también el límite de polvo de Forge de Mateuz, y el donante comparte 10004 y 10008 con Paradox. El progreso nuevo vive por jugador en KV `angelion-poi/thrones`. No se importan valores viejos ambiguos. No se migra aún el atajo AID 61133: debe leer los siete valores de ese mismo ámbito y pasar su propia QA. No se añadieron tronos ni recompensas nuevos.

Donante: [Giorox/AngelionOT-Repo](https://github.com/Giorox/AngelionOT-Repo/tree/028bc7b6e7060204075641a397456662ee898dd6/data/movements/scripts/pitsofinferno). Motor de referencia: [Mateuzkl](https://github.com/Mateuzkl/forgottenserver-downgrade-1.8-8.60/tree/f160f12ccf65532e64fd71e0972a4e4b68779db9). Mapa convertido SHA-256 `e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc`.

## Validación
Desde esta carpeta con Lua:
```sh
lua test_portal.lua data/scripts/movements/angelion_pumin_throne_portal.lua
lua test_thrones.lua data/scripts/movements/angelion_poi_thrones.lua /ruta/al/donante/data/movements/scripts/pitsofinferno/thrones.lua
```
Pasaron 14 casos del portal, 28 comparaciones con el callback donante y 4 casos de registro/guardas adicionales del lote de tronos. Se probaron mensajes, posición final, escritura única, rechazo sin sello y efectos. Las pruebas usan dobles para la API; no verifican cliente, guardado real ni colisiones al caminar.

**Bloqueo de activación:** en una instancia QA de un solo servidor, copiar únicamente los dos scripts al `data/scripts/movements/` de QA y comprobar el log al arrancar. Usar personajes QA sin privilegios: sin formularios y luego con los cuatro; comprobar el cruce de Pumin; tocar el trono, reconectar y reintentar; comprobar la salida con y sin sello. Repetir las pruebas para los otros seis tronos, en particular Bazir y los destinos con objetos. Probar que Forge y Paradox no cambian. Quitar los dos scripts si falla la prueba; no modificar el VPS ni borrar la base real.

# Comida: seis duraciones del Angelion original

Parche optativo sobre el único handler de comida de Mateuz TFS 1.8/8.60. Usa segundos enteros, incluso para los 88 s que no son un múltiplo de 12. No registra acciones nuevas ni altera frases, sonidos, límite de saciedad, mapa o base de datos.

| ServerID original | ClientID en TFS | TFS base (s) | Angelion (s) |
|---|---|---:|---:|
| 2362 | 3250 | 60 | 48 |
| 2690 | 3601 | 36 | 72 |
| 2796 | 3732 | 60 | 300 |
| 7158 | 7158 | 180 | 300 |
| 7159 | 7159 | 156 | 180 |
| 9005 | 8177 | 84 | 88 |

Los valores provienen de `data/actions/scripts/foods/food.lua` del [datapack original](https://github.com/Giorox/AngelionOT-Repo/tree/028bc7b6e7060204075641a397456662ee898dd6), con registro comprobado en su XML y conversiones de `items.otb`. Se mantiene su [licencia](../../licenses/Giorox-GPL-3.0.txt). Se excluyeron variantes con cero segundos, aliases sin handler, cambios de frase y el límite original exacto de 1 200 s: requieren pruebas propias.

## Prueba aislada

Con el datapack de Mateuz fijado en `f160f12ccf65532e64fd71e0972a4e4b68779db9` y el TFS de QA detenido o en un entorno de pruebas separado, desde la raíz del servidor:

```sh
git apply --check /ruta/qa/food-durations/food-durations.patch
git apply /ruta/qa/food-durations/food-durations.patch
lua /ruta/qa/food-durations/test_food.lua /ruta/food-original.lua data/scripts/actions/others/food.lua
```

Conservar `food-original.lua` antes de aplicar. Reversión: `git apply --reverse /ruta/qa/food-durations/food-durations.patch`. No cargar el parche como un segundo Lua: debe existir un solo handler nativo.

- **Prueba local de la base:** Astra confirmó consumo de roll y 34 s restantes en MariaDB al salir aproximadamente 2 s después. Con banana, zanahoria y jamón de dragón, el segundo jamón se rechazó y la condición persistió al reconectar.
- **Prueba automatizada del candidato:** función real `onUse` con dobles para jugador, inventario y efectos. Los 88 registros y sus frases se conservan; se probaron las seis duraciones, un límite justo por debajo, igual y por encima, consumo sin doble registro y reversión byte por byte.
- **Pendiente:** iniciar el servidor de QA con el parche, usar roll con un personaje sin comida y verificar aproximadamente 70 s restantes tras salir 2 s después; repetir para 8177 y confirmar saturación sin consumir otro ítem. No se aplicó al servidor que estaba en uso.

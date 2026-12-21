# Lote QA: recompensas por UID y movimientos por AID

Propuesta de migración de Angelion original a Mateuz TFS 1.8/8.60. La preparación normal no instala este lote. No reemplaza archivos del engine ni cambia el mapa.

- 22 recompensas de una sola entrega, entre ellas Doublet (4506), Small Axe (13200) y Banana Palm (64114). Exigen UID, ClientID y posición exactos de la instancia. Si falla la entrega, el storage no se consume.
- 2 movimientos, AID 58262 y 62325, para marcar el paso de una etapa en los puntos originales; no teletransportan.
- [Manifiesto de procedencia y anclajes](actions-stage2-evidence.json). Adaptado de Giorox; se conserva la atribución y la [licencia del datapack](../../licenses/Giorox-GPL-3.0.txt). El lote depende del contrato de Lua de la revisión de Mateuz fijada para el proyecto.

## Reproducir el lote

1. Prepara una instancia QA nueva con la versión fijada de `migration/prepare.py` y una base local desechable. Confirma que `data/world/Angelion-ClientID.otbm` tiene SHA-256 `e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc`.
2. Antes de arrancar QA, copia sólo los dos archivos Lua de `data/scripts/` de este lote a las rutas equivalentes. No los instales junto a variantes anteriores que registren las mismas Actions o Movements. Un servidor modificado requiere volver a verificar posibles registros duplicados.
3. Desde esta carpeta ejecuta `python3 test_actions_stage.py --lua /ruta/al/lua5.5 --overlay .`. La prueba aislada verifica faltas de espacio, reintento, no duplicación, posición/ID incorrectos y exclusión de actores no jugadores. Para desactivar el lote en QA, retira sólo los dos Lua antes del siguiente arranque. No reviertas automáticamente los storages de un personaje con progreso.

**Prueba real:** en el mapa QA se abrió Doublet en Astra; entregó una vez y el segundo intento encontró el cofre vacío. Sigue pendiente repetir con inventario lleno y relog con cuentas de QA y recorrer en cliente los dos movimientos. No se da por probada la quest completa a partir del callback.

Fuera del lote: UID duplicado 64111; caja de elección 61904–61906 por storages inconsistentes; kit automático; bridge 10300–10303 ausente; candidatos que chocan con rangos nativos; AID 60042 pendiente de verificar su aterrizaje.

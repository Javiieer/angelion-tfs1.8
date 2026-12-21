# Estado de la base original

Este documento describe la base inicial. Para la migración posterior de Lua, consulta [el checklist de TFS 1.8](CHECKLIST-1.8.md) y [la evidencia de QA](PRUEBAS-1.8.md).

| Comprobación | Resultado |
| --- | --- |
| Referencias de ítems | 12,011,203; 10,821,592 convertidas; cero sin equivalencia |
| Estructura | 12,830,478 nodos comparados; se preservan 16 towns, 1,302 colocaciones AID y 437 colocaciones UID |
| Mapa | 9,493,855 tiles; 90,093 tiles de casas; XML lateral con 1,021 casas |
| Spawns originales | 21,227 grupos, 40,014 colocaciones de monstruos y 596 de NPC |
| Quests | Diario XML del donante, 23 misiones declaradas; no prueba sus callbacks |
| Lua original | Conservado como fuente; no activado ciegamente sobre RevScriptSys |

[Informe de conversión](map-clientid-audit.json) · [Validación independiente](map-structure.json) · [AID y UID de muestra](map-attachment-audit.json)

## Límites conservados, sin corregir en esta base

- UID 64111 duplicado en (32130,32066,12) y (32174,32149,11). No se renumeró.
- El ClientID 4653 de agua baja en Giorox tiene clase y colisión distintas en Mateuzkl; 31,029 colocaciones. No se publicó el ajuste experimental. También se detectaron diferencias de flags en otros ítems.
- No existen los cuatro UID esperados del puente (10300–10303) en el mapa original. Rookgaard es town 6. Santiago está colocado, pero el mapa original no contiene spawns de Zirella, Carlos ni Cockroach.
- No se hizo un arranque jugable de la migración. El [build Linux de la revisión del motor](https://github.com/Mateuzkl/forgottenserver-downgrade-1.8-8.60/actions/runs/50648502605) pasó CI, pero el entorno de prueba no pudo abrir el socket local de MySQL.

La siguiente etapa, fuera de esta base, es convertir y verificar las funciones Lua sin cambiar IDs de activación, probar NPCs, progreso de quests, movimientos, recompensas y relog antes de considerar un despliegue.

# RH Buyer para Crystal (Angelion TFS 1.8/8.60)

Adapta el NPC `RH Buyer` del datapack de Giorox (nombre en juego: **Loot Buyer 2**) a la lista de comercio ClientID para la revisión fijada de Mateuz. Su spawn original se conserva en (32363, 32210, 6). Ver [licencia del donante](../../licenses/Giorox-GPL-3.0.txt). No se cambia el catálogo global ni se sustituye un comerciante nativo de Crystal.

## Uso aislado

- Verifica el [mapa ClientID original](../../artifacts/) y configura `npcSystem = "crystal"` en una instancia local de QA.
- Copia los dos archivos bajo `data/npc` a su ruta correspondiente antes de arrancar esa instancia. Si ya existe `scripts/angelion_legacy/default.lua`, conserva el archivo si es idéntico; no sobrescribas una variante de otro lote o mezcles librerías de NPC.
- La preparación del repo no activa este lote por defecto. No se modifica el VPS ni otros proyectos.

## Evidencia

Astra mostró el saludo, abrió la tienda con `trade` y ofreció 5 gp por una rapier (ClientID 3272). Al vender exactamente una, desapareció el objeto y quedaron 5 monedas (ClientID 3031), confirmadas tras salir del juego. Es una prueba de la rama de venta de ese artículo, no de todo el catálogo ni de todas las compras.

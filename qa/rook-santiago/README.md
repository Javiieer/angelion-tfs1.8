# Santiago y la playa de Rookgaard · QA de Angelion TFS 1.8 / 8.60

Paquete optativo. No reemplaza el mapa, no cambia el servidor estándar y no
forma parte del lote de Astra del PR #11. Funciona sobre los datos preparados
con el backend Crystal de Mateuz, no con el modo XML de ese PR, ni con OTZ.

## Qué incluye

- Configuración separada para pruebas en loopback. El alta sin selección de
  vocación sólo usa NONE si se inicia nivel 1, town 6, en (31975, 32277, 7).
  No cambia de posición a personajes existentes. FirstItems no regala equipo
  al personaje nuevo de ese perfil.
- Cofre 7757 en (32034, 32276, 5), enlazado sólo al arrancar QA. Respeta
  selectores previos y usa AID 62436, ausente del mapa y de las referencias
  literales examinadas. La recompensa es mochila con abrigo; no se deja en el
  piso ni se marca recibida si no cabe.
- Santiago exige el abrigo equipado para entregar el club. Retira tres patas,
  da 100 XP una vez, y sigue con curación, pescado y aviso de Zirella. No
  equivale al encargo custom de diez patas del donante; ese encargo no se
  reemplaza en el servidor estándar.
- Cuatro apariciones QA de Cockroach bajo la casa (120 s) sobre suelo sin
  bloqueos, sin ocupar la escalera ni la llegada. Son reconstruidas, no
  ubicaciones históricas. No se modifica el binario ni el OTBM.

## Preparar sin instalar

Desde la raíz del repositorio, prepara el servidor Crystal normal con
`migration/prepare.py` (sin `--angelion-scripts`). Luego:

```sh
python qa/rook-santiago/prepare.py RUTA_TFS_PREPARADO RUTA_OVERLAY_NUEVA
lua qa/rook-santiago/test_first_items.lua RUTA_OVERLAY_NUEVA/data/scripts/creaturescripts/others/firstitems.lua
lua qa/rook-santiago/test_santiago_rewards.lua qa/rook-santiago/santiago_rewards.lua
lua qa/rook-santiago/test_santiago_chest.lua qa/rook-santiago/santiago_chest.lua qa/rook-santiago/santiago_rewards.lua
lua qa/rook-santiago/test_santiago_dialogue.lua RUTA_OVERLAY_NUEVA
```

La preparación valida las huellas del mapa ClientID, spawn y NPC de partida y
acepta LF o CRLF en los dos archivos de texto sin ocultar cambios de contenido.
El perfil selecciona Crystal de forma explícita y limita el juego y el estado
a loopback 17171/17172; desactiva el protocolo de administración.
Sólo escribe siete archivos en un directorio nuevo. No arranca nada ni toca
la base de datos. El directorio de salida no es un segundo servidor completo.

## Pendiente antes de fusionar

1. Compilar el motor con el cambio de alta y usar únicamente una instancia QA
   aislada (puertos 17171/17172, servicio de BD local y BD descartable).
2. Crear el personaje por Account Manager, entrar sin equipo en la playa,
   seguir los 59 pasos candidatos hasta Santiago y comprobar el relog. El
   barco no forma parte de la ruta. `beach-route.json` documenta el trazado
   estático y la rampa.
3. En Astra: usar el cofre, probar falta de espacio/reintento, equipar el
   abrigo, recibir el club, bajar al sótano, obtener tres patas como botín,
   regresar y verificar que no se repiten premios al reconectar. Confirmar
   el orden de carga de Crystal/GlobalEvent y que no se bloquean otros cofres.
4. Revisar recuperación controlada si se pierde el abrigo y verificar el
   marcador de Zirella. La misión de Zirella queda fuera del paquete.

Las pruebas actuales usan dobles de Lua con el diálogo real adaptado; los
spawns y el camino se inspeccionaron como datos. No prueban arranque,
jugabilidad, inventario real ni persistencia en BD. No desplegar este borrador.

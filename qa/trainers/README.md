# Trainers de Angelion: salas y Alvo

Paquete optativo para **Angelion TFS 1.8 / 8.60**, no OTZ. Donante [Giorox](https://github.com/Giorox/AngelionOT-Repo/tree/028bc7b6e7060204075641a397456662ee898dd6) y destino [Mateuz](https://github.com/Mateuzkl/forgottenserver-downgrade-1.8-8.60/tree/f160f12ccf65532e64fd71e0972a4e4b68779db9). Mapa convertido exacto `e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc`.

- **60 baldosas, AID 9000–9004**, en pisos 8–11 de la zona. Los 124 destinos exactos del Lua viejo tienen objetos o suelos que el catálogo de Mateuz marca sólidos. En las 58 baldosas normales los dos Alvo se desplazan una casilla hacia la persona, al suelo libre dentro de la misma cabina. En las dos salas AID 9004 se usan los dos sitios libres cercanos; no se restauran aún los otros dos tras la pared. Son 120 destinos posibles, dos por baldosa ocupada, no 120 criaturas permanentes.
- Se mantienen puertas AID 4214 únicamente en **(32282,32211,9)** y **(32282,32214,9)**. No permiten entrada a una cabina ocupada y siempre revisan que el destino esté disponible. Los AID 4211–4213 y UID 16000 no están en este mapa, así que no se registran. Marcas de arena de Rookgaard no pertenecen a esta zona.
- El port de Alvo usa ClientID **5787**, HP **999,999**, resistencia original y ataque nominal **1**. Para que sea un entrenador y no una fuente de recompensas, queda fijo y sin loot, XP o cadáver; tampoco se puede invocar ni desplazar. La curación sigue configurada; su efecto real y avance de skills se deben comprobar con cliente.
- El registro de movimiento usa anclajes exactos y no fuerza spawn sobre bloqueos ni acepta alternativas del motor. Retira únicamente Alvo que creó, no la criatura superior de una casilla. Al salir retira los dos; una comprobación por cabina activa recupera abandono inesperado. No hay polling cuando están vacías. No cambia el mapa, las reglas del VPS ni el motor.

## Comprobar en QA antes de activar
Las pruebas cubrieron 60 baldosas con entrada repetida/salida propia/tercero, seis casos de error y cuatro de puerta, además del perfil de Alvo. Usan dobles: **no confirman aún sprites ni combate en Astra**.

```sh
lua test_trainers.lua data/monsters/angelion_legacy/alvo.lua data/scripts/movements/angelion_trainers.lua data/scripts/actions/angelion_trainer_doors.lua pads.txt
```

En una sola instancia QA, copiar esos tres Lua y comprobar log sin duplicados. Usar dos personajes QA: probar baldosa normal **(32249,32209,8)** y especial **(32283,32211,9)**. Confirmar sprite, dos objetivos, avance de skills, daño real, que no aparezca una copia extra, que un tercero no retire los objetivos y que salgan al abandonar. Probar bloqueo de puerta y cruce de salida. En estas baldosas el mapa original marca No-PvP y No-Logout: hacer logout tras salir normalmente y después probar una desconexión controlada desde una cuenta QA; no cambiar los flags del mapa. Para revertir, retirar los tres Lua de QA y volver a iniciar la instancia cuando no haya una sesión activa.

`verified-anchors.json` guarda pad, AID, ClientID y comparación entre posiciones donantes y posiciones candidatas. `pads.txt` es su proyección para los fixtures.

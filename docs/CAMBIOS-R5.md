# Angelion R5 para TFS 1.8

Base inicial d1da031, con R4 y la separación de perfiles de #24. Se incorporó la corrección de Kevin de ead524d. R5 modifica el generador optativo y sus pruebas. Las fuentes de Crystal, el README principal, el motor, los mapas y el esquema de la base de datos permanecen intactos.

[Las 48 fuentes y el motivo de cada decisión](REVISION-R5.md) · [Checklist general](CHECKLIST-1.8.md) · [UID y AID](CHECK-UID-AID.md)

## Recuento

| Grupo | R4 | R5 |
|---|---:|---:|
| Adaptados en el perfil | 932 | 932 |
| Cubiertos por el motor | 172 | 176 |
| Compartidos | 61 | 61 |
| En reserva | 44 | 40 |
| Parciales | 4 | 4 |
| Sin código | 6 | 6 |
| Total | 1219 | 1219 |

El perfil genera cambios de ejecución en tres archivos frente a R4 sobre la misma base. Son A Sweaty Cyclops.lua, angelion/items_extra.lua y scripts/angelion/objects.lua. Los callbacks archivados se evalúan por separado.

Los cuatro cambios de clasificación son el regalo explosivo, las semillas para macetas y Strong Energy Strike y Strong Ice Strike. Los originales sin XML permanecen archivados. Se usan los registros de TFS con sus reglas, efectos y fórmulas. Las mejoras de Koshei y pesca afectan a scripts ya contados. Los 40 Lua en reserva se dividen en 23 sin anclaje utilizable, 13 sin registro XML y cuatro variantes de NPC. Los 44 selectores XML sin anclaje son un recuento distinto.

Los parciales mantienen seis exclusiones comprobadas en el catálogo de ítems. La armadura 8040 queda fuera de comida, la barandilla 5304 fuera de ventanas y 5747, 8267, 8268 y 9569 fuera de puertas. En gamemaster.lua, /cliport está cubierto. /squelch requiere interceptar el mensaje antes del envío en el motor.

## Cambios y pruebas pendientes en partida

Todas las posiciones siguen el orden x/y/z. Las casillas quedan pendientes de comprobación nativa por el revisor.

- [ ] **A Sweaty Cyclops** en 32698/31674/3. Pedir amulet con y sin la misión de los tres bast skirts completada. Requiere un fragmento de cada tipo 7528–7531 y 50 monedas de platino 3035. Comprobar cancelación, cambios de interlocutor, despedida y dos respuestas yes. La orden queda registrada una vez en 3212 con vencimiento a 24 horas. Si falla el cobro, se devuelven los fragmentos ya retirados al inventario o al buzón si falta espacio.
- [ ] **Entrega del amuleto**. Antes del vencimiento no se entrega nada. Al vencer, la falta de espacio debe permitir reintentar. Al recibir 7532, el valor -2 impide otra entrega. Verificar persistencia al volver a conectar. La prueba offline usa reloj simulado.
- [ ] **Intercambios del cíclope**. Verificar tres faldas por la habilitación 52180, los cuatro canjes de metal, seis proyectiles por soul orb y el avance de 52186 de 1 a 4 con tres canjes de mineral por engranaje. R5 lee el contador directamente y conserva el coste de cada receta.
- [ ] **Koshei** en 33271/32406/12. Hay un spawn en el XML. El monstruo de TFS deja restos 7538, mientras que 6028 corresponde a un lich común. Usar únicamente el amuleto propio sobre 7538 dentro del área original 33264–33278/32402–32417/12. La marca 36205 solo cambia si se consume el amuleto. Los AID 21190 y 21191 están ausentes y se evita una segunda invocación. No se ha establecido una puerta que consuma 36205.
- [ ] **Pesca**. Probar la caña 9306 con clavo 953 sobre agua permitida. Sin capacidad para 9307 se conserva el clavo y no se suma habilidad. Se conserva la tirada de la fuente registrada. Sobre restos 9582 se comprueba propietario, contenido vacío y transformación a 2886 antes del botín. La caña común 3483 sigue en TFS. La variante fishin2g carece de registro.
- [ ] **Registros nativos**. Probar el regalo 906 y una semilla 647 sobre una maceta 306. Debe resultar 316 y conservarse cualquier objeto distinto de la semilla. Verificar los hechizos 151 y 152 con sus respectivas vocaciones.

## Accesos sin resolver

**Paradox**. Las doce placas 11006–11009 entre 32476–32481/31902–31903/1 mantienen sus marcas separadas de Demon Oak. Los cofres 2472 entre 32477–32480/31900/1 están vacíos y sin etiquetas. El XML usa AID 9901–9904. El Lua pide UID 5045–5048. Las placas indican huevo, oro, talons y varita. El script de premios indica talons, oro, varita y llave. Hace falta una fuente que relacione cada cofre con su premio y con la elección compartida 9000. R5 elimina la asociación provisional por orden incluso de los módulos archivados. No se registra una entrega.

**Tiquandas Revenge y Demodras**. Las entradas UID 14505 en 32877/32583/7 y 14506 en 32769/32290/10 requieren un permiso del mismo número en 1. El código de Grizzly no lo concede. Las versiones antiguas piden 16693 y 16730 y usan 16694 y 16733 para marcar la visita. Ni el spawn de una incursión ni las salidas de la sala acreditan una misión de acceso. Faltan los otorgantes y sus requisitos. Se simuló un permiso explícito únicamente para comprobar ocupación y consumo único.

## Reproducción offline

Usar Python con Lupa 2.9 y un directorio de salida nuevo. El generador escribe en out, y checklist ejecuta las pruebas y actualiza los documentos derivados.

~~~powershell
python migration/angelion.py --target data --output out/r5
python migration/checklist.py out/r5
python -m unittest discover -s migration -p 'test_*.py'
git diff --check
~~~

Para repetir los controles sin regenerar documentos, ejecutar `python migration/check_angelion.py out/r5`. Las comprobaciones usan Lua 5.5 con dobles de la API. Incluyen la ausencia de registros de Postman de Crystal en el perfil XML y sus controles de misión en el perfil Crystal. No verifican la persistencia real, los combates ni la carga del servidor.

# Angelion R6 para TFS 1.8

[44 Lua revisados y 114 puertas](REVISION-R6.md) · [Checklist general](CHECKLIST-1.8.md) · [UID y AID](CHECK-UID-AID.md)

R6 parte de 58ad2fc después de R5 y Postman M05. Solo cambia el generador del perfil XML optativo, sus pruebas y la documentación. La carpeta data activa, el motor, los mapas, el README y la base de datos quedan intactos.

## Balance de los 1,219 Lua originales

| Estado | R5 | R6 |
|---|---:|---:|
| Adaptados en el perfil | 932 | 932 |
| Cobertura nativa | 176 | 177 |
| Compartidos | 61 | 61 |
| En reserva | 40 | 40 |
| Parciales | 4 | 3 |
| Sin código | 6 | 6 |

El cambio de categoría corresponde a ventanas. Las mejoras de POI y Paradox afectan a registros ya existentes. Se cotejaron las 40 reservas con los XML y el índice del mapa. En 23 archivos falta el objeto con el UID o AID del registro. Otros 13 carecen de registro XML y cuatro son variantes de NPC sin asignación. El recuento de archivos se distingue del de eventos, ya que una fuente puede definir varios.

## Ruta pendiente de validación nativa

Las coordenadas se expresan como x/y/z. Las casillas de juego permanecen abiertas. Los controles offline cotejan los objetos con el OTBM empaquetado y ejecutan los callbacks con dobles de Lua.

| Juego | Mecanismo | Origen | Resultado esperado |
|---|---|---|---|
| ☐ | Royal Mailbox, AID 100 | 32448/31965/10 | El buzón está en 32448/31964/10. Denegar uso y paso sin las dos marcas, incluso con storage 100 positivo. |
| ☐ | Royal Mailbox, sin AID | 32535/31970/7 | Exigir ambas marcas para llegar a 32535/31969/7. |
| ☐ | Formorgar Mines, 7049 | 32148/31122/11 | Buzón 3508 en 32147/31122/11. Verificar uso y paso con y sin las dos marcas. |
| ☐ | Campamento bárbaro, 7040 | 32101/31264/7 | Buzón 3508 en 32101/31263/7. Verificar uso y paso con y sin las dos marcas. |
| ☐ | Talahu, 5122 | 31921/32652/8 | Buzón 3508 en 31921/32651/8. Verificar uso y paso con y sin las dos marcas. |
| ☐ | Koshei, AID 36205 | 33269/32446/12 | La puerta 5131 pasa a 5132 con la marca positiva del amuleto. Un segundo jugador sin marca debe regresar al intentar cruzarla abierta. |
| ☐ | AID 100, pareja adicional | 32084/32776/11 | Abrir 5745 sin progreso. Cerrar 5746 después de salir el último ocupante. |
| ☐ | POI, UID 51886 | 32906/32287/12 | Crear escalera en 32854/32321/11. Al salir el último ocupante retirar solo la pieza creada. |
| ☐ | POI, UID 14551 | 32826/32273/12 | Con 45114 sin iniciar, producir seis efectos de 32826/32274/12 a 32826/32279/12 una sola vez. |
| ☐ | POI, AID 16772 | 32767/32358/15 | Viajar a 32754/32365/15. |
| ☐ | POI, AID 16773 | 32749/32382/15 | Viajar a 32725/32381/15. |
| ☐ | POI, AID 16774 | 32741/32382/15 | Viajar a 32827/32241/12. |
| ☐ | Paradox, UID 11001 | 32497/31887/7 | Entregar una sola llave con AID 3899. Sin capacidad, conservar el derecho a reintentar. |
| ☐ | Paradox, AID 11003 | 32481/31904/5 | Crear caja en 32479/31900/5 y girar la palanca antes de marcar 10008. Con destino ocupado, conservar el intento. |
| ☐ | Paradox, AID 11004 de movimiento | 32476/31900/5 | Colocar y retirar la caja. La escalera en 32478/31904/5 debe respetar cualquier pieza ajena. La palanca del piso 4 comparte AID y usa otro evento. |

**Puertas.** R6 completa el vínculo de Koshei pendiente en R5. El OTBM contiene la puerta con AID 36205 y el script de puertas de Giorox comprueba ese storage. La prueba enlaza el fallo de consumo, el uso correcto sobre restos 7538 y la entrada, sin simular la muerte del jefe. No se añade otro spawn. Las [114 ubicaciones](REVISION-R6.md#puertas) se seleccionan por posición, tipo y AID, excluyendo UID y otros registros explícitos. Quedan 78 puertas con AID 100 de paso libre y 16 con progreso estrictamente positivo. Las pruebas conservan los controles de Postman M05, M08 y M09 en sus ubicaciones.

**Buzones.** La prueba nativa de la versión b16d029 detectó que un personaje sin rango entraba en 32448/31965/10. El OTBM contiene 17 puertas de misión adyacentes a 16 buzones 3501. Se añaden únicamente las tres parejas de puerta y buzón 3508 de la tabla, cotejadas con [Royal Mailbox en TibiaWiki](https://www.tibiawiki.com.br/wiki/Royal_Mailbox) y el OTBM. En total, 17 puertas postales tienen AID 100 y tres carecen de AID. Las 20 exigen Archpostman. La columna de requisito identifica cada buzón. Kevin concede Rank 5 y Door 1 al ascender tras la misión 10. Solo se leen las claves declaradas en Storage.Quest.U7_24.ThePostmanMissions. Sin ambas claves, el perfil XML bloquea el uso y el paso. Falta repetir la validación nativa con la corrección.

**Ventanas.** Las 60 transformaciones de Giorox coinciden con las nativas. Se comprobaron el uso en casa propia, casa ajena, fuera de casa y el permiso de GM. El ServerID 5305 devuelve false en el original. Su ClientID 5304 es una barandilla.

**Alimentos.** Los cuatro usos adicionales dan 84 s para 3215, 24 s para 130, 96 s para 5678 y 180 s para 904. Se admite llegar a 1200 s según el Lua de origen y se evita alimentar si falla el consumo. La vela transforma 6279 en 6278. Los 77 registros de TFS mantienen su límite nativo y sus tiempos, incluidos los seis helados de 24 s que el original valoraba en cero. Se excluye la armadura 8040.

**Comandos.** Se probó el registro y la alternancia de /cliport con acceso de personal y nivel de cuenta 6. /squelch queda pendiente. Game::playerSpeakTo entrega el mensaje privado antes de llamar a onCreatureSay. Un filtro Lua posterior no puede impedir la entrega.

## Evidencia que falta

- **POI.** Falta la puerta AID 61133 del atajo de siete marcas. Los archivos lastdoor.lua y poilast.lua requieren ocho, incluida 10006. Solo esos archivos mencionan 10006 en el paquete Lua. Faltan el UID 5999, la casilla final y el origen del progreso adicional. Sus dos módulos de reserva rechazan la operación aun con siete tronos y dejan 83422 intacto.
- **Paradox.** El XML propone AID 9901–9904 y el Lua pide UID 5045–5048. Los cofres de 32477–32480/31900/1 están vacíos y carecen de esas etiquetas. Las placas y el Lua discrepan sobre los premios. Hace falta una correspondencia de cofre, premio y elección compartida.
- **Tiquandas Revenge y Demodras.** Las entradas UID 14505 en 32877/32583/7 y 14506 en 32769/32290/10 existen. Ninguna de las 30 tareas concede los permisos. Los AID antiguos 16335 y 16345 faltan y sus condiciones 16693 y 16730 no acreditan permisos modernos. Se conservan los rechazos y se prueba el consumo único con un permiso simulado.
- **Yalahar.** Palimuth y Azerus escriben tanto 102500 como 58266. El Lua de la puerta pide la primera marca. Falta la puerta con AID 58266.

## Reproducción offline

Usar Python con Lupa 2.9 desde la raíz y una carpeta de salida nueva. La segunda orden ejecuta los controles y regenera el checklist.

~~~powershell
python migration/angelion.py --target data --output out/r6
python migration/checklist.py out/r6
python -m unittest discover -s migration -p 'test_*.py'
git diff --check
~~~

Para repetir los controles sin escribir documentación, ejecutar `python migration/check_angelion.py out/r6`. Las pruebas usan Lua 5.5 y dobles de la API. El arranque nativo, las rutas físicas completas y la persistencia tras reconexión quedan para la revisión independiente.

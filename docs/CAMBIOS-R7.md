# R7 · POI, Inquisition y Paradox en Angelion 8.60

[60 orígenes y destinos](RUTAS-R7.md) · [Checklist](CHECKLIST-1.8.md) · [UID y AID](CHECK-UID-AID.md) · [Reservas de R6](REVISION-R6.md)

Base 7c6b9fe28259f59484f13f27c64c2244fed9f24c. El generador optativo traduce ocho fuentes de movimiento de Giorox, mantiene los registros de origen y comprueba 115 casillas del OTBM empaquetado. Las 42 rutas corresponden a 60 posiciones porque hay registros con varias entradas. Se conservan los 40 archivos en reserva y los tres parciales. Las correcciones pertenecen a fuentes que ya tenían algún registro.

## Cobertura offline

| Área | Registros | Orígenes | Comprobación |
|---|---:|---:|---|
| Inquisition | 22 | 37 | Seis portales temporales, cinco accesos por progreso, 16 retornos con AID 3000 y diez pasos de sala |
| Pits of Inferno | 19 | 19 | Catorce destinos del laberinto, tres cambios de piso y las dos direcciones del muro |
| Paradox | 1 | 4 | Cuatro casillas de salida con AID 13004 |

**Inquisition.** Los destinos, umbrales y textos proceden de movements/scripts/inq.lua. El storage 56123 solo aumenta después de confirmar la llegada. El XML registra los eventos y creaturescripts/scripts/Inquisition.lua define la duración de 120 segundos y las coordenadas de aparición. Los siete jefes se cotejan con spawn.xml. La prueba ejecuta el registro al entrar, muertes válidas, invocaciones, otra planta, distancia, fallo de creación, repetición y los dos órdenes de muerte de Latrivan y Golgordan. La caducidad comprueba el identificador de la instancia antes de retirar el portal.

El ServerID 9773 de Giorox corresponde al ClientID 8859, llamado ghost charm en el catálogo de destino. Solo las instancias creadas por la misión reciben el nombre original magic forcefield. El AID 1001 se comparte con 350 objetos del índice. Una coincidencia fuera del punto del jefe se descarta. La prueba de UID 6076 comprueba que activa 6079 para la puerta y conserva intacta la elección de los nueve cofres.

**POI.** Los scripts de pitsofinferno incluyen teleports.lua, tpmiddle1 a tpmiddle3 y MagicWallEntrance/Exit. Se comprueba el Holy Tible 1970 de origen, 2836 en TFS, sin consumirlo. Si el traslado falla se intenta volver a la posición anterior.

**Paradox.** Las palancas solo retiran escaleras identificadas por el mecanismo. La secuencia de seis interruptores del nivel 2 y los alimentos de los niveles 4 y 5 proceden de paradox_actions. Se prueban secuencias incompletas, objetos tapados o etiquetados, fallos de transformación y consumo, reposición de unidades, ocupación y caducidad. El nivel 5 distingue ciclos sucesivos de 45 segundos. La placa de caja del piso 5 y la palanca del piso 4 comparten AID 11004 en eventos distintos.

## Casos en reserva

| Registro | Evidencia pendiente |
|---|---|
| POI · AID 28821, 28822, 28826 | XML y Lua indican los destinos 32858/32304/9, 32851/32323/9 y 32861/32301/9. Faltan los tres orígenes en el índice. Los módulos archivados rechazan la llamada. |
| POI · UID 10560 | actions.xml lo menciona. Falta el UID en el mapa y no hay rama en poirewards.lua. Los nueve UID con recompensa conservan sus reglas. |
| POI · AID 61133 | Falta la puerta del atajo de siete marcas. |
| POI · UID 5999 y poilast.lua | Faltan el registro, la puerta y la casilla final. Ninguna fuente adicional concede 10006. Los siete tronos no autorizan escribir 83422. |
| Infernatil · UID 56330 y 56331 | La posición 32915/32215/15 corresponde a 10286. Falta la segunda palanca en 32908/32207/15. |
| Paradox · AID 9901–9904 y UID 5045–5048 | Los cuatro cofres en 32477–32480/31900/1 están vacíos y sin etiquetas. El contenido indicado por las placas discrepa del Lua. Se necesita una relación inequívoca entre cofre, premio y elección 9000. |

## Controles nativos pendientes

- [ ] En el perfil XML, recorrer las [60 posiciones](RUTAS-R7.md). Revisar especialmente 33123/31692/11, donde hay dos objetos 1949 superpuestos, uno con destino propio. Comprobar la prioridad del motor.
- [ ] Inquisition. Comprobar aparición, paso, texto y desaparición de 8859, segundo jugador, gemelos y reconexión. Verificar el retorno ante requisito insuficiente.
- [ ] Accionar UID 6076 en 33104/31724/11 y pasar AID 6079 en 32320/32258/9. Comprobar la elección única entre UID 1300–1308.
- [ ] POI. Cruzar 32791/32330/10 con y sin el libro y regresar por 32791/32328/10. Revisar llegada bloqueada y los tres UID 10251–10253.
- [ ] Paradox. Probar AID 11002 en 32479/31905/6, 11004 en 32479/31905/4 y 11005 en 32478/31904/3. Repetir con un segundo jugador, una pila de alimentos y una escalera ajena. Verificar el reintento si el motor impide devolver un alimento al suelo.
- [ ] Confirmar arranque independiente de Crystal y del perfil XML. El cambio se limita al generador, las pruebas y la documentación. Las rutas adicionales se cargan únicamente al generar el perfil. Se mantiene la separación de los NPC de Crystal, Postman y las salas de Paw and Fur.

## Reproducción

Desde la raíz, con Python y Lupa 2.9, elegir una salida nueva. El segundo comando ejecuta las pruebas Lua 5.5 y regenera los documentos. Para ejecutar solo los controles sobre esa salida, usar `python migration/check_angelion.py out/r7`.

~~~powershell
python migration/angelion.py --target data --output out/r7
python migration/checklist.py out/r7
python -m unittest discover -s migration -p 'test_*.py'
git diff --check
~~~

La verificación offline usa dobles de TFS y datos de los artefactos originales. La generación conserva la atribución de Giorox y la adaptación para Mateuzkl. Las pruebas y los archivos de reserva permanecen fuera del directorio data generado.

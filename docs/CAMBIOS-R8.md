# R8 · Brotherhood of Bones y Nightmare Knights

Base `26c2b948326681246bb5732fec92d03d851f661d` de Angelion 8.60 para TFS 1.8. Solo perfil XML optativo. La validación en partida está pendiente.

## Qué cambia

En la base, cazar un Troll Champion podía abrir la puerta de Nightmare y un Troll Legionnaire la de Brotherhood. Los Lua de Giorox usaban las mismas claves para dos fines. El problema alcanza también la afiliación y los documentos.

| Claves numéricas originales | Uso en las órdenes | Contadores de AngelionHunt |
|---|---|---|
| 15001–15002 | Afiliación | Frost Troll, Furious Troll |
| 15003–15004 | Rango | Island Troll, Swamp Troll |
| 15005–15006 | Acceso | Troll Champion, Troll Legionnaire |
| 15009–15010 | Documento de seguidor | Goblin Leader, Goblin Scavenger |
| 15011–15012 | Documentos de oficial y líder | Rotworm, Carrion Worm |

R8 guarda por personaje en `player:kv():scoped("angelion-orders")` el rango con las claves de texto `15003` o `15004` y los canjes con `15009` a `15012`. El rango determina afiliación y acceso. Dos rangos simultáneos o un valor inválido bloquean el avance y la entrada. Los contadores de caza no se leen ni se sobrescriben desde las órdenes.

**Antes de usar el perfil con personajes XML antiguos**, revisar por personaje la afiliación, rango, escudo y canjes con registros independientes de entregas o respaldos de procedencia conocida. Un valor positivo aislado no acredita una orden. Sin esa evidencia, dejar el caso pendiente. R8 no importa los números ambiguos. Un personaje con progreso previo podría perder acceso o repetir un premio si se habilita sin reconciliarlo.

## Fuentes y límites

- En `artifacts/datapack-original.zip` de Giorox, los XML de The Bone Master y The Dream Master seleccionan `data/npc/scripts/bone.lua` y `dream.lua`. De ahí salen rangos, costes, escudos y permisos. `artifacts/spawn.xml` fija los puntos iniciales. El OTBM confirma ambos suelos, dos puertas, seis palancas y seis braseros.
- `data/actions/actions.xml`, `data/actions/scripts/doc.lua` y `out.lua` fijan palancas, destinos, documentos y umbrales. Se cotejaron con `data/XML/outfits.xml` y los tipos de Mateuzkl en `data/items/items.xml`. Los selectores son AID de palanca y tipos de documento. No se añadió ningún UID, movimiento ni permiso de mapa.
- Los archivos alternativos `The Bone Master.lua` y `The Dream Master.lua` siguen sin XML activo. La clasificación histórica de R6 conserva 40 reservas y 3 parciales. R8 corrige rutas ya registradas. Los NPC Crystal en `data/npc/crystalserver/quests/` tienen su propia progresión y entrega de documentos. No cargar ambos perfiles a la vez ni trasladar sus premios a XML.
- El generador usa `migration/orders.py`, `migration/lua/order_master.lua` y `migration/lua/orders.lua`. Frente a la base solo varían seis archivos de salida bajo `data/` del perfil generado. Son `npc/scripts/angelion/{bone,dream}.lua` y `angelion/{orders.lua,Use/doc.lua,items_extra.lua,quest_doors.lua}`. El árbol activo, motor, mapas y módulos de caza quedan intactos.

## Lista de revisión nativa pendiente

Coordenadas x/y/z de inicio y ClientID de TFS 1.8. Las puertas cambian de 5113 a 5114.

| Juego | Maestro | Inicio | Puerta | Rangos por orden | Escudo en rango 3 |
|---|---|---|---|---|---|
| ☐ | The Bone Master | 32793/32225/14 | AID 15006 · 32787/32227/14 | Maggot → Hyaena → Death Dealer → Dread Lord | Necromancer 6432 |
| ☐ | The Dream Master | 32844/32228/14 | AID 15005 · 32839/32226/14 | Novice → Initiate → Dreamer → Lord Protector | Nightmare 6390 |

- [ ] En XML, usar dos personajes sin rango. Tras `hi → join → yes → yes → rank`, comprobar rango 1 y rechazo de la orden contraria. Intercalar otro jugador, cancelar con `no`, despedirse y probar un `yes` suelto tras volver.
- [ ] Repetir `advancement → yes` en cada rango. Comprobar descuentos de 500, 1000 y 1500 demonic essences (6499), 3000 en total. Con 499 al inicio o si falla la entrega del escudo en el segundo ascenso, conservar objetos y rango. Reintentar, verificar un escudo y repetir `yes` sin nuevo cobro.
- [ ] Comprobar uso y paso por puerta abierta en rangos 0–3, con contadores de caza positivos y con rango 4 de la orden contraria. Denegar en todos. Permitir rango 4 propio incluso sin bajas. Guardar y reconectar para verificar permiso y rango.

| Juego | AID | Palanca 2772 ↔ 2773 | Brasero 2110 | Documento | Rango de uso |
|---|---:|---|---|---|---:|
| ☐ | 15051 | 32784/32230/14 | 32784/32229/14 | 768 · seguidor | 1 |
| ☐ | 15052 | 32781/32225/14 | 32782/32225/14 | 769 · oficial | 2 |
| ☐ | 15053 | 32785/32222/14 | 32785/32223/14 | 770 · líder | 3 |
| ☐ | 15061 | 32836/32229/14 | 32836/32228/14 | 768 · seguidor | 1 |
| ☐ | 15062 | 32833/32224/14 | 32834/32224/14 | 769 · oficial | 2 |
| ☐ | 15063 | 32837/32221/14 | 32837/32222/14 | 770 · líder | 3 |

- [ ] Dejar dos diamantes pequeños (3028) sobre el brasero. Consumir uno y crear un solo documento ahí. El retorno de palanca no cobra. Sin diamante o con un objeto incorrecto, no transformar ni entregar.
- [ ] Usar desde inventario propio. Verificar los mínimos de la tabla por separado del acceso físico de rango 4. Rechazar sin afiliación, por debajo del rango y desde el suelo. Probar repetición tras reconexión. Verificar outfit base y addons 1 y 2 de Brotherhood (278/279) o Nightmare (268/269) sin modificar las bajas.
- [ ] Confirmar por separado que Crystal conserva sus NPC y recompensas sin cargar los diálogos ni los registros XML.

## Reproducción offline

Con las dependencias del generador y una carpeta de salida nueva, desde la raíz del repositorio:

```sh
python migration/angelion.py --target data --output out/verify-r8
python migration/check_angelion.py out/verify-r8
python -m unittest discover -s migration -p "test_*.py"
```

- [x] Dos generaciones idénticas por contenido en los 1468 archivos. Cuatro pruebas unitarias y regresión de los 493 registros generados.
- [x] `migration/check_orders.lua` ejecuta los callbacks generados con dobles de Lua. Cubre 13 contadores de tres cacerías, confirmaciones, pagos, puertas, documentos y fallos de creación, transformación y consumo.
- [x] `migration/check_r4.py` reutiliza la lectura del mapa para cotejar las 16 posiciones con `orders.check_map`. Para actualizar la lista general, ejecutar `python migration/checklist.py out/verify-r8`.

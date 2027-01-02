<div align="center">

<img src="docs/assets/angelion-banner.svg" alt="Angelion Global Server — TFS 1.8 / Tibia 8.60" width="100%">

**Una experiencia clásica, reconstruida para TFS 1.8.**

`Tibia 8.60` · `TFS 1.8` · `Windows / Linux` · `QA activa`

[Introducción](#-sobre-angelion) · [Instalación](#-puesta-en-marcha) · [Estado](#-estado-de-la-migración) · [Documentación](#-documentación)

</div>

---

## 🛡️ Sobre Angelion

**Angelion Global Server** es una adaptación del mapa y datapack original de Giorox al motor TFS 1.8 de Mateuz. El objetivo es conservar la experiencia clásica de Tibia 8.60: sus ciudades, misiones, criaturas, economía y progresión, combinándola con un entorno de desarrollo organizado y pruebas reproducibles.

Este repositorio reúne las fuentes del motor, los datos del juego y las herramientas de migración en un solo lugar. **Es un proyecto independiente de Angelion OTZ.**

> [!IMPORTANT]
> El servidor se encuentra en fase de migración y validación. Los casos aprobados en QA no equivalen a una versión de producción ni a que todas las misiones estén completas.

## 🌍 El mundo

| Elemento | Base original convertida |
| :--- | ---: |
| Casillas del mapa | 9,493,855 |
| Casas | 1,021 |
| Ciudades registradas | 16 |
| Colocaciones de criaturas | 40,014 |
| Colocaciones de NPC | 596 |

Cifras de la [auditoría de conversión inicial](docs/ESTADO.md). El mapa convertido conserva sus referencias, spawns y datos de casas; cada interacción jugable necesita validación independiente.

## ⚔️ Estado de la migración

**Última actualización: 2 de enero de 2027**

| Área | Estado de QA |
| :--- | :--- |
| Arranque, login y reconexión | ✅ Verificado en entorno aislado |
| Rookgaard → Isla del Destino → Thais | ✅ Recorrido continuo de prueba con personaje QA |
| NPC, tiendas, banco y promoción | ✅ Casos específicos verificados |
| Ron clásico | ✅ Restaurada la embriaguez de 60 segundos al beber ron. Prueba nativa comparativa con el frasco original preparado: consumo, frasco vacío, efecto y persistencia al reiniciar y reconectar. Se conservaron las pruebas de la destilería; no se certifica la adquisición natural ni la expiración completa. |
| Trasvase de agua clásico | 🟢 Un personaje de diagnóstico utilizó un vial vacío sobre una botella con agua preparada. El vial quedó lleno, la botella vacía y ambos recipientes se conservaron al guardar, reiniciar y reconectar. Adquisición natural y sentido inverso no incluidos; sin incremento de contadores históricos. |
| Mastermind Potion | ✅ Restauradas las restricciones de vocación y los efectos clásicos de +3 magia y -10 shielding. En una comparación nativa con personajes de diagnóstico se comprobó el consumo correcto, el rechazo por vocación y la conservación del efecto e inventario tras reiniciar y reconectar. La adquisición natural y la expiración completa siguen pendientes. |
| Berserk y Bullseye Potion | 🟢 Dos personajes de diagnóstico de nivel 30, Knight y Paladin, usaron una poción preparada cada uno: +5 en habilidades cuerpo a cuerpo o distancia, respectivamente, y -10 shielding. Se conservó una poción restante y el efecto con su temporizador tras reiniciar y reconectar. Adquisición natural, combate y expiración completa pendientes; sin incremento de los contadores históricos. |
| Luz clásica: Utevo Lux | ✅ Restaurada la persistencia del efecto de iluminación. En un diagnóstico nativo se comprobaron el coste de 20 de maná, la iluminación y conservación del tiempo restante tras guardar, reiniciar y reconectar. También aprobaron las regresiones de Berserk y Bullseye y cinco pruebas del motor; expiración completa y representación gráfica del cliente pendientes. |
| Panda Teddy y Santa Doll | 🟢 Dos figuras clásicas preparadas en mochila emitieron sus mensajes originales antes y después de reiniciar y reconectar. Ambos objetos y su estado se conservaron; sin adquisición natural, sin validar todas las variantes de mensaje y sin incremento de contadores históricos. |
| Depósito público de Thais | ✅ Un personaje de diagnóstico guardó una cuerda en su caja, salió, reinició y volvió para recuperarla. Se verificaron 24 movimientos normales, apertura real del depósito, restauración de la baldosa y la misma cuerda guardada sin duplicados. No certifica toda la interfaz clásica. |
| Captain Max: pasaje a Yalahar | ✅ Confirmación explícita de las 400 monedas restaurada. Comprobaciones en los dos muelles con una cuenta premium de diagnóstico y fondos preparados: cancelación sin cobro, viaje válido, guardado del destino y reconexión. No incluye el viaje a Calassa ni certifica la misión de Explorer Society. |
| Correo clásico de Thais | ✅ En diez pasos normales, un personaje de diagnóstico escribió y depositó una carta en el buzón público. La carta sellada llegó al destinatario desconectado; texto e inventarios se conservaron al reiniciar y reconectar. No incluye compra del material ni la misión de Postman. |
| Queen Eloise: promoción clásica | ✅ Confirmación de las 20.000 monedas corregida y comprobada en Carlin: rechazo de respuesta ambigua y cancelación sin cobro ni cambio de vocación; promoción válida, guardado y reconexión. Prueba local con nivel, premium y fondos preparados; no incluye promoción épica. |
| King Tibianus: promoción clásica | ✅ Se exige la aceptación explícita de las 20.000 monedas; cancelar o responder ambiguamente no cobra ni cambia la vocación. Prueba nativa local con nivel, premium y fondos preparados; promoción válida y persistente. Otras autoridades y promoción épica no se incluyen en esta comprobación. |
| Tutorial de Zirella (mundo actualizado, backend XML) | 🟡 Recorrido desde la playa de nivel 1 comprobado en el perfil previo (84 pasos). La reparación del diálogo se verificó por separado, con cinco movimientos reales de acceso, etapas 1–6, instrucciones y repetición completas, y guardado al cerrar sesión. Restaurados los dos árboles que faltaban y el enlace físico del carrito, sin alterar el resto del mapa. Tramo local del encargo de leña comprobado con dos personajes nuevos de nivel 1: diálogo hasta la etapa 6, rama obtenida del árbol y 11 arrastres reales hasta el carrito. Se rechazaron intentos duplicados, de uso incorrecto y de mover la rama ajena. La entrega avanzó a la etapa 7; al reconectar, la confirmación entregó 50 XP una sola vez y quedó guardada la etapa 8 tras reiniciar. El tramo local continuo con un personaje nuevo también comprobó el acceso y cierre de la casa, la pala y la cuerda entregadas una sola vez, la excavación, el descenso y la salida con la cuerda. Se rechazó el acceso prematuro; las dos herramientas, los 50 XP y la etapa 8 se conservaron al reiniciar y reconectar. Pendientes el recorrido continuo desde la playa y Santiago y la comprobación del tutorial completo; esta prueba no incrementa los contadores históricos. |
| Tutorial de Carlos (mundo actualizado, backend XML) | 🟡 Tramo local continuo verificado con un mismo personaje nuevo de nivel 1, desde Zirella hasta el templo de Rookgaard: encargo de leña, 50 XP, entrega y uso de las herramientas, salida de la cueva, vestidor de Carlos, cacería real de un conejo, venta de carne por dos monedas y cruce del puente. Se comprobó el rechazo sin comida y el retorno bloqueado al terminar el tutorial. Registrados 162 movimientos reales (71 de recorrido, 30 de cacería y regreso y 61 hasta el templo) y 11 arrastres de la rama. Las dos misiones, la apariencia, las herramientas, los 50 XP y las dos monedas se conservaron al reiniciar y reconectar, sin recompensas duplicadas. Pendientes el recorrido continuo desde la playa, Santiago y la comprobación del tutorial completo; esta prueba no incrementa los contadores históricos. |
| Blessed Stake y What a Foolish Quest | 🟡 Tramos y recompensas verificados |
| The Postman Missions | 🟡 Misiones 1–10 verificadas por tramos; recorrido único y validación completa de beneficios pendientes |
| Beneficios de The Postman Missions | ✅ Precios clásicos y casos específicos de acceso comprobados |
| The Thieves Guild | 🟡 Misiones 1–8, recompensa final y acceso a Black Bert verificados por tramos en el perfil opcional Crystal. En TFS predeterminado se restauraron ingreso, misiones 1–3: colmillos, jarrón de Sarina (ganzúa de 50 GP, ambas enredaderas y cofre con azar natural) e invitación de Oswald (1,000 GP). Se comprobaron los diálogos originales, compra y entrega confirmadas, entrega única y persistencia. En Oswald aprobaron pago en efectivo, mixto, banco y cambio de moneda, así como rechazo por fondos insuficientes o falta de capacidad; el cambio se prepara dentro del inventario. Pruebas por etapas independientes con objetos, fondos y progreso preparados; adquisición natural y viaje continuo pendientes. También se restauraron el encargo de Dorian para la misión 4 y las referencias de Snake Eye y Ahmet: diálogos originales, acceso por escalera/rampa y persistencia; el comercio normal de Ahmet se conserva. La cacería del nómada y las etapas posteriores de la misión 4, así como la misión 5 en TFS, siguen pendientes. En la misión 6 se restauraron los diálogos de Herbert, Carina y Chantalle: carta por 1,000 GP, intercambio del collar por carta y 5,000 GP, y llave por collar. Los tres recorridos se verificaron por etapas independientes en TFS, con guardado tras reconectar, sin confundir los comercios normales y sin cobros o entregas duplicadas. También se comprobó la entrada física a la sala con la llave, adquisición única del pez, salida y guardado tras reiniciar: se recorrieron las puertas normales y la escalera original; se rechazó el acceso en la etapa incorrecta. La entrega independiente del pez a Dorian también fue restaurada y comprobada: consume un pez, termina la etapa, habilita el estado de la misión 7 sin recompensa adicional, rechaza la repetición y conserva el progreso al reconectar. También se restauró el encargo original de Dorian para iniciar la misión 7, con los diálogos de cooperación con los guardias de Venore; se comprobó por etapa independiente, sin cambiar los premios ni progresar fuera de la etapa correcta. La adquisición natural de los requisitos anteriores, el recorrido continuo y la carta y entrega de la misión 7 y la misión 8 siguen pendientes; sin incremento de contadores históricos. |
| Paw and Fur (tareas originales de Angelion) | 🟡 Ingreso, recompensas de las 30 tareas y acceso/combate/salida de 12 salas de jefe comprobados por tramos; rutas completas de cacería, botín y variantes pendientes |
| Grizzly Adams: recompensas | ✅ Pago clásico y cambio de denominaciones, conservación de la tarea si falta capacidad y rechazo de reporte prematuro comprobados en QA; cacerías naturales pendientes |
| Demodras y Tiquandas Revenge | 🟡 Acceso, rechazo sin permiso, aparición, salida y rechazo de reutilización comprobados con progreso de prueba; desbloqueo natural y combate pendientes |
| Lugri, Budrik y Raymond Striker | 🟡 Inicio de misión, primera muerte y contador persistente comprobados en juego; finalización por cacería completa y misiones simultáneas pendientes |
| Inquisition, Pits of Inferno y Paradox (R7) | 🟡 60 accesos, seis portales, nueve recompensas excluyentes y mecanismos comprobados por tramos; recorrido natural completo y variantes pendientes |
| Inquisition: muros protectores | 🟢 Las cuatro palancas y 44 celdas comprobadas: restauran la protección contra proyectiles sin permitir el paso a través del muro |
| Pits of Inferno: premios | 🟡 Nueve recompensas originales comprobadas, tres armas mutuamente excluyentes, Soft Boots y recompensas compuestas con persistencia; recorrido completo pendiente |
| Pits of Inferno: mecanismos | 🟡 Cuatro paredes, dos piedras, dos puentes y estalagmita comprobados: apertura, cierre manual o remoto, paso seguro y restauración; recorrido completo pendiente |
| Dragonlord: ofrenda | 🟢 Consumo de la ofrenda, destino correcto y retorno sin ella comprobados por separado |
| Winter Rope | 🟢 Ambos estados de la palanca, traslado original, rechazo con destino ocupado y persistencia comprobados |
| Pits of Inferno: teletransportes | 🟢 Tres accesos adicionales comprobados por tramos, con llegada y posición guardadas |
| Pits of Inferno — espejo oculto de Bazir | 🟢 Dos personajes apartaron el tapiz original, utilizaron el espejo y llegaron al destino correcto en cuatro interacciones reales. El tapiz volvió a cubrir el espejo en ambos casos y las posiciones se conservaron tras reconectar y reiniciar dos veces el servidor de pruebas. |
| Pits of Inferno: franjas de fuego | 🟡 Las 44 casillas recorridas con la vocación correcta, daño original y guardado; cuatro advertencias ordinarias y cuatro penalizaciones letales por vocación verificadas por muestra; restantes variantes pendientes |
| Inquisition: continuación hasta Kulag | 🟢 Desde la posición de superficie registrada tras Walter, un nuevo personaje de diagnóstico con la etapa 6 preparada caminó hasta Kulag en 115 movimientos normales. Avance a etapa 8, reconexión y rechazo de repetir el diálogo comprobados; inventario y progreso se conservaron. No representa la misión completa ni el mismo personaje del tramo anterior. |
| Inquisition: tramo local de Grof | 🟢 Un nuevo personaje de diagnóstico con la etapa 16 preparada recorrió diez movimientos normales por la ciudad hasta Grof. Se comprobó el avance a etapa 18, guardado, reconexión y rechazo de repetir el diálogo. No representa una continuación desde Tim con el mismo personaje ni toda la misión. |
| Inquisition: Henricus y guardias | 🟡 Afiliación, investigación de cinco guardias, reporte y entrega segura de agua bendita comprobados por tramos. Recorrido continuo de superficie a Henricus, afiliación nueva y primera investigación con Walter, regreso a superficie y persistencia al reconectar comprobados con el mismo Scout. Guía física, segunda repetición de la investigación (interrumpida al caminar), recorrido completo y acceso a Shadow Nexus pendientes. |
| Pumin: cuatro burócratas | ✅ Los cuatro formularios y la autorización final comprobados mediante diez diálogos por segmentos |
| Brotherhood of Bones y Nightmare Knights (R8) | 🟡 Afiliación, cuatro rangos, escudos, puertas, seis palancas y documentos/outfits verificados por tramos; recorrido natural pendiente |
| Isla del Destino: armas de caballero | ✅ Tres elecciones excluyentes, rechazo y reintento por capacidad verificados |
| Isla del Destino: arco y flechas de paladín | 🟢 Un personaje de diagnóstico Paladín de nivel 8 recibió un arco y 100 flechas de los dos cofres originales, con 20 pasos normales de ida y vuelta en dos sesiones. Se rechazaron las recompensas repetidas antes y después de reiniciar; inventario persistente. La llegada natural a la sala y el equipo restante no están certificados. |
| Isla del Destino: vestimenta de hechicero | 🟢 Un personaje de diagnóstico Sorcerer de nivel 8 recibió el Mage Hat y la Magician's Robe de los dos cofres originales; ocho pasos ordinarios en dos sesiones. Se rechazó repetir ambos premios antes y después de reiniciar, con inventario conservado. Entrada natural a la sala y piezas restantes pendientes. |
| Isla del Destino: bastón y sombrero de druida | 🟢 Un personaje de diagnóstico Druida de nivel 8 recibió un Snakebite Rod y un Mage Hat de sus cofres originales. Veinte pasos normales en dos sesiones, rechazo de ambos premios repetidos antes y después de reiniciar, e inventario conservado. Acceso natural a la sala y equipo restante pendientes. |
| Isla del Destino: elección de vocación | 🟢 Los cuatro maestros aceptan su confirmación original y guardan la vocación elegida; se verificaron el rechazo de cambios posteriores, la cancelación y la ausencia de equipo inicial en diálogos locales de prueba. |
| Isla del Destino — ventanas | 🟢 Tres ventanas originales de los edificios públicos se abrieron y cerraron mediante seis interacciones reales. Se recuperó su estado de partida y se conservaron las posiciones y los contadores de progreso al reconectar. Acceso a ventanas de casas privadas queda fuera de esta prueba. |
| Unnatural Selection: Lazaran | 🟡 Recuperación del cráneo, once vistas y avance al completarlas comprobados por tramos. La entrega final requiere confirmación explícita: se verificó el intercambio de una olla de cerveza por el emblema tribal, la conservación de otras ollas y el premio único tras reconectar. Viaje continuo y etapas intermedias pendientes. |
| The Annihilator Quest | ✅ Desde la palanca: equipo de cuatro jugadores, combate del pasillo, cuatro opciones excluyentes, salida por el portal, reinicio y persistencia comprobados en QA; llegada natural y balance pendientes |
| Perfil optativo de migración R8 | ✅ Generación combinada, regresión Lua y casos nativos seleccionados verificados |
| Arena de Svargrond | ✅ Pagos, 30 combates, tres ascensos, 15 opciones de premio, tres trofeos, puertas y ocupación comprobados por tramos; recorrido natural y balance pendientes |
| Arena de Svargrond: confirmación de Halvar | ✅ Pago de inscripción: se exige respuesta afirmativa explícita, se conserva el precio y se evita cobrar ante una respuesta ambigua o cancelación. Comparación nativa local con nivel y fondos de prueba, sin entrada al combate. |
| Arena de Svargrond: salidas voluntarias | 🟢 Ocho salidas adicionales comprobadas tras 44 combates reales, con reinicio de progreso, liberación del adversario y guardado |
| Arena de Svargrond: accesos alternativos | 🟢 Las tres entradas originales comprobadas por tramos, con pago real, rechazo sin permiso y salida voluntaria; conexión natural pendiente |
| Yalahar: Azerus | 🟡 Ocho oleadas y temporizadores, combate final, portal, marcador de ambas facciones, tres premios y diálogos comprobados por etapas; Azerus y Palimuth aparecen y dialogan en perfil optativo; reconstrucción histórica y recorrido natural pendientes |
| Yalahar: accesos de distrito | 🟢 14 accesos y destinos originales comprobados de forma independiente, con posición conservada al guardar |
| Yalahar — accesos subterráneos | 🟢 Cuatro accesos originales comprobados en dos recorridos completos de ida y vuelta mediante caminata normal. Los dos personajes llegaron a los destinos correctos, regresaron al punto de partida y conservaron su posición tras reconectar. |
| Desert Quest (Four Vocations) | ✅ Entrada con cuatro vocaciones, cinco rechazos sin pérdida de ofrendas, dos cofres, capacidad, persistencia y salida verificados por tramos; llegada natural pendiente |
| Children of the Revolution | 🟡 Cuatro oleadas, portal, inicio, librero y confirmación real de Zalamon, cancelación y premio seguro comprobados por tramos; recorrido completo pendiente |
| Wrath of the Emperor: Zalamon | 🟡 Las dos confirmaciones originales de inicio, cancelación y respuesta ambigua comprobadas en diálogo local; intercambio de madera y tres clavos por la caja marcada, capacidad y marcas originales conservados. Recorrido completo pendiente. |
| Goroma — libro de Dragha | 🟢 Entrega del libro original comprobada mediante caminata en un tramo local, premio único y rechazo de una segunda entrega incluso después de reconectar. También se comprobó directamente la búsqueda del cuerpo original: entregó un solo libro y la segunda búsqueda no duplicó el objeto. El libro y el progreso quedaron guardados tras reiniciar y reconectar; recorrido completo de la misión pendiente. |
| Pythius the Rotten | 🟡 Apertura, entrada, rechazo por nivel/progreso/ocupación y jefe único comprobados; traslado de objetos y salida pendientes |
| Man in the Cave | 🟡 Rechazo sin jefe y acceso con jefe de prueba controlado comprobados; aparición natural pendiente |
| What a Foolish Quest: The Count y Pirate Ghost | 🟡 Ofrendas, rechazos, invocaciones, consumo y muro temporal comprobados por tramos; recorrido completo pendiente |
| Lord of the Elements | 🟠 Mecanismo pendiente de validación; disposición del mapa no transitable, reservada para revisión de mapeo |
| Banuta: atajo de The Many | ✅ Desbloqueo mediante huevo, consumo único, rechazo sin permiso y tres accesos y cuatro portales profundos comprobados por tramos |
| Koshei: páginas y reloj solar | 🟡 Tres páginas íntegras, capacidad, combinación de estatuas, apertura/repetición y reinicio comprobados por tramos; recorrido continuo pendiente |
| Zao: transportes de palanca | ✅ Cuatro traslados, plataforma vacía y ocupada comprobados con jugadores de QA; recorrido natural pendiente |
| Zao: elevador de misión | ✅ Ida y vuelta reales con el mismo personaje de QA; posición guardada |
| Zao: tomos de Cael | 🟡 Doce entregas y dos adicionales con experiencia comprobadas; cancelación segura, persistencia y comercio posterior; adquisición natural pendiente |
| Zao: muebles de Cael | ✅ Intercambios originales de linterna roja y tela roja para estatua y trono, requisitos de 11/12 tomos, confirmación, capacidad, intervalo semanal y guardado comprobados con progreso de prueba; adquisición natural pendiente |
| Farmine y Arkulius: comercio | 🟡 Menús y compras/ventas verificadas por muestra; 101 ofertas revisadas (99 activas, dos reservadas para el catálogo clásico) |
| Farmine: Swolt | ✅ Intercambio de planta de arroz madura por diez bolas de arroz, requisito original de misión, confirmación, capacidad y tienda comprobados; adquisición natural pendiente |
| Aldo | ✅ Reparación clásica de soft boots por 10.000 de oro con confirmación explícita; carga parcial, rechazo de botas llenas, tienda de seis productos y persistencia comprobadas. Adquisición y expiración completa pendientes |
| Primera varita/bastón | ✅ Entrega original con confirmación y espacio de inventario; los 13 vendedores, las cuatro vocaciones mágicas, persistencia y comercio por muestra comprobados |
| Runas de campo | ✅ Fire Field y Energy Field diferenciadas en 13 comercios; compras, lanzamiento, campos distintos, cargas, Destroy Field y guardado comprobados en entorno no-PvP. Daño, PvP y expiración completa pendientes |
| Cure Poison (exana pox) | 🟢 Una Poison Spider original aplicó veneno y causó daño real; tras derrotarla con un ataque normal, el hechizo eliminó la condición y consumió 30 de maná. Se comprobaron el regreso por el tramo original y la expiración real del enfriamiento de seis segundos. No se ha completado todavía Dwarven Armor. |
| Giant Spider: combate | 🟢 Se derrotó a la araña original con ataques normales y se comprobó el cadáver, la experiencia, una cura real del veneno y el regreso a pie con la recuperación del hechizo. La prueba no certifica el cofre, la puerta ni la misión Dwarven Armor completa. |
| Banshee Queen: addon Wizard | ✅ Ambos looks clásicos, entrega de 50 orquídeas, requisitos, rechazo de cobros repetidos y persistencia comprobados; adquisición natural pendiente |
| Lynda: addon Mage | ✅ Ambos looks clásicos, 13 materiales, entrega única y recuperación del premio anterior comprobados; Summoner y adquisición natural pendientes |
| Zoltan: sombrero Mage | ✅ Ambos looks clásicos, entrega única de Ferumbras' hat y recuperación del premio anterior comprobadas; diálogo Paradox preservado |
| Ishina, Habdel, Razan y Miraia: Oriental | ✅ Ambos addons clásicos, ambos sexos, requisitos, entrega única y progreso compartido comprobados; adquisición natural pendiente |
| Morgan, Gregor y Trisha: Knight y Warrior | ✅ Cuatro addons clásicos, ambos looks, opción de diálogo correcta, materiales originales y entrega única comprobados; adquisición natural pendiente |
| Elane: Hunter | ✅ Ambos addons clásicos, variantes por sexo, materiales originales, confirmación y venta de sniper gloves comprobadas; adquisición natural pendiente |
| Ajax y Bron: Barbarian | ✅ Ambos addons clásicos, variantes por sexo, fighting spirit auténtico, confirmación, entrega única y guardado comprobados; adquisición natural pendiente |
| Irmana: Nobleman y Noblewoman | ✅ Ambos addons clásicos, precio original sin cobros duplicados, tres intercambios de tela y venta de cuero comprobados; adquisición natural pendiente |
| Newly Wed | ✅ Caja clásica, ambos looks, entrega única, aviso original de repetición y guardado comprobados; adquisición natural pendiente |
| Encantamiento de flechas | ✅ Cuatro variantes clásicas, cantidad conservada, rechazo de objetos incorrectos y guardado comprobados; obtención natural de gemas pendiente |
| Encantamiento de Spike Sword | ✅ Las cuatro variantes (fuego, hielo, tierra y energía) reciben 1.000 cargas al encantar; consumo de una gema, rechazo de usos inválidos y repetidos, ataque elemental y conservación de cargas tras reconectar comprobados. Destino de retorno a la espada original configurado; combate y agotamiento real de las cargas pendientes |
| Comidas especiales: Rotworm Stew y Hydra Salad | ✅ Curación y consumo de guiso, eliminación de embriaguez con ensalada, mensajes clásicos y guardado comprobados; otras condiciones y obtención natural pendientes |
| Comidas especiales: Veggie Casserole | 🟢 Consumo, +50% en club/sword/axe y duración de una hora conservada tras reconectar; expiración completa y adquisición natural pendientes |
| Comidas especiales: Blessed Steak | 🟢 Recuperación de 375 puntos de maná (120 a 495), consumo de una unidad y conservación al reconectar comprobados en prueba local. |
| Removedor de óxido: heavily rusted shield | 🟢 Recuperada la categoría clásica: el escudo puede romperse o revelar uno de seis escudos originales, consumiendo un removedor. Uso inválido sin consumo, brass shield obtenido en una prueba real y guardado al reconectar comprobados; distribución estadística y obtención natural pendientes. |
| Hucha (piggy bank) | 🟢 Si no hay capacidad para recibir la moneda, la hucha queda intacta y no deja el premio en el suelo. Con capacidad, se comprobó una moneda de oro, la rotura de la hucha y el guardado al reconectar; se mantienen los resultados clásicos de oro o platino. Distribución estadística y adquisición natural no comprobadas. |
| Calabaza de Halloween | 🟢 El cuchillo talla una calabaza individual; el candil requiere una vela encendida y la consume. Rechazo de usos inválidos, conservación de otras calabazas y persistencia tras reconectar comprobados en QA; adquisición natural pendiente. |
| Recolección de arándanos | 🟢 Dos arbustos originales entregaron tres frutos cada uno; repetir la acción antes de regenerarse no dio frutos adicionales. Ambos recuperaron su cosecha tras cinco minutos reales y se comprobó una segunda recolección. Los nueve frutos recogidos se conservaron al reconectar. |
| Guadaña y trigo clásico | 🟢 Cosecha de una planta original, entrega de un manojo en el suelo, rechazo de un segundo corte inmediato, recogida normal y conservación del trigo y la herramienta al guardar, reiniciar y reconectar; ciclo completo de crecimiento pendiente. |
| Molino y harina clásicos | 🟢 Conversión de un manojo de trigo preparado en harina usando el molino original, con 48 pasos normales de ida y vuelta. La harina se conservó al guardar, reiniciar y reconectar; el intento de reutilizarla no produjo cambios. Adquisición natural del trigo y cadena completa de pan pendientes. |
| Masa de pan clásica | 🟢 Con una unidad de harina y un recipiente de agua preparados, se obtuvo una masa y el recipiente quedó vacío. La harina sobre recipiente vacío y el uso posterior de la masa no produjeron cambios. Inventario y personaje idénticos tras guardar, reiniciar y reconectar; la cosecha y el llenado natural se han verificado por separado, pero la cadena continua completa sigue pendiente. |
| Llenado de agua en pozo original | 🟢 Con un vial vacío preparado, el uso sobre una mochila vacía no lo alteró. Se caminó hasta el pozo original y se llenó con agua directamente de la fuente; repetir conservó un solo vial lleno. Regreso a pie y persistencia exacta tras guardar, reiniciar y reconectar comprobados, sin modificar el pozo ni Lua. |
| Horno clásico (prueba fría/caliente) | 🟢 Con masa preparada, el horno apagado la conservó y el encendido la convirtió en pan. Se recuperó el pan, se comprobó que volver a colocarlo en el horno encendido no lo modificó y se volvió caminando al punto de partida. Inventario y personaje idénticos tras guardar, reiniciar y reconectar. Sin cambios de Lua ni mapa. |
| Huellas en la nieve (Svargrond) | 🟢 Seis pasos reales, huella simple y doble, desaparición natural en aproximadamente 10.6 segundos y progreso de Snowbunny conservado tras dos reinicios; misión completa pendiente. |
| Rainbow Shield | 🟢 Encantamiento con una gema, rechazo de gemas incorrectas y repetición, aumento de defensa, efecto de velocidad al equipar y conservación del tiempo restante tras reconectar comprobados; expiración completa pendiente. |
| Destilería clásica de ron | ✅ Procesamiento de caña, llenado de frasco, rechazo de duplicados y guardado comprobados en la máquina original; obtención natural de materiales pendiente |
| Norma y Hanna: sombrero Citizen | ✅ Entrega compartida, ambos looks clásicos, cuenta gratuita, cancelación y guardado comprobados; adquisición natural pendiente |
| Lubo: mochila Citizen | 🟡 El diálogo de misión está separado de la compra normal de mochilas. Se comprobó la aceptación inicial, la cancelación y la confirmación de la entrega de 100 pieles de minotauro, con la espera original de dos horas conservada tras reconectar. El premio final, la expiración real y la obtención natural de las pieles quedan pendientes. |
| Tom y Ustan: patas Druid | ✅ Ambos looks clásicos, intercambio de 50 patas de oso y 50 de lobo, progreso compartido, ventas de Tom, cancelación y guardado comprobados; adquisición natural pendiente |
| Ceiron: piel Druid | ✅ Ambos looks clásicos, cuatro materiales originales, cadena auténtica, entrega única y primer addon conservado; adquisición natural pendiente |
| Atrad y Erayo: Assassin; Ariella y Duncan: Pirate | 🟡 Cuatro addons clásicos, requisitos de traje base, materiales originales, entrega única y comercios comprobados; obtención natural de ambos trajes base pendiente |
| Chondur: Shaman | 🟡 Ambos addons clásicos, muñeco vudú auténtico, materiales, requisito de traje base y diálogo original comprobados; obtención natural del traje base pendiente |
| Bozo: Jester | 🟡 Ambos addons clásicos, materiales, precio original, requisito de traje base y pago único comprobados; obtención natural del traje base pendiente |
| Simon the Beggar | 🟡 Ambos addons Beggar, materiales y precio original, requisito de traje base y compra de llave de Fibula comprobados; obtención natural del traje base pendiente |
| Sandra: lotería de frascos y cinturón de fluido | ✅ Canje de 100 frascos por boleto auténtico y sorteo original del catálogo clásico comprobados. El cinturón de fluido se entrega por un solo boleto ganador: las dos ofertas clásicas y ambos sexos se comprobaron en juego, sin cobrar un segundo boleto por el mismo addon. El boleto restante y el premio se conservan al reconectar. |
| Sam y Kroox: Dwarven Armor | 🟡 Sam recibe la mochila antigua una sola vez. Kroox reconoce la misión tras la entrega, rechaza el acceso si falta ese paso y conserva el catálogo y los precios originales. Progreso comprobado al reconectar por tramos locales. Un nuevo personaje de diagnóstico con la mochila antigua preparada recorrió 24 movimientos normales por Thais hasta Sam; entrega única, guardado y rechazo al repetir tras reconectar comprobados. Obtención natural de la mochila, trayecto a Kroox, puerta y cofre pendientes. |
| Rashid: nombres de las ofertas | 🟡 124 nombres de ofertas clásicas restaurados sin cambiar sus objetos, precios ni orden. Se comprobaron por diálogo las ventas de lightning robe, bone shield, glacier amulet y glacier robe, con pago y conservación de las pertenencias al reconectar. El diálogo de venta explícita y la distinción de variantes elementales se comprobaron por muestra; quedan otras frases y variantes por revisar. |
| Comercios por diálogo: compra y venta | 🟢 El nombre completo del objeto y la dirección de compra o venta se respetan en el diálogo. Se comprobó en Rashid, Willie, Chephan y Xodet: venta de variantes elementales, compra y venta de pan, recipientes con contenido, compra de dos pociones y mochila con 20 runas. Precios y catálogos originales, cancelación, rechazo por falta de capacidad, diálogo de banana y pertenencias conservadas al reconectar. Otras frases y comercios pendientes de comprobar por muestra. |
| Banco de Rookgaard (Paulie) | 🟢 El banquero comprueba el importe completo antes de pedir confirmación, conserva los depósitos, retiros y cambios de moneda clásicos, y no realiza operaciones si se cancela o falta una confirmación válida. Se verificaron 29 respuestas y cinco operaciones reales con un saldo de prueba aislado, conservación exacta del dinero y guardado al reiniciar y reconectar. La economía natural y el recorrido completo al banco quedan pendientes; esta prueba no incrementa los contadores históricos. |
| Hjaern: Norse | 🟡 Ambos addons clásicos, cinco y diez fragmentos originales, comercio de fragmentos y requisito de traje base comprobados; obtención natural del traje base pendiente |
| Dark Shield y Demon Helmet | 🟡 Apertura y cierre de mecanismos, placa y escaleras de Dark Shield comprobados; recorrido continuo pendiente |
| Helmet of the Ancients | ✅ Ensamblaje de siete piezas y casco único; mejora con rubí, armadura, rechazo y temporizador persistente tras reconectar comprobados. Expiración completa de 30 minutos pendiente |
| Unnatural Selection: danza y cristal | 🟡 Danza de 16 pasos comprobada anteriormente. Se recuperó la secuencia de Ulala: solicitar el sacrificio, retirar cinco materiales de cada tipo tras confirmación, pedir el cristal de Fasuon y reconocer el regreso. Pruebas nativas aisladas por etapas verificaron el cristal, la persistencia tras reconectar y la indicación de volver con Lazaran. La misión independiente de productos conserva su menú y progreso. Recorrido continuo desde Lazaran pendiente; sin incrementar contadores históricos. |
| Bright Sword / Oil Lever / puente AB | 🟡 Ofrenda, aceite y apertura/cierre comprobados; Bright Sword cierra automáticamente después de 120 segundos reales; recorrido pendiente |
| Fibula y Ancient Temple | ✅ Llaves obtenidas, rechazo de llave incorrecta, apertura, cierre y bloqueo comprobados por tramos |
| Black Knight | 🟡 Llave, puerta, Crown Shield y Crown Armor comprobados por tramos; recorrido y combate pendientes |
| Orc Fortress, Necromancer y Explorer | ✅ Recompensas, contenido exacto, capacidad y persistencia comprobados por tramos |
| Cofres clásicos de recompensa | 🟡 22 interacciones recuperadas mediante la corrección compartida; doce cofres anteriormente inactivos comprobados en juego, con premio único y persistencia; restantes variantes pendientes |
| Cofre de katana | ✅ Tramo de escaleras, tres combates reales, puerta, cofre y regreso comprobados con un caballero QA; recorrido previo al punto de entrada pendiente |
| Cofre de caña de pescar | 🟢 Acceso local, premio único, progreso independiente de la katana y guardado comprobados; recorrido natural completo pendiente |
| Cofre de regalo | 🟢 Regalo y los tres objetos internos originales, subtipos vacíos, premio único y persistencia comprobados desde el tramo local |
| Waterfall Quest: cofre | 🟢 El cofre original entregó una mochila pirata con un dwarven ring y un pirate hat. El segundo intento fue rechazado sin duplicar el premio; la mochila, su contenido y el progreso se conservaron tras reiniciar y reconectar. Se comprobó el tramo local del cofre, no el recorrido completo de la misión. |
| Rookgaard: cofre de rapier | 🟢 Tramo local, entrega única, rechazo de premio repetido y persistencia comprobados; recorrido natural completo pendiente |
| Carlin: cofre de espada | 🟢 Tramo local bajo ataque de minotauros, premio único y persistencia comprobados; recorrido natural completo pendiente |
| Cofres Power Ring, Heaven Blossom y Silver Rune Emblem | 🟢 Tres premios únicos originales, guardado y rechazo de duplicados comprobados desde sus tramos locales; duración del Power Ring conservada |
| Cofres Bronze Amulet, Garlic Necklace, Scimitar, Barbarian Axe y Steel Shield | 🟢 Cinco premios originales comprobados desde sus tramos locales, entrega única y persistencia; 200 cargas del amuleto y 150 del collar conservadas. Recorridos naturales completos y consumo de todas las cargas pendientes |
| Cofre de Viking Helmet | ✅ Ruta local de escaleras, puerta, combate, premio único y regreso comprobados; recorrido previo al punto de entrada pendiente |
| Rookgaard: cofres Doublet y salmón | ✅ Dos tramos locales con escaleras, combates reales, premios únicos y regreso comprobados; recorrido previo a cada punto de entrada pendiente |
| Rookgaard: Willie | ✅ Intercambio de banana por Studded Shield, capacidad, confirmación, recompensa única y comercio verificados |
| Rookgaard: Billy | ✅ Trueque original repetible de sartén por Small Health Potion, confirmación, capacidad, cancelación y tienda clásica comprobados; adquisición natural pendiente |
| Rookgaard: Amber | ✅ Trueque clásico repetible del cuaderno por Short Sword, confirmación, capacidad, cancelación, diálogos originales y persistencia comprobados; adquisición natural del cuaderno pendiente |
| Rookgaard: requisitos de nivel | 🟢 Dos casillas originales comprobadas: rechazo al nivel 1, paso al nivel 2, guardado y reconexión |
| Rookgaard: Seymour | ✅ Intercambio original de Present Box por Legion Helmet, confirmación, capacidad exacta, diálogo de academia y comercio de ratas comprobados; adquisición natural pendiente |
| Rookgaard: Cipfried | 🟢 El sanador del templo recuperó a un personaje de prueba herido de 40 a 65 puntos de vida mediante el saludo original. Dos solicitudes posteriores de curación no aumentaron la vida; un segundo personaje sano conservó sus 150 puntos. Nueve diálogos reales, posición, pertenencias y vida conservadas tras reiniciar y reconectar. La obtención de las heridas y la cura de condiciones quedan pendientes. |
| Lily, Imalas, Maria y Urkalio | ✅ Galletas clásicas correctas, precios originales y comercio de pociones y frascos conservado; adquisición natural pendiente |
| Relojes clásicos | ✅ Diez ofertas de ocho NPC, compras y ventas a precios originales, identidad correcta y rechazo de objetos distintos comprobados en comercio real |
| Gorn | 🟢 Diez pasos ordinarios de ida y vuelta en Thais, diálogo comercial y compra de una bolsa naranja (5 monedas), un documento (12) y un pergamino (8). Las 25 monedas se cobraron correctamente; los tres objetos y la posición se conservaron tras guardar, reiniciar y reconectar. Se verificaron estas tres compras, no todo el catálogo. |
| Relojes del mundo | 🟢 Dos relojes originales indicaron la hora real del mundo del juego mediante seis interacciones. Se contrastó la hora mostrada con la del servidor, también al repetir la consulta y después de reconectar; ambos personajes conservaron su posición. |
| Lámparas y antorcheros | 🟢 Cinco elementos originales se encendieron y apagaron mediante diez interacciones con cinco personajes; volvieron a su estado inicial y se comprobó la reconexión. No se midió el brillo visual. |
| Trompeta de fiesta | ✅ Recupera el efecto azul y el texto clásico «TOOOOOOT!». Se comprobó el uso de una trompeta preparada, su transformación y retorno automático, la identidad del mismo objeto y su conservación tras reiniciar y reconectar. No se probó su obtención natural. |
| Efectos visuales de instrumentos | ✅ Laúd, flauta de Pan, fanfarria real, cuerno postal de Waldo y tambor de guerra recuperan su efecto azul clásico; el cuerno de guerra, su efecto morado. Se comprobó el uso de seis objetos preparados, su identidad y su conservación después de reiniciar y reconectar. |
| Libro de hechizos | 🟢 Cuatro consultas reales de un libro original mostraron las listas actuales del motor: 32 entradas de Knight y 80 de Sorcerer, con nombres, palabras, maná y agrupación por nivel comprobados. Las listas se conservaron al reconectar y tras dos guardados. Se comprobó la diferencia por vocación, no el lanzamiento de hechizos ni la compatibilidad completa del catálogo con la versión clásica 8.60. |
| Espejo de pared clásico | 🟢 La primera consulta de un espejo original produjo una respuesta real y guardó el avance del logro Vanity con su espera de 20 horas. Dos intentos inmediatos, incluido uno tras reconectar, fueron rechazados sin repetir el progreso; el estado y la posición se conservaron en dos guardados. La expiración real de las 20 horas y la obtención final del logro quedan pendientes. |
| Cajas registrables clásicas | 🟢 En una caja original, tres búsquedas vacías no dieron recompensa ni avance; la cuarta entregó una poción de vida y registró la espera de una hora y el progreso del logro Free Items!. La caja no entregó más objetos al repetir la búsqueda antes y después de reconectar. Se conservaron la poción, los contadores y la posición tras dos guardados. No se verificó la distribución aleatoria ni la expiración real de una hora. |
| Brasith | ✅ Siete alimentos recuperaron su oferta de diálogo original: cereza, mazorca, uvas, melón, papa, calabaza y fresa. Las compras se comprobaron a sus precios originales, incluidas dos uvas, y también las de zanahoria y ajo. El comercio de diez ofertas permanece intacto; el dinero y los alimentos se conservaron tras reconectar. |
| Serafin | ✅ El diálogo comercial entrega ahora el mango auténtico por 10 monedas, además de mazorcas, uvas, limones y champiñones blancos a sus precios originales. Se comprobaron las compras reales, incluidas dos uvas, la compra habitual de fresas y cerezas, la cancelación y el comercio original de 15 ofertas; las pertenencias y el dinero se conservaron tras reconectar. También se comprobó un tramo de ida y vuelta de ocho pasos a pie por Yalahar: compra del exprimidor (100 monedas) y dos arándanos (1 moneda cada uno), elaboración de un jugo con un vial vacío preparado, consumo de un solo arándano y rechazo de una segunda elaboración sin otro vial vacío. El exprimidor, el jugo, el arándano restante y la posición se conservaron tras guardar, reiniciar y reconectar. |
| Donald McRonald | ✅ Se corrigió la oferta de pepino por 3 monedas, que antes entregaba un trozo de cactus. Se comprobaron el diálogo, los precios y las compras reales de remolacha (2), trigo (1) y pepino (3), con diez pasos de ida y vuelta en Thais. Los objetos, el dinero y la posición se conservaron tras guardar, reiniciar y reconectar; no se probó su cultivo. |
| Omur | ✅ Se corrigieron los nombres de siete frutas y verduras en el diálogo comercial sin cambiar sus precios. Se comprobó el menú completo y las compras de plátano (3 monedas) y uvas (5), con diez pasos de ida y vuelta en Darashia y guardado después de reconectar. |
| Buddel | ✅ Se corrigió el nombre de la brújula en sus cinco variantes de comercio, conservando el precio de 45 monedas y los viajes originales. Se comprobó una venta por diálogo en Svargrond, diez pasos de ida y vuelta y persistencia de las monedas tras reconectar. Las demás variantes se revisaron en código, no en juego. |
| Captain Haba: viaje al barco de Sea Serpent | 🟢 Un personaje prémium de diagnóstico completó la ida gratuita desde Svargrond al barco y el regreso, confirmando ambos viajes y cancelando una vez cada trayecto. Cuatro pasos normales y diez diálogos; la llegada, la reconexión y el retorno se verificaron en dos sesiones sin gastar monedas ni perder pertenencias. No se comprobó el acceso natural previo ni la cacería. |
| Cornelia | ✅ Se restauraron los nombres clásicos de 12 ofertas de compra y 15 de venta de armaduras, cascos, perneras y escudos, conservando objetos, precios y orden. La comparación nativa comprobó que antes no respondía a comprar el casco de cuero o vender el escudo de latón; ahora ambas operaciones funcionan a 12 y 16 monedas respectivamente, con cancelación, rechazo sin objeto y saldo e inventario conservados al reconectar. Las otras 25 ofertas se comprobaron en los catálogos y la generación, no individualmente en juego. |
| Bashira | ✅ Se restauró el nombre clásico de la caña de pesca mecánica en el diálogo de compra, conservando su precio de 1,000 monedas y las demás ofertas. La comparación nativa local comprobó la cotización y cancelación de la palanca por 260 monedas, la ausencia previa del diálogo de la caña, y la compra de una caña por 1,000 monedas con cancelación previa y saldo e inventario conservados al reconectar. No acredita el acceso natural a la tienda ni una misión de pesca completa. |
| Arito | ✅ Se restauró el nombre clásico de la taza de agua en el diálogo de compra, conservando su precio de una moneda, el subtipo de agua y las otras ofertas. La prueba nativa local comprobó la cotización y cancelación del pescado por seis monedas, la compra real de una taza de agua con cancelación previa y el objeto lleno y saldo conservados tras reconectar. No se comprobó su consumo ni el acceso natural a la taberna. |
| Cofres de equipo inicial | ✅ Se comprobaron los 15 cofres con un personaje de QA preparado en una sala aislada: entrega real de cada premio una sola vez, rechazo de todos los usos repetidos y persistencia del inventario y estado tras reiniciar y reconectar. No acredita el acceso natural a la sala. |
| Altares de hielo | ✅ Se comprobaron el rechazo de un druida gratuito de nivel 30, la entrada del druida premium del mismo nivel y la persistencia de destino y estado al reconectar en Ab'Dendriel, Ankrahmun, Port Hope, Venore, Yalahar, Liberty Bay, Edron, Kazordoon, Svargrond y Thais. Las huellas de nieve volvieron a su estado original de forma natural. Pruebas locales de acceso, no misiones completas. |
| Altares de fuego | ✅ Se comprobaron el rechazo del hechicero gratuito de nivel 30, el acceso del hechicero premium del mismo nivel y la persistencia de destino y estado tras reiniciar y reconectar en Port Hope, Ab'Dendriel, Ankrahmun, Venore, Darashia, Liberty Bay, Edron, Kazordoon, Svargrond, Thais y Yalahar. Pruebas locales de acceso, no misiones completas. |
| Altares de energía | ✅ Diez accesos originales comprobados por separado con personajes de diagnóstico de nivel 30: rechazo sin premium, entrada del hechicero premium, destino y estado persistentes tras reiniciar y reconectar. Pruebas locales, no misiones completas. |
| Altares de tierra | ✅ Once accesos originales comprobados por separado con personajes de diagnóstico de nivel 30: rechazo sin premium, entrada del druida premium, destino y estado persistentes tras reiniciar y reconectar. Pruebas locales, no misiones completas. |
| Regresos de hielo, fuego y energía | 🟢 Los dos anclajes físicos de regreso de hielo, los cuatro de fuego y los cuatro de energía fueron comprobados en recorridos de diagnóstico con entradas legítimas y caminata ordinaria, retorno al destino original y conservación de estado tras reiniciar y reconectar. No incluyen la obtención natural del nivel ni las misiones elementales completas. |
| Venore: pasos entre pisos | ✅ Se verificaron los ocho pasos originales con movimientos ordinarios, transición al piso inferior, estado de las casillas y posición conservada tras el reinicio y la reconexión. Prueba local con personajes de QA, sin acreditar la llegada natural a la zona. |
| Ciudadanías | ✅ Se verificaron las cinco ciudadanías de Farmine, Ankrahmun, Isle of Solitude, Kazordoon y Port Hope mediante sus portales originales: mensaje de confirmación, destino y ciudad de residencia persistentes tras reiniciar y reconectar. En Kazordoon la baldosa de llegada vuelve a su estado original tras salir de sesión. En Port Hope se conservó el destino del portal, distinto del templo registrado. No acredita el acceso natural a cada portal. |
| Yoem | ✅ Se corrigió el nombre de la almohada azul pequeña en el diálogo comercial de nueve vendedores, conservando el precio de 25 monedas. Se comprobó la compra real con Yoem, diez pasos de ida y vuelta y persistencia del objeto y el dinero tras guardar, reiniciar y reconectar. Los otros ocho comercios se revisaron en código, no en juego. |
| Tokel | ✅ El diálogo comercial recuperó sus cuatro ofertas originales: pan, queso, jamón y carne. Se comprobaron las compras reales a precios originales, incluidas dos piezas de queso, la cancelación y la eliminación de la oferta incorrecta de zanahoria; las cuatro ofertas del comercio permanecen intactas. Las pertenencias, el dinero y la posición de salida se conservaron al guardar y reconectar. |
| Mugluf | ✅ El vendedor recuperó la oferta original de salmón por 6 monedas. Se comprobaron las compras de carne y jamón a sus precios originales, la cancelación, dos salmones y el comercio de tres ofertas. Las pertenencias, el dinero y la posición se conservaron tras guardar y reconectar. |
| Maryza | ✅ Su comercio recuperó las ofertas originales de pan moreno, panecillo, galleta normal y libro de cocina, conservando todos sus precios. Se comprobaron las compras de pan y carne, la cancelación, dos panecillos, dos galletas y las ocho ofertas del comercio; las pertenencias, el dinero y la posición se conservaron al guardar y reconectar. |
| Sarina | ✅ Su comercio recuperó nueve ofertas originales de equipo: mochila y bolsa moradas, cuerda, pergamino enrollado, guadaña, pala, antorcha, reloj normal y gusano. Se comprobaron las compras reales a sus precios originales, también el plato y candelero habituales, la cancelación y las 18 ofertas del comercio; las pertenencias, el dinero y la posición se conservaron al guardar y reconectar. |
| Port Hope: pipa decorativa | 🟢 Se comprobó el uso del objeto original del mapa desde una casilla adyacente: se mostró el efecto visual clásico sin alterar el objeto ni conceder pertenencias. La posición del personaje se conservó al guardar, reiniciar y reconectar. |
| Figura del Oráculo | 🟢 Tres usos reales de la figura reprodujeron su mensaje original, incluido un uso tras reiniciar y reconectar. Se conservaron el objeto, su identidad y las pertenencias al guardar; no se comprobó aquí su obtención. |
| Party Hat | 🟢 El sombrero clásico solo responde si es el objeto realmente equipado en la cabeza: los dos intentos con otro sombrero de la mochila fueron rechazados sin avance. Dos usos válidos, el segundo tras reconectar, conservaron el progreso del logro Party Animal y ambas identidades de objeto; no se completó el logro ni se verificó un reinicio completo. |
| Ceremonial Ankh | 🟢 Los seis nombres del informe clásico quedaron alineados con los registros actuales del motor. Se comprobaron seis estados de prueba y la conservación de sus registros y del objeto al guardar; no se comprobó aquí la obtención de cada bendición. |
| Dado clásico | 🟢 Se comprobó el uso normal de un dado: la cara visible pasó de 1 a 5 y coincidió con el mensaje recibido por el personaje. El mismo dado y su bolso conservaron sus atributos e identidad tras guardar, reiniciar y reconectar. Sin apuestas ni recompensas; las demás caras se revisaron solo en código. |
| Sierra: carpintería | 🟢 Se comprobó la receta existente del servidor: una pieza de madera se transformó en una traviesa de madera. Usar la sierra sobre una naranja fue rechazado sin consumirla. La sierra, el bolso y las pertenencias se conservaron tras reiniciar y reconectar. No se comprobó la conversión de pilas múltiples ni la paridad con el donante clásico. |
| Machete y telarañas clásicas | Restaurado el corte del comportamiento original; paso y regreso reales por una telaraña, regeneración natural (~60 s) y guardado/reconexión comprobados. |
| Cambio de monedas: oro y platino | 🟢 Se comprobó la conversión de 100 monedas de oro en una de platino y la operación inversa. El valor total se mantuvo, y las 100 monedas y el bolso se conservaron al guardar, reiniciar y reconectar. |
| A Sweaty Cyclops: favor de herrería | 🟢 Desde el inicio del diálogo, se comprobó la entrega confirmada de tres bast skirts y el desbloqueo de herrería. El trueque de Dragon Shield por una pieza de draconian steel requiere confirmación nueva; cancelar, repetir sin escudo o entregar solo dos faldas no consume materiales ni concede premios indebidos. El progreso y las pertenencias se conservaron al reconectar. La obtención natural de los materiales y el resto de intercambios quedan pendientes. |
| A Sweaty Cyclops: primera rueda dentada | 🟢 Con el favor de herrería y la etapa inicial del encargo preparados en un personaje de diagnóstico, se comprobó el diálogo real de cancelación y el intercambio confirmado de un iron ore por una Gear Wheel. Cuatro movimientos y doce diálogos en dos sesiones; rechazo sin mineral antes y después de reiniciar, con avance e inventario conservados. Inicio natural del encargo de Xorlosh, adquisición del mineral y etapas siguientes pendientes. |
| Farmine: Esrik | 🟢 Se comprobaron en juego los requisitos de comercio de tres y nueve tomos con cuatro etapas locales de progreso de prueba. Los catálogos originales muestran 26, 27, 27 y 47 ofertas respectivamente; se compraron el hacha, el kit de armero y twin hooks con sus precios exactos. Las pertenencias, el dinero y el progreso se conservaron tras reconectar. La obtención natural de los tomos queda pendiente. |
| Farmine: Pompan | 🟢 Los requisitos de comercio de uno, dos y cinco tomos fueron comprobados en cinco etapas locales de progreso de prueba. Los catálogos originales muestran 21, 41, 42, 42 y 43 ofertas respectivamente; se compraron el crowbar, el arco y las mochilas de minotauro y dragón con sus precios exactos. Las pertenencias, el dinero y el progreso se conservaron tras reconectar. La obtención natural de los tomos queda pendiente. |
| Boozer, Clyde y Shiantis | ✅ Galletas clásicas de 5 y 2 gp y reloj clásico de 20 gp; compra, cancelación, saldo insuficiente y guardado comprobados |
| Exchanger | ✅ Los cuatro intercambios originales conservan sus materiales y premios, incluido Fighting Spirit por dos Royal Helmets. Se comprobaron los requisitos exactos, la cancelación de Enchanted Chicken Wing sin consumo, la entrega repetible, el rechazo por falta de materiales o capacidad sin perder pertenencias y la conservación al reconectar. |
| Chephan | ✅ Oferta clásica de pot a 30 gp unificada entre diálogo y comercio; contenido, cancelación y guardado comprobados |
| Comercios: capacidad | ✅ Compras de recipientes con contenido permitidas cuando existe espacio real; rechazos correctos con inventario sin capacidad, diálogo, comercio y persistencia validados en QA |
| Ashtamor: recipientes vacíos | ✅ Ánforas y jarrones conservan su contenido vacío original; precios, diálogo, comercio, cancelación y guardado comprobados en QA |
| Anerui | ✅ Compra clásica de jamón y carne en varias unidades, precios, capacidad, confirmación y guardado comprobados en QA |
| Thomas, Beatrice y Halif | ✅ Tintero y libro de hechizos clásicos; precios, compra/venta, rechazo de objetos no admitidos y guardado comprobados en QA |
| Myra: addon Summoner | ✅ Materiales originales, ambos looks, protección contra cobro repetido, cancelación y persistencia comprobados; adquisición natural pendiente |
| Edala: Fire of the Suns | ✅ Bendición clásica restaurada, ambos diálogos y precio según nivel (tope original); cobro, rechazo, repetición y persistencia comprobados en QA |
| Norf, Pydar y Humphrey | ✅ Bendiciones clásicas restauradas; cada diálogo, precio según nivel, cobro, protección contra pago repetido y persistencia comprobados en QA |
| Ancient Temple: cofres y llave | ✅ Tramo local de pozo y puerta, tres Ghouls, club ring y collar de ajo con sus cargas originales; retorno y persistencia comprobados |
| Dreammaster: recompensa | 🟡 Tramo local, premio auténtico, repetición y regreso comprobados; otras variantes pendientes |
| Diario del monje, puente y balsa | 🟢 Tramos representativos de acceso e interacciones comprobados |
| Pan clásico | 🟢 Elaboración y consumo de ingredientes comprobados |
| Máquinas y carros | 🟢 Tres mecanismos y tres recorridos representativos comprobados; variantes restantes pendientes |
| Yalahar: otra máquina de dos controles | 🟢 Alternancia de ambos controles, sincronización, retorno al estado original, ida y vuelta a pie y reconexión comprobados por tramo local. |
| Gemas y caña | 🟢 Cuatro rituales representativos de gemas y un mecanismo de caña comprobados |
| Pesca en hielo: preparación clásica | 🟢 Con un pico preparado, un personaje normal recorrió 12 movimientos por la vía pública hasta el hielo frágil original. Apertura del agujero, rechazo de repetir la apertura y retorno del hielo al estado original tras reiniciar comprobados. Posición, pico, mochila y estado del personaje conservados al guardar y reconectar; sin cambios al mapa. Obtención natural del pico y captura de peces pendientes; no incrementa contadores históricos. |
| Pesca ordinaria clásica | 🟢 Dos pruebas independientes con caña preparada y habilidad inicial 10. Un lanzamiento sin gusano no dio pez; con un gusano preparado, dos intentos fallidos conservaron el cebo y el tercero obtuvo un solo pez, consumiendo el gusano. Progreso de habilidad, inventario y posición se conservaron tras guardar, reiniciar y reconectar; sin modificar el azar ni los scripts. Adquisición natural de equipo y cebo pendiente. |
| Uzgod | ✅ Intercambio original, confirmación, materiales y capacidad comprobados |
| Lee’Delle | ✅ Intercambio repetible, capacidad y comercio original comprobados |
| Honey Flower (Rookgaard) | ✅ Recompensa única, progreso anterior y rechazo por capacidad comprobados en QA |
| An Old Dragonlord | ✅ Intercambio original, confirmación, repetición y capacidad comprobados en QA |
| Chester Kahs | ✅ Intercambio repetible, forma original del anillo y capacidad comprobados |
| Al Dee | ✅ Trueque de hacha por pico, repetición y tienda clásica comprobados |
| Shirith | ✅ Compra original de llave, precio, cambio y repetición comprobados. Recorrido de superficie a la puerta sur y regreso probado en ambos sentidos, con rechazo de apertura directa mientras está cerrada, apertura, cierre y bloqueo restablecido; la llave se conserva al reconectar. Prueba local con fondos iniciales preparados; puerta norte pendiente. |
| Elathriel | ✅ Compra clásica de la llave de cobre, cambio exacto, capacidad y repetición comprobados; recorrido de Hellgate pendiente |
| Multiherramientas | ✅ Tres herramientas: rechazo durante atasco y recuperación natural comprobados |
| Escaleras y trampillas | 🟢 Orientación al subir, retorno y rechazo correcto en tres representantes |
| Natación | 🟢 Entrada y salida del agua en cuatro direcciones, apariencia normal y persistencia comprobadas |
| Firewalker Boots | 🟢 Recarga con rubí encantado, consumo exacto, repetición inválida rechazada y persistencia comprobadas; obtención y duración natural pendientes |
| Estatuas Dracoyle | 🟢 Recarga con esmeralda encantada y giro en las dos orientaciones, conservación de carga y temporizador tras reconectar comprobados; protección y expiración completa pendientes |
| Carrot Cake | 🟢 Consumo, bonificación de distancia +10 y efecto activo tras reconectar y reiniciar; expiración completa pendiente |
| Roasted Dragon Wings | 🟢 Consumo, bonificación de escudo +10, mensaje original y efecto activo tras reiniciar comprobados; expiración completa pendiente |
| Filled Jalapeño Peppers | 🟢 Consumo, velocidad +40, mensaje original y efecto activo tras reiniciar comprobados; expiración completa pendiente |
| Northern Fishburger | 🟢 Consumo, pesca +50, mensaje original y efecto activo tras reiniciar comprobados; expiración completa y adquisición pendientes |
| Rookgaard: King’s Bridge | 🟢 Verificadas las dos casillas de acceso desde el lado este con personajes normales de nivel 1: cuenta gratuita rechazada correctamente en ambos accesos (14 movimientos), y cuenta premium de diagnóstico cruzó ambas vías en los dos sentidos (26 movimientos). El estado original de las casillas, posición e inventario se conservaron al reiniciar y reconectar. No se probó el acceso gratuito desde el oeste ni la adquisición de premium. No incrementa los contadores históricos. |
| Rookgaard: biblioteca | 🟢 Lectura original del pizarrón con un personaje normal de nivel 1: 16 movimientos de ida y vuelta en dos arranques aislados, texto completo recibido por el cliente mediante la acción de mirar y estado original conservado tras guardar y reconectar. No se modificó el catálogo ni el mapa; no incrementa los contadores históricos. |
| Rookgaard: taberna | 🟢 Rotación original de una silla de madera en las cuatro orientaciones: ocho interacciones en dos arranques, 12 movimientos normales de nivel 1 sin combate y retorno por rutas públicas despejadas. Silla e inventario conservados tras guardar y reconectar. No modifica mapa ni catálogo; no incrementa contadores históricos. |
| Rookgaard: cofres de libro y antorcha | 🟢 Academia: recorrido completo de ida y vuelta desde el templo, con 88 movimientos normales de un personaje de nivel 1 sin combate; cofre original del libro, premio único y rechazo de una segunda entrega, con progreso y pertenencias conservados tras guardar y reconectar. También se comprobó la palanca original de la Academia en otro recorrido completo de ida y vuelta al templo (100 movimientos normales, nivel 1 y sin combate): apertura del muro, restitución exacta con una segunda interacción y estado cerrado tras reiniciar y reconectar; no se cruzó el acceso ni se reclamó premio. Antorcha: recorrido completo de ida y vuelta desde el templo, con 190 movimientos normales de nivel 1 sin combate; cofre original, una sola antorcha en mano, rechazo de una segunda entrega y persistencia exacta al reconectar. Se atravesaron tres puertas ya abiertas y se dejó intacta la puerta cerrada original. |
| Tumba: tres cofres clásicos | ✅ Tramo de entrada, dos combates reales, tres premios (incluido amuleto con cinco cargas) y regreso comprobados; recorrido previo pendiente |
| Rituales elementales | 🟡 Cuatro representantes (energía, hielo, tierra y fuego) verificados; consumo, rechazo de repetición, expiraciones naturales y reinicio comprobados; variantes restantes y jefes pendientes |
| Troll Sabotage | ✅ Ambos saltos con Haste real y rechazo sin velocidad adicional comprobados |
| Skjaar | ✅ Compra y repetición legítima, cancelación, dinero insuficiente, inventario lleno y tramo local de acceso a dos cofres comprobados |
| Elvenhair Rope | ✅ Inicio desde personaje nuevo, collar y entrega a Jerom verificados por tramos; recorrido natural pendiente |
| Marina: Silk Yarn | ✅ Panales, fabricación, cancelación e inventario lleno comprobados |
| Demon Oak: Oldrak | 🟡 Preparación, pago, cambio y entrega del hacha comprobados; combate y recorrido pendientes |
| Daniel Steelsoul | 🟠 Inicio y entrega segura de recompensa comprobados por tramos; acceso a capullos pendiente de revisión del mapa |
| Chrak | ✅ Confirmación de acceso al torneo de Zao corregida. Cancelar o responder de forma ambigua ya no confirma la autorización; una nueva aceptación válida funciona y persiste tras reiniciar. Prueba nativa local por tramos, sin probar el combate ni el recorrido completo. |
| Ulala | ✅ Inicio, entrega confirmada, materiales completos, capacidad y premio único comprobados. Se recuperó el diálogo inicial de la danza de Krunus en Unnatural Selection, sin alterar la misión independiente de productos. Prueba nativa comparativa con etapa inicial preparada en QA: cancelación, desconexión, diálogo correcto, progreso persistente al reiniciar y sin entrega de objetos. También se verificó el sacrificio y el regreso tras el cristal por etapas independientes, sin entregar el emblema ni experiencia de la misión de productos. La ruta completa sigue pendiente; no incrementa contadores históricos. |
| Storkus: Vampire Hunter | 🟡 Seis rangos, 100 fichas, experiencia y entrega final segura comprobados; cacería y recorrido al acceso pendientes |
| Ceiron: addon Druid | ✅ Atuendo clásico, materiales, premium, cancelación y persistencia comprobados |
| Ghostly Knight / Priest | 🟡 Diálogo y entrega confirmada de uvas comprobados por tramos; recorrido completo pendiente |
| Paradox: Zoltan y Padreia | 🟡 Diálogos independientes y progreso por tramos comprobados; requisito inicial pendiente |
| Paradox: sala de placas | 🟢 Las 12 placas físicas comprobadas por separado: progreso individual, repetición y guardado tras reiniciar |
| Paradox: caja y escalera | 🟢 Palanca, creación única de la caja y desplazamiento real a la placa abren y retiran la escalera; dos tramos separados, progreso persistente, recorrido natural completo pendiente |
| Paradox: hierba y escalera temporal | 🟢 Puerta, 16 cortes con machete, acceso físico y cierre automático de la escalera a los 45 segundos comprobados en el tramo local; recorrido exterior completo pendiente |
| Paradox: entrada de las calaveras y trampa | 🟢 Entrada con tres calaveras rechazada, cuatro consumidas al acceder; trampa con daño original comprobada por separado |
| Dreamer's Challenge | 🟡 Generador, dos rompecabezas, pilares, cuatro interruptores, cinco destinos y acertijo de la zanahoria verificados por tramos; activación de otro portal y recorrido continuo pendientes |
| Parchment | 🟡 Entrada, recompensa, espera real de 30 minutos y nueva entrega a otro personaje comprobadas por tramos; la primera recompensa no se puede repetir |
| Banshee y Fanfare | 🟡 Apertura y cierre automático de muros comprobados tras 30 y 10 minutos reales, respectivamente; recorrido completo pendiente |
| Altares elementales | 🟢 Las 48 entradas y 14 anclajes físicos de regreso probados en juego por tramos; 20 controles de acceso y rechazo en cuatro altares representativos |
| Arkulius: esferas elementales | 🟡 Cuatro diálogos y premios por vocación, requisito de nivel, confirmación explícita de inicio, entregas seguras y persistencia comprobados por tramos; adquisición natural pendiente |
| Ciudadanía | 🟢 14 portales, ciudades y destinos originales comprobados en juego, con guardado y reconexión después del reinicio; ocupación temporal de NPC distinguida de errores del mapa |
| Thais: marcadores del mapa | 🟢 Nueve marcas originales enviadas una sola vez al jugador; repetición sin duplicados y progreso conservado tras reiniciar y reconectar comprobados en juego |
| Vengoth, tortugas y Venore | 🟢 28 accesos fijos comprobados por tramos y posiciones guardadas tras apagar el servidor |
| Venore — accesos subterráneos | 🟢 Los ocho accesos originales llevan al piso inferior correcto: 12 recorridos reales, incluyendo cuatro reutilizaciones representativas (dos por tanda) con personajes distintos. Cuatro reinicios del servidor de pruebas confirmaron la conservación de posiciones al reconectar. |
| Viajes clásicos — Ab'Dendriel, Carlin y Edron | 🟢 Circuito continuo de tres viajes gratuitos con los capitanes Seagull, Greyhound y Seahorse comprobado en juego; cancelación respetada, denegación sin premium y conservación de posiciones, pertenencias y estado premium al reconectar tras dos guardados. |
| Terreno clásico — desniveles | 🟢 Tres pasos originales a pisos inferiores comprobados por separado: hierba, trampilla y barro. El barro recuperó su estado inicial en aproximadamente 60 segundos; posición conservada al reconectar. El ciclo completo de regeneración de la hierba y el comportamiento temporal de la trampilla quedan fuera de esta prueba. |
| Terreno clásico — cuchillas, pinchos y mandíbula de selva | 🟢 Tres jugadores activaron dos veces cada una de las trampas originales: seis entradas y seis salidas reales, daño dentro de los rangos originales y restauración de cuchillas y mandíbula al salir. Salud y posición conservadas al reconectar. |
| Viajes clásicos de Captain Fearless y Jack Fate | 🟢 Captain Fearless respeta la cancelación y requiere una nueva oferta antes de trasladar al jugador. Jack Fate conserva su comportamiento original. Los viajes gratuitos de Venore a Carlin y de Liberty Bay a Edron fueron comprobados en juego, con posiciones y pertenencias conservadas al reconectar. Los viajes de pago todavía requieren validación nativa. |
| White Pearl | 🟢 Dos portales originales comprobados por tramo en ambos sentidos, con pasos de control, repetición, guardado y reconexión |
| Isla de druidas y Explorer | 🟢 Acceso de druida y Elder Druid, rechazo de otras vocaciones y dos entradas originales de Explorer comprobados con persistencia |
| Fibula, Black Knight y Dark Shield | 🟢 Seis traslados originales comprobados, incluido el recorrido por campos de energía de Fibula |
| Gremio de hechiceros | 🟢 Ambas entradas comprobadas: Sorcerer, Master Sorcerer, rechazo de otras vocaciones y restauración de casilla al salir |
| Accesos secundarios | 🟢 18 rutas físicas comprobadas, incluyendo las cuatro entradas a Sunken, Calassa y Elvanir con sus efectos acuáticos y progreso |
| Panadería clásica | 🟢 Las cuatro variantes originales de horno en Venore y Carlin transformaron la masa en pan. En 16 movimientos reales se comprobó que el suelo normal no hornea, que el pan se puede recoger y que la masa restante y el pan se conservan en la mochila tras reconectar. |
| Fondo marino: ahogamiento | 🟢 Corregida la interrupción del daño al cruzar ciertas casillas sumergidas. El daño original y la protección del Helmet of the Deep se comprobaron mediante caminata y reconexión tras reiniciar el servidor de pruebas; recorrido completo de buceo pendiente. |
| Pillow | 🟢 Rompecabezas resuelto en juego mediante 36 rotaciones y caminata normal; portal correcto, reinicio del tablero y posición guardada |
| Tumbas | 🟢 Ocho portales de moneda y sus ocho retornos comprobados por tramos, más siete rutas de piezas con las tres condiciones, consumo y persistencia |
| Cofres iniciales | 🟢 15 recompensas individuales comprobadas: capacidad insuficiente, entrega exacta, repetición rechazada y persistencia |
| Cofres del mapa original, lote adicional | 🟡 23 recompensas físicas documentadas por tramos, incluidas bolsas, premios múltiples y atributos de libros/vial; entrega única y guardado, otros accesos y rutas naturales pendientes |
| Faro: dos cofres originales | 🟢 Tramo local con dos combates reales contra Cyclops, dos premios únicos, rechazo de repetición, retorno y conservación de pertenencias tras reconectar. Recorrido natural exterior completo pendiente. |
| Cofre tras campos mágicos | 🟢 Tramo local con cinco campos retirados mediante runas Destroy Field, acceso mediante caminata, premio compuesto original, rechazo de repetición y persistencia al reconectar. Recorrido natural completo pendiente. |
| Recompensas de campo | 🟢 Diez recompensas, incluidas las cuatro piezas del amuleto y Fanfare, comprobadas con capacidad insuficiente, entrega única y guardado |
| Amuleto roto: primera pieza de Ankrahmun | 🟢 Entrega original una sola vez; repetir la búsqueda, incluso después de reconectar, no duplica el premio. Primer tramo local comprobado; recorrido completo del amuleto pendiente. |
| Recompensas compuestas y de texto | 🟢 Trece premios comprobados: contenido de bolsas, libros, textos y cargas originales, entrega única, capacidad y persistencia; respetan la selección excluyente original |
| Cathedral | 🟡 Seis palancas, rechazo de combinación incompleta, tránsito por el portal y cierre automático tras diez minutos reales comprobados por tramos; recorrido completo pendiente |
| Piano y cuatro versos | 🟡 Consumo único de versos, rechazo incompleto y acceso al destino original comprobados por tramos; recorrido completo pendiente |
| Resto del datapack | 🔄 Migración y pruebas en curso |

- **Pits of Inferno – acceso al trono de Pumin:** comprobamos que el portal rechaza a un personaje sin autorización desde dos direcciones, le muestra el aviso y lo devuelve a su posición anterior. Cuatro desplazamientos normales y la reconexión tras reinicio conservaron su posición e inventario. Solo se validó el rechazo de acceso; no la entrada autorizada ni la quest completa.
- Maris (Fenrock → Yalahar): se comprobó el viaje original por 50 monedas de oro con cuenta premium, la cancelación y confirmación anterior sin cobro ni traslado, y el rechazo por saldo insuficiente o falta de premium. El personaje llegó al destino original, caminó tres casillas normales y conservó su posición y saldo al reconectar. Los rechazos conservaron el saldo y la posición de origen. Tres escenarios nativos, 18 interacciones de diálogo, tres movimientos normales y seis arranques/guardados; comprobación local del viaje, sin certificar el recorrido completo ni la quest asociada.
- Ascensor de Zao: subida y bajada verificadas con un personaje ordinario; el mecanismo no desplaza al jugador si la plataforma está vacía. Posición y pertenencias conservadas tras reiniciar y reconectar. Rama con plataforma ocupada pendiente.
- Altar de Ab'Dendriel: comprobadas las restricciones de acceso para un druida premium de nivel 29 y un druida de nivel 30 sin premium. Ambos reciben el aviso correspondiente y regresan a una casilla segura; posición y pertenencias conservadas al reiniciar y reconectar. Entrada positiva no probada en esta tanda.

### Inventario del perfil R6

| Clasificación del Lua original | Archivos |
| :--- | ---: |
| Adaptados al perfil | 932 |
| Cubiertos por TFS nativo | 177 |
| Compartidos | 61 |
| Reservados / parciales | 40 / 3 |
| Sin código ejecutable | 6 |
| Total revisado | 1,219 |

Este inventario mide archivos de código, no el porcentaje de misiones completas. Consulta la [revisión R6](docs/REVISION-R6.md) para conocer las decisiones y lo que continúa pendiente.

### Integraciones recientes

- [Tutorial de Santiago y Zirella](https://github.com/Javiieer/angelion-tfs1.8/pull/15): perfil optativo de QA, con mapa y acciones reproducibles.
- [Salida clásica de Rookgaard](https://github.com/Javiieer/angelion-tfs1.8/pull/16), [banco](https://github.com/Javiieer/angelion-tfs1.8/pull/17) y [saludos de NPC](https://github.com/Javiieer/angelion-tfs1.8/pull/18).
- [Promociones](https://github.com/Javiieer/angelion-tfs1.8/pull/20) y [firma de contrato de Bozo](https://github.com/Javiieer/angelion-tfs1.8/pull/21).
- [Mediciones de Lokur y Kroox](https://github.com/Javiieer/angelion-tfs1.8/pull/22), [interacciones y viajes del Postman](https://github.com/Javiieer/angelion-tfs1.8/pull/23).
- [Perfil R3](https://github.com/Javiieer/angelion-tfs1.8/pull/14), [perfil R4](https://github.com/Javiieer/angelion-tfs1.8/pull/19), [compatibilidad XML/Crystal](https://github.com/Javiieer/angelion-tfs1.8/pull/24) y [perfil R5](https://github.com/Javiieer/angelion-tfs1.8/pull/25) y [perfil R6](https://github.com/Javiieer/angelion-tfs1.8/pull/27).
- [Regalo de Postman y entrega a Dermot](https://github.com/Javiieer/angelion-tfs1.8/pull/26), [precios de correo](https://github.com/Javiieer/angelion-tfs1.8/pull/28) y [accesos clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/29) [adicionales](https://github.com/Javiieer/angelion-tfs1.8/pull/30).

- **The Thieves Guild:** [Carlin](https://github.com/Javiieer/angelion-tfs1.8/pull/31), [documentos](https://github.com/Javiieer/angelion-tfs1.8/pull/32), [disfraz](https://github.com/Javiieer/angelion-tfs1.8/pull/33), [Venore](https://github.com/Javiieer/angelion-tfs1.8/pull/34), [cáliz](https://github.com/Javiieer/angelion-tfs1.8/pull/35), [pez](https://github.com/Javiieer/angelion-tfs1.8/pull/36) y [recompensa final](https://github.com/Javiieer/angelion-tfs1.8/pull/37) y [utilería del teatro](https://github.com/Javiieer/angelion-tfs1.8/pull/38).
- [Paw and Fur: tareas originales y conteos](https://github.com/Javiieer/angelion-tfs1.8/pull/39), [12 salas de jefe](https://github.com/Javiieer/angelion-tfs1.8/pull/40).
- [R7: Inquisition, Pits of Inferno y Paradox](https://github.com/Javiieer/angelion-tfs1.8/pull/41), con accesos, recompensas y mecanismos revisados en QA.
- [R8: Brotherhood of Bones y Nightmare Knights](https://github.com/Javiieer/angelion-tfs1.8/pull/42), ascensos, escudos, puertas y documentos comprobados.
- [Lazaran: diálogo y progreso](https://github.com/Javiieer/angelion-tfs1.8/pull/43), recuperación y entrega del cráneo con reintentos y persistencia comprobados.

- [Annihilator: inicio del encuentro](https://github.com/Javiieer/angelion-tfs1.8/pull/44), preparación estable, entrada del equipo y restricciones comprobadas.

- [Annihilator: acceso a recompensas](https://github.com/Javiieer/angelion-tfs1.8/pull/45), combate del pasillo, paso a la cámara y selección de premios verificados por tramos.

- [Arena de Svargrond: puertas y accesos](https://github.com/Javiieer/angelion-tfs1.8/pull/46), pago, rangos, 30 combates, recompensas y trofeos comprobados por tramos.

- [Yalahar: etapa final de Azerus](https://github.com/Javiieer/angelion-tfs1.8/pull/47), progreso de ambas facciones tras el marcador del ejército y persistencia comprobados.

- [Yalahar: perfil optativo de apariciones NPC](https://github.com/Javiieer/angelion-tfs1.8/pull/48), con restauración reproducible de Azerus y Palimuth, referencia provisional y mapa original intacto.
- [Yalahar: 14 accesos de distrito](https://github.com/Javiieer/angelion-tfs1.8/pull/72), restaura los traslados y sus destinos originales.
- [Puerta sellada: paso y cierre](https://github.com/Javiieer/angelion-tfs1.8/pull/73), recupera el acceso con el progreso original y el cierre al salir.
- [Banshee y Fanfare: muros temporales](https://github.com/Javiieer/angelion-tfs1.8/pull/49), restaura el cierre automático con los tiempos clásicos.
- [Altares elementales: requisitos originales](https://github.com/Javiieer/angelion-tfs1.8/pull/74), respeta nivel y premium de ambos tipos de vocación.
- [POI: entrega de Soft Boots](https://github.com/Javiieer/angelion-tfs1.8/pull/75), registra la recompensa correctamente y conserva el equipo existente.
- [Gremio de hechiceros: casillas originales](https://github.com/Javiieer/angelion-tfs1.8/pull/76), restaura la activación y el rechazo por vocación.
- [Inquisition: muros protectores](https://github.com/Javiieer/angelion-tfs1.8/pull/77), restaura la alternancia original entre barandillas y muros.
- [Winter Rope: teletransporte](https://github.com/Javiieer/angelion-tfs1.8/pull/78), restaura el destino y conserva la palanca cuando no puede trasladar al personaje.
- [Lugri y Budrik: diálogos y contadores](https://github.com/Javiieer/angelion-tfs1.8/pull/79), restaura sus cacerías sin alterar el comportamiento vigente de Grizzly y Raymond.
- [Arkulius: intercambio de recompensa](https://github.com/Javiieer/angelion-tfs1.8/pull/80), conserva los materiales y el progreso si falta espacio.
- [Cael: confirmación de tomos](https://github.com/Javiieer/angelion-tfs1.8/pull/81), conserva los tomos al rechazar o cerrar el diálogo.
- [Farmine y Arkulius: comercio e identidad de objetos](https://github.com/Javiieer/angelion-tfs1.8/pull/82), recupera las transacciones con sus requisitos y precios.
- [Banshee Queen: addon Wizard clásico](https://github.com/Javiieer/angelion-tfs1.8/pull/83), evita cobros repetidos y conserva los addons existentes.
- [Lynda: addon Mage clásico](https://github.com/Javiieer/angelion-tfs1.8/pull/84), entrega el premio correcto y evita cobros repetidos.
- [Norma y Hanna: sombrero Citizen](https://github.com/Javiieer/angelion-tfs1.8/pull/85), protege el progreso compartido y los materiales de ambas entregas.
- [Tom: patas Druid](https://github.com/Javiieer/angelion-tfs1.8/pull/86), recupera el diálogo de entrega sin afectar ventas normales.
- [Ustan: entrega Druid alternativa](https://github.com/Javiieer/angelion-tfs1.8/pull/87), conserva el progreso compartido con Tom y evita volver a cobrar.
- [Zoltan: sombrero Mage clásico](https://github.com/Javiieer/angelion-tfs1.8/pull/88), entrega el premio correcto y conserva el avance de Paradox.
- [Addons Oriental clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/89), ambos premios independientes con confirmación y materiales protegidos.
- [Addons Knight y Warrior clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/90), cuatro entregas independientes y materiales auténticos.
- [Elane: addons Hunter clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/91), mantiene las variantes de ambos sexos y el comercio de guantes.
- [Ajax y Bron: addons Barbarian clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/92), preserva los materiales auténticos y la entrega única.
- [Irmana: addons Nobleman y Noblewoman](https://github.com/Javiieer/angelion-tfs1.8/pull/93), restaura los intercambios de ropa por tela y evita cobros duplicados.
- [Caja Newly Wed clásica](https://github.com/Javiieer/angelion-tfs1.8/pull/94), recupera el aviso original sin consumir otra caja.
- [Ceiron: segundo addon Druid](https://github.com/Javiieer/angelion-tfs1.8/pull/95), conserva la cadena auténtica y el primer addon.
- [Assassin y Pirate: cuatro addons clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/96), preserva requisitos, intercambios y comercios.
- [Rotworm Stew y Hydra Salad](https://github.com/Javiieer/angelion-tfs1.8/pull/97), conserva efectos y recupera expresiones originales.
- [Chondur: addons Shaman](https://github.com/Javiieer/angelion-tfs1.8/pull/98), recupera los materiales auténticos y conserva el diálogo original.
- [Cofres clásicos de recompensa](https://github.com/Javiieer/angelion-tfs1.8/pull/99), recupera interacciones originales y conserva las misiones existentes.
- [Bozo: addons Jester clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/100), conserva los precios y materiales originales.
- [Destilería de ron](https://github.com/Javiieer/angelion-tfs1.8/pull/101), recupera la recogida de ron después de procesar la caña.
- [Simon: addons Beggar](https://github.com/Javiieer/angelion-tfs1.8/pull/102), conserva la compra original de la llave de Fibula.
- [Sandra: canje de frascos](https://github.com/Javiieer/angelion-tfs1.8/pull/103), entrega el boleto original y conserva las reglas del sorteo.
- [Hjaern: dos addons Norse clásicos](https://github.com/Javiieer/angelion-tfs1.8/pull/104), conserva los materiales originales y comercio.
- [Willie: misión de Rookgaard](https://github.com/Javiieer/angelion-tfs1.8/pull/105), conserva el trueque original y la tienda.
- [Ocho correcciones de jugabilidad clásica](https://github.com/Javiieer/angelion-tfs1.8/pull/106): Uzgod, Lee’Delle, Chester Kahs, Al Dee, Shirith, multiherramientas, escaleras y natación. Conserva recompensas, comercio y apariencia originales.
- [Billy: trueque de Rookgaard](https://github.com/Javiieer/angelion-tfs1.8/pull/107), recupera el intercambio original y conserva el comercio.
- [Seymour: trueque de la academia](https://github.com/Javiieer/angelion-tfs1.8/pull/108), conserva el casco original, las conversaciones y el comercio.
- [Cuatro tiendas: galletas clásicas](https://github.com/Javiieer/angelion-tfs1.8/pull/109), conserva los productos y precios originales.
- [Relojes y Roasted Dragon Wings](https://github.com/Javiieer/angelion-tfs1.8/pull/110), conserva las ofertas originales y recupera la expresión de la comida clásica.
- [Swolt y Filled Jalapeño Peppers](https://github.com/Javiieer/angelion-tfs1.8/pull/111), conserva el intercambio original y la expresión de la comida clásica.
- [Aldo](https://github.com/Javiieer/angelion-tfs1.8/pull/112), conserva la reparación original de soft boots y el comercio normal.
- [Primeras varitas y bastones](https://github.com/Javiieer/angelion-tfs1.8/pull/113), conserva los regalos clásicos y evita que se pierdan si falta espacio.
- [Runas de campo](https://github.com/Javiieer/angelion-tfs1.8/pull/114), restaura las ofertas distintas y sus precios originales.
- [Northern Fishburger](https://github.com/Javiieer/angelion-tfs1.8/pull/115), conserva el efecto clásico y su mensaje original.
- [Máquina elemental](https://github.com/Javiieer/angelion-tfs1.8/pull/116), restaura el aviso original al estar encendida y el efecto violeta de carga; conserva requisitos de misión y vocación.

- [Koshei: reloj solar y reinicio](https://github.com/Javiieer/angelion-tfs1.8/pull/51), combinación, apertura y reinicio mediante pruebas físicas.

- [Zao: cuatro transportes](https://github.com/Javiieer/angelion-tfs1.8/pull/52), traslados y rechazo seguro cuando la plataforma está ocupada.

- [Dark Shield: placa de escalera](https://github.com/Javiieer/angelion-tfs1.8/pull/53), activación y restauración comprobadas al pisar y salir.

- [Skjaar: compra segura de llave](https://github.com/Javiieer/angelion-tfs1.8/pull/54), no cobra ni deja la llave en suelo si no cabe.

- [Elvenhair Rope: inicio y entrega seguros](https://github.com/Javiieer/angelion-tfs1.8/pull/55), progreso y recompensas comprobados en los dos NPC.

- [Marina: intercambio seguro](https://github.com/Javiieer/angelion-tfs1.8/pull/56), cancelación efectiva y materiales conservados si no cabe la recompensa.

- [Oldrak: bendición segura del hacha](https://github.com/Javiieer/angelion-tfs1.8/pull/57), pago y cambio comprobados; conserva materiales si no cabe la recompensa o el cambio.

- [Daniel Steelsoul: entrega segura](https://github.com/Javiieer/angelion-tfs1.8/pull/58), evita perder la recompensa si el inventario está lleno.

- [Fibula: anillo de enano](https://github.com/Javiieer/angelion-tfs1.8/pull/59), registro de entrega al equiparse y prevención de recompensas duplicadas.

- [Ulala: productos y premio único](https://github.com/Javiieer/angelion-tfs1.8/pull/60), evita entregar materiales sin misión o repetir el premio.

- [Storkus: premio del rango final](https://github.com/Javiieer/angelion-tfs1.8/pull/61), conserva fichas, rango y experiencia si no cabe la recompensa.

- [Ghostly Knight: diálogo y confirmación](https://github.com/Javiieer/angelion-tfs1.8/pull/62), evita saltar el diálogo y consumir uvas sin una oferta válida.

- [Zoltan y Padreia: conversaciones independientes](https://github.com/Javiieer/angelion-tfs1.8/pull/63), evita que un jugador avance por el diálogo de otro.
- [Zalamon: diálogo y recompensa segura](https://github.com/Javiieer/angelion-tfs1.8/pull/64), respeta la cancelación y permite volver a reclamar cuando haya espacio.
- [Henricus: inicio y entrega segura](https://github.com/Javiieer/angelion-tfs1.8/pull/65), respeta la cancelación y entrega el agua bendita sin perderla al llenar el inventario.
- [Dreamer's Challenge: palanca de fichas](https://github.com/Javiieer/angelion-tfs1.8/pull/66), restaura la generación y el reinicio del mecanismo.
- [Children of the Revolution y Unnatural Selection](https://github.com/Javiieer/angelion-tfs1.8/pull/67), recupera el librero para Zalamon y la interacción del cristal en la etapa correcta.
- [Unnatural Selection: las once vistas](https://github.com/Javiieer/angelion-tfs1.8/pull/68), restaura el cráneo y sus once marcas de progreso.
- [Dreamer's Challenge: rompecabezas elemental](https://github.com/Javiieer/angelion-tfs1.8/pull/69), reconoce la runa de fuego y restaura el mecanismo tras cruzar.
- [Cathedral: seis palancas y cierre automático](https://github.com/Javiieer/angelion-tfs1.8/pull/50), restaura la apertura del portal y su cierre después del tiempo previsto.
- [Piano y cuatro versos](https://github.com/Javiieer/angelion-tfs1.8/pull/70), repara la lectura de versos y el acceso cuando se completan.
- [Zao: elevador de ida y vuelta](https://github.com/Javiieer/angelion-tfs1.8/pull/71), restaura ambos controles y sus destinos originales.

Estas integraciones ya forman parte de `main`. Los perfiles optativos no se activan automáticamente. El estado de los PR de migración mayores se puede consultar en [Pull requests](https://github.com/Javiieer/angelion-tfs1.8/pulls).

## ⚙️ Motor y estabilidad

- Guardado, reconexión, cierre y persistencia de objetos y personajes reforzados.
- Entrega de avisos de renta y operaciones de depósito comprobadas, conservando las mecánicas clásicas.
- 23 suites de regresión nativa en Release optimizada, pruebas repetidas de guardado y una prueba de juego con el mapa de Angelion en entorno aislado.
- La compilación y validación en ARM64 se realizan por separado antes de actualizar un servidor activo.

## 🚀 Puesta en marcha

### 1. Obtener el repositorio y preparar el mundo

**Requisitos:** Git, Python 3.11 o posterior, compilador C++ compatible con el motor y MySQL/MariaDB.

```bash
git clone https://github.com/Javiieer/angelion-tfs1.8.git
cd angelion-tfs1.8
python3 migration/install_world.py
```

En Windows, puedes utilizar `py -3 migration/install_world.py` en lugar de `python3`. Por defecto se instala el [mundo actualizado](artifacts/current/) con las apariciones de Carlos y Zirella. El instalador verifica las huellas, adapta las mayúsculas de siete nombres de NPC a los archivos XML de Linux y conserva los archivos que ya existen. En el perfil actual omite los grupos vacíos, adapta tres nombres de monstruos y reubica siete apariciones dentro del radio de su grupo. Usa una carpeta nueva si hay otra versión. Para reproducir el mundo donante en QA se puede usar `--original`.

**Perfil optativo de Yalahar:** en una instancia nueva de QA con los artefactos originales, `python3 migration/install_world.py --yalahar-spawns` genera únicamente dos apariciones adicionales (Azerus y Palimuth). Se verificaron las apariciones y los diálogos con el servidor nativo y el perfil Lua adaptado. Las coordenadas se apoyan en referencias públicas y son provisionales, no una reconstrucción histórica certificada. No se reemplaza un mundo ya creado ni se modifica el perfil predeterminado.

### 2. Compilar el servidor

| Sistema | Instrucciones |
| :--- | :--- |
| **Windows x64** | Visual Studio, C++ y vcpkg. Abre `vc18/theforgottenserver.sln` y compila en Release/x64. |
| **Linux / WSL** | Sigue los pasos de CMake y dependencias de la revisión fijada del motor. |

Consulta la [guía de compilación y arranque](docs/ARRANQUE-LOCAL.md) y el [README original del motor](README.mateuz.md#compilation) para los requisitos exactos.

### 3. Configurar una instancia de prueba

1. Crea una base **nueva y exclusiva de QA** e importa `schema.sql`.
2. Copia `config.angelion-qa.lua.dist` a `config.lua` y adapta los parámetros locales.
3. Arranca desde la raíz del servidor. El cliente 8.60 puede conectarse a `127.0.0.1:17171` (juego en `17172`).
4. Crea una cuenta de prueba y verifica login, movimiento, recompensas y reconexión.

> [!TIP]
> No utilices datos de jugadores reales ni una configuración de producción para validar la migración.

### Perfil optativo de migración

Si necesitas preparar otra instancia con los lotes de Lua adaptados, usa una carpeta de salida nueva y consulta primero las [decisiones y pruebas del perfil](docs/PRUEBAS-1.8.md).

```bash
python -m pip install lupa==2.9
python migration/prepare.py --output out/qa-nueva --angelion-scripts
```

El perfil utiliza el sistema NPC correspondiente a su configuración; no mezcles NPC XML y Crystal sin validar la compatibilidad.

El verificador del montaje optativo comprueba las 38 referencias NPC compartidas restantes, la implementación propia de Chantalle y el cierre de puertas con el hook de Zirella. La comprobación completa en un perfil generado desde las fuentes pasó (493 registros generados, además de los lotes previos). Esta prueba es de construcción y comprobación Lua, no una certificación de recorridos completos en juego.

## 📁 Organización del proyecto

| Directorio | Propósito |
| :--- | :--- |
| `src/`, `cmake/`, `vc18/` | Fuentes y proyectos de compilación del motor |
| `data/` | Datapack: NPC, criaturas, acciones, misiones y catálogo ClientID |
| `artifacts/` | Mapa comprimido, spawns, casas y fuentes del datapack original |
| `migration/` | Materialización del mapa y adaptación reproducible |
| `qa/` | Perfiles y pruebas de integración optativos |
| `docs/`, `licenses/` | Documentación, auditorías y atribuciones |
| `schema.sql` | Esquema MySQL/MariaDB sin datos de jugadores |

## 📖 Documentación

| Recurso | Qué contiene |
| :--- | :--- |
| [Arranque local](docs/ARRANQUE-LOCAL.md) | Compilación, base de datos, configuración y login |
| [Estado de la base](docs/ESTADO.md) | Auditoría inicial del mapa y límites conocidos |
| [Checklist de migración](docs/CHECKLIST-1.8.md) | Inventario y revisión de los scripts originales |
| [UID y AID](docs/CHECK-UID-AID.md) | Selectores y referencias del mapa |
| [NPC](docs/CHECK-NPC.md) | Revisión de personajes y ofertas |
| [Scripts](docs/CHECK-SCRIPTS.md) | Inventario de los Lua de origen |
| [Pruebas de QA](docs/PRUEBAS-1.8.md) | Decisiones y procedimientos de validación |
| [R7: alcance y reservas](docs/CAMBIOS-R7.md) | Avances y límites del perfil optativo |
| [R8: órdenes](docs/CAMBIOS-R8.md) | Rangos, documentos y límites del perfil optativo |
| [Integridad de ramas](docs/INTEGRIDAD.md) | Revisiones y procedencia |
| [Tutorial QA](qa/rook-zirella/README.md) | Preparación aislada del tutorial de Rookgaard |

## 🧪 Filosofía de desarrollo

- Mantener la jugabilidad clásica y restaurar las funciones originales.
- Comprobar cada reparación con personajes de QA, incluyendo casos válidos, rechazos y persistencia.
- Diferenciar una prueba aislada de un recorrido continuo y una integración de un despliegue.
- Versionar cambios por lotes, sin incorporar indiscriminadamente archivos legados.

## 🤝 Créditos y licencias

- **Angelion Global original:** [Giorox / AngelionOT-Repo](https://github.com/Giorox/AngelionOT-Repo).
- **Motor TFS 1.8, protocolo 8.60:** [Mateuzkl / Forgotten Server Downgrade](https://github.com/Mateuzkl/forgottenserver-downgrade-1.8-8.60).
- **Adaptación y mantenimiento:** [Javiieer](https://github.com/Javiieer).

Consulta las [revisiones fijadas de origen](upstream.json) y las licencias conservadas en `licenses/`. Se respetan las atribuciones de los proyectos originales.

---

<div align="center">

**ANGELION GLOBAL SERVER**  
_El espíritu de Tibia 8.60, misión a misión._

</div>


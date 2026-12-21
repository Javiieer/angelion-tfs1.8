# Pumin: cuatro burócratas Crystal

Lote optativo del datapack original de Angelion para TFS 1.8/8.60. No sustituye scripts nativos ni cambia el mapa. Conserva el diálogo y los storages del original. Origen: [AngelionOT-Repo, revisión fijada](https://github.com/Giorox/AngelionOT-Repo/tree/028bc7b6e7060204075641a397456662ee898dd6), [licencia](../../licenses/Giorox-GPL-3.0.txt).

## Instalación en QA

Copia el contenido de `data/npc/` dentro de `data/npc/` del servidor con `npcSystem="crystal"`, preservando la subcarpeta `scripts/angelion_legacy`. Si existe un archivo diferente, revisa el conflicto antes de sobrescribir. El mapa Angelion ClientID usa su `spawn.xml` original: no agregues spawns duplicados.

| NPC | Spawn |
|---|---|
| A Dead Bureaucrat 1 | 32737, 32282, 15 |
| A Dead Bureaucrat 2 | 32729, 32292, 15 |
| A Dead Bureaucrat 3 | 32737, 32268, 15 |
| A Dead Bureaucrat 4 | 32729, 32279, 15 |

## Prueba de diálogo en Astra (sorcerer)

Con un personaje QA sin progreso de formularios:

1. NPC 1: `hi → pumin → nombre → sorcerer → visit pumin`. Registra el trámite (356 = 0).
2. NPC 3: `hi → pumin → nombre → sorcerer → 145`. Pide el 411 antes de entregar el 145.
3. NPC 4: `hi → pumin → nombre → sorcerer → 356`. Pide el 145 antes de entregar el 356.
4. NPC 1: `hi → 411 → no`. Autoriza pedir el 287; no entrega el 411.
5. NPC 2: `hi → 287`. Entrega el 287.
6. NPC 1: `hi → 411 → yes`. Entrega el 411.
7. NPC 3: `hi → 145`. Entrega el 145.
8. NPC 4: `hi → 356`. Entrega el 356.
9. NPC 1: `hi → 356`. Registra la aprobación final; los storages 287, 411 y 145 quedan en 1, y 356 en 2.

Se verificaron esas conversaciones en la instancia TFS 1.8 local y la persistencia en MariaDB tras cerrar sesión. Entre las pruebas se reposicionó al personaje QA estando desconectado. Esto verifica los diálogos y la progresión, no el recorrido natural, la entrada física al dominio ni el resto de la quest.

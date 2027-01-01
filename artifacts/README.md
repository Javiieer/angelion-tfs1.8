# Mundo de Angelion

El instalador usa por defecto los tres archivos de [current](current/). El OTBM descomprimido tiene 95 400 529 bytes y SHA-256 `4e1ac1d926aeab37e18ecf420b7e89454844f6f33fa213e503bafe428a42745b`. Los XML conservan los bytes del editor. Durante la instalación se ajustan nueve referencias de NPC en spawn.xml para que coincidan con los nombres de archivo. El mapa y house.xml se instalan sin cambios.

Los archivos de la raíz se conservan para la conversión histórica y los perfiles de QA `--original` y `--yalahar-spawns`.

## Mapa ClientID original

\`Angelion-ClientID.otbm.xz\` es el mapa de Giorox con los IDs de tipos de ítems reescritos a ClientID para Mateuzkl. Al descomprimirlo, el OTBM debe dar SHA-256 \`e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc\`.

Las coordenadas, AID, UID, towns y referencias de XML se preservan. \`spawn.xml\` y \`house.xml\` se usan tal como vienen del donante. El script \`migration/prepare.py\` coloca los tres archivos en \`data/world/\`. Esta comprobación es estructural, no prueba que el mapa o los scripts funcionen en el juego.

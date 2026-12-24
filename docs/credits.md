# Créditos y licencias

CC0 preferente. Se aceptan licencias que permitan usar los assets en un juego publicado gratis (itch.io); anotar aquí las restricciones. Comprobar la licencia en la página de cada pack antes de añadirlo.

## Tileset en uso

| Pack | Autor | Licencia | Notas |
|---|---|---|---|
| Basic House Interior (`assets/tilesets/CGS_RU_HouseFree.zip`) | [CreativaStudio](https://CreativaStudio.itch.io) | Propia (License.txt): uso comercial y no comercial | **Crédito obligatorio** a CreativaStudio. Prohibido redistribuir o vender, modificar con fines comerciales y usar en NFT. Repo privado. |
| Rural FREE (`assets/tilesets/CGS_Rural_FREE.zip`) | CreativaStudio (CGS) | **Pendiente**: el zip no trae licencia; confirmar en su página de itch.io | Mismo formato |

Formato: tiles de 48×48 en formato RPG Maker MV/MZ (autotiles A2, A5, B y charsets). Hay que convertirlos a TileSet de Godot.

## Descartados / alternativas

| Pack | Autor | Licencia | Uso |
|---|---|---|---|
| [16x16+ Robot Tileset](https://0x72.itch.io/16x16-robot-tileset) | 0x72 | CC0 | Mundo tecnológico + 9 robots (16×32) |
| [Sci-Fi Facility Asset Pack](https://opengameart.org/content/sci-fi-facility-asset-pack) | HaywardMorihara / murphysdad | CC0 | Interiores 16×16, ordenadores animados (base, gimnasios) |
| [Warped Top-Down Tech Lab](https://opengameart.org/content/warped-top-down-tech-lab) | ansimuz | CC0 | Laboratorio tecnológico visto desde arriba |
| [Warped Top-Down Tech Lab 2](https://opengameart.org/content/warped-top-down-tech-lab-2) | ansimuz | CC0 | Ídem (revisar el tamaño del tile: 16 o 32) |
| [Hexany's Monster Menagerie](https://hexany-ives.itch.io/hexanys-monster-menagerie) | Hexany Ives | CC0 | Criaturas 32×32 en 1 bit (recolorear) |
| [Tiny Town](https://kenney.nl/assets/tiny-town) | Kenney | CC0 | Mundo / regiones |
| [Tiny Dungeon](https://kenney-assets.itch.io/tiny-dungeon) | Kenney | CC0 | Interiores (gimnasios), jugador |
| [Tiny Creatures](https://clintbellanger.itch.io/tiny-creatures) | Clint Bellanger | CC0 | Criaturas (más de 100 monstruos, compatible con los Tiny de Kenney) |
| [Tiny fantasy RPG/strategy](https://chaoswitchnikol.itch.io/tiny-rpgrts) | ChaosWitchNikol | CC0 | Alternativa para el mundo y monstruos |
| [UI Pack](https://kenney.nl/assets/ui-pack) | Kenney | CC0 | Interfaz |

## En uso

| Recurso | Origen | Notas |
|---|---|---|
| `assets/tilesets/extracted/` (CGS_Rural_A5, CGS_RuralB, CGS_RuralCSpr, CGS_Urban_A2) | CreativaStudio, pack Rural FREE | PNG extraídos **sin modificar** con `tools/extract_tiles.sh`. Crédito en el pie de la pantalla de título ("Tiles: CreativaStudio"). Licencia del pack aún por confirmar (ver arriba). |
| `assets/art/placeholder/` (criaturas, personajes, hierba alta, puerta) | Propio | Generados por código con `tools/sprites/placeholders.py`; placeholders hasta decidir el estilo. |

## Audio (candidatos, pendiente de elegir)

Estilo buscado: música tipo GBA/DS (orquestal sampleado, no chiptune puro).

| Pack | Licencia | Notas |
|---|---|---|
| [RPG Music Pack (David Vitas)](https://80.lv/articles/add-the-style-of-old-jrpgs-to-your-game-with-this-free-music-pack) | CC-BY | Pueblo, mapa, combate, victoria, jefe |
| [GBA Free Music Asset Pack Sampler (Beatscribe)](https://beatscribe.itch.io/gba-free-music-asset-pack) | CC0 | Pensado para GBA; .it y .wav |
| [16-bit Free Music (itch.io, tag 16-bit)](https://itch.io/game-assets/free/tag-16-bit/tag-music) | varias | Hay un pack CC0 de 28 temas estilo SNES |
| [16-bit (J)RPG Free Music Pack](https://graysoft.dev/3d/_/16-bit-j-rpg-free-music-pack-oga-16-bit-jrpg-.html) | CC (según archivo) | Revisar licencia de cada tema |
| [512 Sound Effects (8-bit)](https://opengameart.org/content/512-sound-effects-8-bit-style) | CC0 | Efectos (retro, revisar si encajan) |

Descartados: soundfonts de GBA/DS (casi todos extraídos de juegos comerciales).

## Arte propio

- `assets/art/tiles/roofs.png` (`tools/sprites/roofs.py`): tejados propios del diseño anterior con CreativaStudio; el pueblo ya no los usa.

## Tilesets del pueblo: Tuxemon (en uso)

- `assets/tilesets/tuxemon/` (`core_buildings`, `core_outdoor`, `core_outdoor_nature`, `core_outdoor_water`, `core_city_and_country`, `core_indoor_floors`, `core_indoor_walls`, `core_set_pieces`): tilesets 16x16 del proyecto Tuxemon, https://github.com/Tuxemon/Tuxemon (commit en `assets/tilesets/tuxemon/SOURCE_COMMIT.txt`).
- Licencia: **CC-BY-SA 4.0**. Autores por sección en `assets/tilesets/tuxemon/ATTRIBUTIONS.md` ("Core Outdoor", "Core Outdoor Nature", "Core Outdoor Water", "Core Buildings", "Core City and Country").
- Se usan sin modificar (solo se cargan como atlas en tiempo de ejecución, escalados x3). La condición ShareAlike afecta a las versiones modificadas de esos tiles: cualquier modificación debe publicarse con CC-BY-SA 4.0.
- Los packs de CreativaStudio siguen en el repositorio pero el pueblo ya no los carga.

Generado por código en `assets/art/` (licencia del proyecto): criaturas, jugador y 4-5 NPC (estilo RPG clásico de criaturas, paleta del pack), tejados simples recoloreados (si el pack no trae), hierba alta, equipos de red, iconos e interfaz.

## Criaturas y personajes de Tuxemon (en uso)

Fuente: [github.com/Tuxemon/Tuxemon](https://github.com/Tuxemon/Tuxemon) (commit en `assets/tilesets/tuxemon/SOURCE_COMMIT.txt`). Importados con `tools/sprites/import_tuxemon.py` (solo recorte, sin redibujar). Los recortes son obras derivadas: se comparten con la misma licencia.

| Nuestro nombre | Original | Autor | Licencia |
|---|---|---|---|
| Cablorm | Tumbleworm | tamashihoshi | CC-BY-SA 4.0 |
| Wavolt | Arthrobolt | josepharaoh99 | CC-BY-SA 4.0 |
| Framix | Bolt (Nut & Bolt) | TacoBot | Dominio público (CC0) |
| Routron | Hydrone | josepharaoh99 | CC-BY-SA 4.0 |
| Jugador | Girl 1 Sprite (girl1) | josepharaoh99 | CC-BY-SA 4.0 |
| Profesor | Professor Sprite (professor) | Kurt Stine | CC-BY-SA 4.0 |
| Coilith | Legko (legko) | Sanglorian | CC-BY-SA 4.0 |
| Técnico del gimnasio | Professor Sprite, variante de color (professor_blue) | Kurt Stine | CC-BY-SA 4.0 |
| Vera | Professor Sprite, variante de color (professor_fiery) | Kurt Stine | CC-BY-SA 4.0 |
| Vecina | Tennis Ace Trainer (tennisplayer) | Sanglorian | CC-BY-SA 4.0 |
| Vecino | Boss Sprite (boss) | josepharaoh99 | CC-BY-SA 4.0 |

No usar `pythwire` (sin autor en los créditos de Tuxemon) ni `mk01_beta` (sin licencia explícita).
No usar `adventurer` (se llamaba `red_*.png` y no tiene autor en los créditos de Tuxemon) ni `shopassistant` (dos entradas contradictorias).

La pantalla **Créditos** del juego lee `data/credits.json`, que se genera con `tools/build_credits.py`. Al añadir un sprite o un tileset hay que apuntarlo aquí y en ese script.

**No se publican** (excluidos de la exportación en `export_presets.cfg`): los packs de CreativaStudio y los placeholders. `tools/package_itch.sh` se detiene si aparecen.

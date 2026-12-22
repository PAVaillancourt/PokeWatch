# PokeWatch
Pokemon-themed watchface for Garmin smartwatch

![alt text](wild_pokemon_appears.png "Watchface screencap 1")

## Project layout

- `source/` – watch face code. `Pokedex.mc` lists the pokemon, `Rules.mc` holds the game rules, `tests/` their unit tests.
- `source-layout/<screen>/Layout.mc` – pixel positions for each screen size, picked at build time by `monkey.jungle`.
- `data/` – resource definitions (bitmaps, fonts, pokemon data, settings, strings).
- `resources/` – the images and fonts themselves. **Not versioned**: they are Nintendo assets. Put your copy there before building.

## Adding a pokemon

1. Put the sprite in `resources/drawables/` and declare it in `data/drawables.xml`.
2. Add its name, level and position offset to `data/pokedex.xml`.
3. Add its two resource ids to the right list in `source/Pokedex.mc`.

Only the opponent and the player's pokemon on screen are loaded in memory, so adding pokemon barely changes memory use.

## Checks and tests

- `tools/check.py` – fast checks, no simulator: every drawn string has its glyphs, text fits every layout, sprites keep their outlines and reds, every device has a layout, the pokedex and settings agree, versions match. Run it after any change to fonts, sprites, layouts, pokedex or the manifest.
- `tools/test.sh [size]` – Monkey C unit tests (`source/tests/`) in the simulator: levels, opponent choice, clock, health bars, pokedex loading, timer and battle reset.
- `tools/sim.sh [size|all]` – runs the face in the simulator for one screen size, or all of them.

`tools/check.py` runs before every push once the hook is enabled (once per clone):

```
git config core.hooksPath tools/hooks
```

Before a release, also run `tools/test.sh` and bump the version in both `manifest.xml` and the `AppVersion` property (`data/properties.xml`).

# PokeWatch
Pokemon-themed watchface for Garmin smartwatch

![alt text](wild_pokemon_appears.png "Watchface screencap 1")

## Project layout

- `source/` – watch face code. `Pokedex.mc` lists the pokemon.
- `source-layout/<screen>/Layout.mc` – pixel positions for each screen size, picked at build time by `monkey.jungle`.
- `data/` – resource definitions (bitmaps, fonts, pokemon data, settings, strings).
- `resources/` – the images and fonts themselves. **Not versioned**: they are Nintendo assets. Put your copy there before building.

## Adding a pokemon

1. Put the sprite in `resources/drawables/` and declare it in `data/drawables.xml`.
2. Add its name, level and position offset to `data/pokedex.xml`.
3. Add its two resource ids to the right list in `source/Pokedex.mc`.

Only the opponent and the player's pokemon on screen are loaded in memory, so adding pokemon barely changes memory use.

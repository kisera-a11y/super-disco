# Seasonal art

Put seasonal versions of sprites in a folder per season, using the same file
name as the normal sprite:

    assets/sprites/seasons/summer/grass.png
    assets/sprites/seasons/fall/tree_round.png
    assets/sprites/seasons/winter/bush.png

The game uses a seasonal sprite when one exists, and otherwise tints the
normal sprite with `SEASON_TINT` in `scripts/game_state.gd`.

Most of these are cut from `art/source/seasons_sheet.png` by
`tools/slice_seasons.py` (run it again after changing a box there).

The ground (`grass`, `dirt` for roads and paths, `soil_dry` and `soil_wet`
for tilled soil) is cut from the four ground atlases in `art/source/ground/`
by `tools/slice_ground.py`, which also makes them repeat without seams.

Sprites that change with the seasons: `grass`, `dirt`, `soil_dry`, `soil_wet`, every `tree_*`, `sapling`,
`bush`, `bush_round`, `flowers_a`, `flowers_b`, `flower_bush`, `rock_big`,
`rock_mid`, `rock_small`, `stump`, `fence_post`, `fence_rail`, `gate_open`,
`gate_closed`, `wall_post`, `wall_rail` and `pond`.

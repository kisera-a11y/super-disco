# Seasonal art

Put seasonal versions of sprites in a folder per season, using the same file
name as the normal sprite:

    assets/sprites/seasons/summer/grass.png
    assets/sprites/seasons/fall/tree_round.png
    assets/sprites/seasons/winter/bush.png

The game uses a seasonal sprite when one exists, and otherwise tints the
normal sprite with `SEASON_TINT` in `scripts/game_state.gd`.

Sprites that change with the seasons: `grass`, every `tree_*`, `sapling`,
`bush`, `bush_round`, `flowers_a`, `flowers_b` and `flower_bush`.

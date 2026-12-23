# Super Disco Farm: technical overview

A snapshot of how the project is built, for planning design, art and
development. Written on 2026-12-22, at commit `7ca679a` on branch
`claude/dreamy-franklin-uzcxcf` of `kisera-a11y/super-disco`. The code is about
10,500 lines of GDScript, and 484 automated checks pass.

The most important point for planning the art is in section 10: **the game has
no single pixel scale yet.** That should be settled before more assets are made.

## 1. Godot version
- **Godot 4.3 stable**, using the **GL Compatibility** renderer (OpenGL 3 / WebGL 2), so it can also run in a web browser.
- The only plugin-like piece is one autoload, `Game` (`scripts/game_state.gd`). There are no add-ons, and it's all GDScript (no C#).

## 2. Resolution and viewport
- **Viewport:** 960×640 (3:2), with stretch mode `canvas_items`, so it scales to fit the window.
- **Filtering:** nearest-neighbour by default, which keeps pixel art crisp.
- **Camera:** a Camera2D with no zoom (1:1). Outdoors it follows the player and stops at the edges of each map. Indoors it's fixed.
- **HUD:** a top bar 28 px tall and a hotbar 62 px tall, both drawn over the play area.

## 3. Tile size
- **Logic grid: 32×32 px** (`TILE := 32`). Tilling, watering, crops, fences and building footprints all snap to it.
- **The farm map is 60×40 tiles** (1920×1280 px).
- **The farm's terrain is on TileMapLayers** (`scripts/farm_terrain.gd`), built from the tile map in `scripts/farm_layout.gd` (one character per tile). Water, dirt paths and cobblestone are on a dual grid (shifted half a tile, 16 edge shapes × 4 variations); cliffs, stairs and bridges are on a normal grid; waterfalls are animated sprites. Grass is still one repeating texture underneath. See `docs/farm_stage_a.md`.
- **Ground tiles** (grass, dirt, dry and watered soil) come from the four seasonal ground atlases in `art/source/ground/`, cut by `tools/slice_ground.py` and made to repeat without seams. Grass and dirt are 64×64 (two tiles across); soil is 32×32. `tools/make_farm_terrain.py` makes the farm's terrain tiles from the same atlases; its edge pieces are generated stand-ins until matching edge tiles are drawn.
- **The town uses a 12 px grid,** but only for walking and pathfinding (details in section 7).

## 4. Character sprite sizes (game pixels, drawn at 1×)
| Sprite | Size |
| --- | --- |
| Farmer frames | about 27–48 × 46–52 (typically 32×47). Every frame faces right; left is a mirror. |
| Townsfolk (Lila, Tessa, Ronan, Ardan) | about 30×50 |
| Bandits / Shade | 38×48 |
| Cow / horse | 42×32 / 58×48 |
| Portraits (dialogue, battle) | about 131–151 × 150 |
| Battle foes | 26–38 px source art, shown 3–3.4× larger on the battle screen |

## 5. Player movement and animation
- **Physics:** the player is a `CharacterBody2D` moving freely in 8 directions with `move_and_slide`, not tile-locked. Walking speed is 140 px/s.
  - Running is ×1.6, riding a horse ×2, and holding the shield up ×0.5.
  - The dodge roll lasts 0.35 s with a 0.7 s cooldown.
  - Knockback is added to the velocity.
- **Animation:** there's no AnimatedSprite or AnimationPlayer. A single `Sprite2D` has its texture swapped from a data table.
  - `tools/slice_player.py` cuts `art/source/player_sheet.png` into 269 PNGs in `assets/sprites/player/`.
  - It also generates `scripts/player_frames.gd`. That file has `FRAMES` (each frame with its foot anchor point) and `ANIMS` (each animation's frame list, frames per second and looping).
  - Example animations: `idle_down`, `walk_side`, `run_up`, `hoe`, `slash`, `bow`, `fish_bite`.
- **Weapons and shields:** they're separate sprites positioned at a hand point stored for each frame. Iron and gold tool swings use recoloured copies of the frames, made by `tools/tool_frames.py`.
- **Known gaps:**
  - Standing, walking and running in all four directions use the new design (`walk4_*`, from `art/source/player_walk_4dir.png`). His actions are still mostly the older design, so he changes look when he swings a tool or weapon sideways or upward, sits, rides and so on. The new-design actions are front-facing only, and cover the hoe (`front_hoe_*`), the sword slash (`front_sword_*`, swords only) and the shield (`front_shield_*`), each from its own sheet in `art/source/player_front_*.png`. `tools/slice_player.py` scales them all to match the walk (table `FRONT_SHEETS`). `art/source/player_front_plan.png` is the planned full set.
  - Other tool and weapon actions are drawn only from the side.
  - No shield-holding frames.
  - Only one horse colour.

## 6. Farming tiles and seasons
- **Farm data:** `farm.gd` keeps a dictionary keyed by grid cell: `{tilled, watered, crop, age}`. It draws soil and crops itself in `_draw()`, using `soil_dry`/`soil_wet` (32×32) and `crop_<name>_<0-4>`.
- **Where you can till:** any open grass tile in `farm_layout.gd` (`.` and the tiles under trees and rocks), except under fences and buildings. The mallet flattens soil back to grass.
- **Each night:** watered crops grow one stage and the watering resets. Crop data (days to grow, seasons, prices) is in `Game.CROPS`.
- **Calendar:** four seasons of 28 days. When a season changes, crops that can't grow in it wither.
- **Seasonal art:** `Game.season_texture(name)` looks for `assets/sprites/seasons/<season>/<name>.png` first, then falls back to the base sprite.
  - Sprites marked as seasonal have their texture swapped when the season changes.
  - Sprites without seasonal art get a stand-in look from `shaders/season.gdshader` (tint, faded colour, snow).
  - This means new seasonal art can be added just by dropping in files with matching names.

## 7. The town
- **Map:** the town is one **painted map**, built from `art/source/town_concept.png` (a 1536×840 concept painting) and scaled ×1.5 to a 2304×1260 ground image (`assets/maps/town_map.png`).
- **Walking:** `assets/maps/town_walk.png` (192×105, one pixel per 12 px cell) marks where you can walk. Walls are built from it, and an `AStarGrid2D` lets townsfolk and bandits find their way around.
- **Generated layout:** `tools/build_town.py` holds every town coordinate (doors, stalls, chests, canopies, raid entry points). It writes `scripts/town_layout.gd` and the building cut-outs (`townmap_*.png`), so buildings can be shown wrecked.
- **Where maps sit:** everything is in one scene at different positions. The town is at (0, 1700), the wilds at (2600, 1700), and the interiors from x = 2000. Walking off a map edge teleports you between them.
- **Interiors:** room art cut from `town_sheet.png`, shown at about 3× scale, with collision boxes set by hand.
- **Swapping in new art:** separate tiles or buildings can replace parts of the painting one at a time.

## 8. Combat
**What works now:**
- **On the farm:** real-time combat. Weapon arcs, the bow, the shield, the roll, a 3-hit combo, knockback, and thieves stealing crops and breaking fences.
- **In the wilds and during town raids:** turn-based JRPG battles (`battle.gd`, with data in `battle_data.gd`).
  - **Starting:** touching a foe starts a battle. Hitting it first gives you a free round; being caught from behind gives the foes one.
  - **Commands:** Attack, Skill, Item, Defend and Run. Turns go in order of speed, and each weapon gives a skill.
  - **Items:** food from the farm heals.
  - **Progress:** experience and levels (up to 30); gear adds stats.
  - **Losing:** game over, then load your last save.
  - **Party:** the system supports up to three members. Comrades are added with the story effect `"join"`.

**Still to do:**
- Story-triggered or boss battles, including fights you can't run from.
- Real comrades with their own data and portraits.
- Battle art: foe sprites (the current ones are stand-ins) and backdrops (currently a blurred screenshot).
- Status effects, MP-style magic and enemy variety.
- Balancing.
- Sound and music, which the game doesn't have anywhere yet.
- Gating the wilds behind the story.

## 6b. Environment art library (ENV-001)
- **Where it lives now:** the ground art library lives in `assets/env/env001/`. Only the environmental test scene (`scenes/env_test.tscn`, `scripts/env_test.gd`) uses it; the playable farm doesn't yet.
- **How the ground is built:** `scripts/ground_layers.gd` uses a half-tile **dual grid**:
  - each display tile picks one of 16 shapes from its four corners (top-left 1, top-right 2, bottom-left 4, bottom-right 8);
  - materials are stacked in a fixed order;
  - each layer runs under the layers above it, so no gaps show.
- **Lookup and checksums:** `scripts/env_library.gd` finds the files and lists the checksum of every supplied file.
- **Approved baseline:** spring grass and dirt, recorded in `docs/env_baseline_spring.md`.
- **Next art:** Batch 3 (cobblestone and soil) is specified in `docs/env_batch3_requirements.md`. Soil will become a dual-grid material; gameplay cells and saves don't change.
- **Validation:**
  - `tests/smoke_test.gd` checks every supplied sheet: size, checksum, edge brightness and detail, joins, variations, grid lines, and transition order, alpha and neighbours.
  - `ENV_VERIFY=1` in the test scene compares a rendered frame with the source PNGs, pixel by pixel.
  - Reports and history are in `docs/development_log.md`.

## 6c. Natural rock library (ENV-002 R1, approved)
- **Where it lives:** `assets/env/env002/rocks/`, holding sprites, atlases, shadows, tuft-free variants, `manifest.json` and `shadow_manifest.json`. The approval record is `docs/env002_r1_approved.md`.
- **Who uses it:** only the rock validation scene (`scenes/rock_test.tscn`, `scripts/rock_test.gd`); the playable farm doesn't yet.
- **The library script,** `scripts/rock_library.gd`, holds the checksums and:
  - reads both manifests;
  - places a rock at its origin, so Y-sort works at its base;
  - gives every rock but debris a capsule footprint along its base;
  - builds shadows as plain sprites, drawn on a layer under the Y-sorted objects.
- **Validation:** `tests/smoke_test.gd` checks the files, alpha, origins, footprints, shadows and tuft-free variants. It also walks a farmer into every rock from all sides.
- **Accepted limitation:** a few nearest-neighbour resize artifacts, listed in `KNOWN_ROCK_DEFECTS`.
- **Next:** ENV-002 R2 (destructible rocks). Mining, resource drops and destruction aren't built yet.

## 6d. Destructible rocks and minerals (ENV-002 R2, in review)
- **Where it lives:** `assets/env/env002/r2/`, holding 7 atlases and `manifest.json`, both exactly as supplied. The report is `docs/env002_r2_destructible.md`.
- **Who uses it:** only the test scene (`scenes/env002_test.tscn`); the playable farm doesn't yet.
- **Data:** `scripts/mineral_data.gd` holds every tunable number: health, the mallet level needed, drops, display scale, respawn days, mineral values and rarity.
- **Scripts:**
  - `scripts/destructible_library.gd` reads the manifest;
  - `scripts/destructible_rock.gd` is the reusable deposit, with five states;
  - `scripts/deposit_field.gd` manages placement, reach, strikes, drops, days and saving.
- **Mining:** with the mallet. `player.smash()` schedules one strike for the impact frame when a deposit field is attached.
- **Saving:** mined minerals are kept in `Game.minerals`. Deposit states save through `save_system.gd` when the scene has a deposit field.
- **Validation:** `tests/smoke_test.gd` (`_r2_checks`). Art defects are listed in `KNOWN_R2_DEFECTS`.

## 6e. Natural rock destruction (ENV-002 R3-A3 in the playable farm; R3-A2 and R3-A archived)
- **Farm rocks:**
  - `scripts/rock.gd` draws R3-A3 frames at the R1 origin, with the R1 footprint, plus R1 shadows in `main.rock_shadows`.
  - `scripts/quarry.gd` gives each spot a fixed kind (`VARIANTS`), measures mallet reach to the footprint edge, keeps rubble until morning, and supplies raider obstacle tiles.
  - The mallet's blow lands on the impact frame (`player.pending_strike`).
  - Physics layer 16 is ground clutter (debris and rubble): checked by the hoe, fences and buildings, never walked into.
  - Saves store each rock's kind, stage and blows, plus `rock_rubble`.
  - Report: `docs/env002_r3a3_farm_integration.md`.
- **R3-A3:**
  - **Where it lives:** `assets/env/env002/r3a3/`.
  - **How it's made:** `tools/r3a3_cleanup.py` applies the 23-pixel cleanup to R3-A2.
  - **Library and scene:** the default set in `r3a_library.gd` and the validation scene.
  - **Tests:** strict, and they check that it differs from R3-A2 only at the logged pixels.
- **R3-A2:**
  - **Where it lives:** `assets/env/env002/r3a2/`.
  - **Report:** `docs/env002_r3a2_destruction.md`.
  - **Library:** `scripts/r3a_library.gd` holds both sets; `use()` picks one.
  - **Validation scene:** defaults to R3-A2; `R3A_SET=r3a` shows R3-A.
  - **Tests:** strict for R3-A2; R3-A's defects stay report-only.
- **Where it lives:** `assets/env/env002/r3a/`, holding 17 sheets of five 112×112 stages each (origin 56, 104), plus `manifest.json`, all as supplied. The report is `docs/env002_r3a_destruction.md`.
- **Who uses it:** only `scenes/r3a_test.tscn`. The farm, R1, R2 and mining don't.
- **The library script,** `scripts/r3a_library.gd`, builds a rock in any stage using the R1 body, footprint and shadow:
  - rubble turns collision off;
  - its shadow is the R1 shadow, shrunk and faded.
- **Validation:** `tests/smoke_test.gd` (`_r3a_checks`). Art defects are listed in `KNOWN_R3A_DEFECTS`.

## 9. Folders and naming
```
scenes/        main.tscn (game), title.tscn (start scene); everything else is built in code
scripts/       one script per system (main, player, farm, town, battle, story, save_system...)
               *_data.gd = editable data (story, townsfolk, battle); *_layout.gd / player_frames.gd = generated
assets/sprites/<name>.png        flat folder, lowercase_snake_case
assets/sprites/player/<anim>_<n>[_iron|_gold].png
assets/sprites/seasons/<season>/<same name as base sprite>.png
assets/sprites/foes/<foe_id>.png
assets/maps/   town_map.png, town_walk.png
assets/env/env001/<season>/ground_<material>_<season>.png (128x32, 4 variations), blend_<material>_<season>.png (512x128)
assets/env/env002/rocks/sprites|shadows|tuft_free/<category>_<nn>.png, atlases/<category>.png, manifest.json, shadow_manifest.json
assets/env/env002/r3a/sheets/<rock id>.png (5 stages of 112x112), manifest.json   (R3-A, superseded)
assets/env/env002/r3a2/sheets/<rock id>.png, manifest.json                         (R3-A2, superseded)
assets/env/env002/r3a3/sheets/<rock id>.png, manifest.json, cleanup_r3a3.json      (R3-A3, current candidate)
assets/env/env002/r2/atlases/<atlas>.png, manifest.json   (regions "<family>_<state 01-05>", keyed "<atlas>/<id>")
assets/sfx/rock_<hit|clang|break>.wav   (optional; none yet)
art/source/    original sheets; never loaded by the game, only cut up by the tools
tools/         Python slicers/generators + Godot screenshot scenes
tests/         smoke_test.tscn (headless, 768 checks)
docs/          screenshots used by README.md, and this overview
```
Name prefixes: `crop_<crop>_<stage>`, `npc_<id>_<down|up|side|walk>`, `portrait_<id>`, `interior_<room>`, `tool_<tool>[_iron|_gold]`, `weapon_<id>`, `shield_<id>`, `seeds_<crop>`, `produce_<item>`, `fish_<id>`, `animal_<kind>`, `townmap_<building>`.

Sprites are referenced by file path, either directly or through a data table. A new asset therefore needs to use the expected name, or the table needs a one-line change.

## 10. Limitations and decisions to know about
1. **Mixed pixel scales: the most important point for art.**
   - **The mix now:** the characters and farm objects are about 1:1, the town painting is ×1.5, and the interiors are about ×3.
   - **Effect:** pixel sizes vary between areas, and the town and interiors look softer than the characters.
   - **Proposed standard for new art:** 32×32 tiles, characters about 32×48, everything drawn at 1:1. Square tiles can be swapped in a bit at a time.
2. **The world is built in code, not in the editor.** The farm's terrain is on TileMapLayers, but they're filled from a text map in `farm_layout.gd` at start-up, not painted in the editor. The town is still the painted concept. The scene files hold almost nothing, so a level designer can't place things in the Godot editor yet.
   - Per-area scenes would be a sizeable refactor, but worth doing before building many more areas.
3. **One large scene.** The farm, town, wilds and every interior are loaded all at once, and `main.gd` is 1,577 lines. That's fine at this size, but it should be split into a scene per area before the map grows much more.
4. **State storage.**
   - All game state lives in the `Game` autoload, and saving copies its variables.
   - Saves are Godot binary variant files (`store_var`) in `user://saves`, with 3 slots, not JSON. If the save format changes, older saves will need converting.
5. **Art made by scripts.** Sprites are cut from AI-style sheets at hard-coded pixel boxes. Regenerating a sheet means updating its cutting boxes. Several stand-ins are drawn by scripts (fish, foes, the recoloured tool tiers).
6. **Input.** Keyboard, Xbox, PlayStation and Switch controllers are supported, plus the mouse in the inventory and battles. The other menus have no mouse support yet.
7. **No audio** of any kind.
8. **Font.** The default font is missing some symbols (✕○□△ and most arrows), so on-screen hints use words instead.
9. **Testing.** Logic is covered by one headless smoke test. Visuals are checked through staged screenshots, and none of it has been played with a keyboard or controller.

## Next milestone
**Lock the art spec and move the world to editor-built areas, before producing more content.** In order:
1. **Set the art standard:** tile size, character size and the 1:1 scale.
2. **Convert the farm to a `TileMapLayer`** with a terrain set, and give each area (farm, town, wilds, interiors) its own scene that loads when you travel there.
3. **Add the first story-driven adventure slice:**
   - a story beat that opens the wilds;
   - a boss battle you can't run from;
   - the first comrade joining your party;
   - real art for the foes and battle backdrops.

Step 3 is what turns the systems built so far into the story planned for the
game. Steps 1 and 2 stop new art and areas from having to be redone later.

# ENV-002 R3-A3: Production Integration (implementation report)

**Status:** integrated into the playable farm. 768 of 768 automated checks pass, on two full runs. Waiting for approval; the next asset collection hasn't been started.

**Art:** R3-A3 is the canonical natural rock destruction set, used exactly as approved.
- **No PNG modified:** the sheets in `assets/env/env002/r3a3/` match their checksums.
- **Unchanged:** the R2 mineral deposits.
- **Kept for archive:** R3-A, R3-A2 and the old farm rock sprites.

## 1. What changed in the game

### The rocks themselves

The farm's 21 rock spots (the `o` tiles of the farm layout) now hold the approved R1 natural rocks.
- **All 17 kinds appear.**
- **Each spot always holds the same kind,** listed in `quarry.gd` (`VARIANTS`). A rock that surfaces again overnight is the same kind.
- **Where each size goes:** I chose this, without changing the layout.
  - **The 9 largest** (boulders, large rocks, clusters, mossy_02) are on open ground.
  - **The small and medium rocks, and debris_04,** are among the young trees of the overgrown south-east. Some spots there are a single tile apart.
  - **Repeats:** medium_01, medium_03, small_01 and small_02 appear twice, filling the 21 spots.

| Spot | Rock | | Spot | Rock | | Spot | Rock |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 (44,6) | cluster_04 | | 7 (29,30) | cluster_03 | | 14 (42,32) | medium_04 |
| 1 (53,7) | boulder_01 | | 8 (37,30) | medium_02 | | 15 (46,32) | debris_04 |
| 2 (10,15) | boulder_02 | | 9 (40,30) | medium_03 | | 16 (37,33) | medium_01 |
| 3 (26,16) | large_02 | | 10 (25,31) | medium_01 | | 17 (42,33) | small_01 |
| 4 (2,18) | mossy_02 | | 11 (38,31) | small_01 | | 18 (37,34) | small_02 |
| 5 (35,19) | cluster_02 | | 12 (44,31) | mossy_01 | | 19 (44,35) | medium_03 |
| 6 (55,24) | large_01 | | 13 (38,32) | small_02 | | 20 (40,36) | cluster_01 |

### Drawing and collision (`scripts/rock.gd`, rewritten)

- **Look:** the R3-A3 frame, drawn at the R1 origin (56, 104) on the spot's base point, so the intact stage is the approved R1 sprite pixel for pixel.
- **Drawing order:** each rock is Y-sorted in the world at its base, as before.
- **Shadow:** the R1 contact shadow, in a new layer (`rock_shadows`) under the Y-sorted world. Rubble gets the shrunk, faded shadow from the validation scene.
- **Collision:** the R1 footprint capsule; debris_04 doesn't block, as approved in R1. Collision stays on through intact, cracked and heavily cracked, and goes off the moment the rock breaks.
- **Ground clutter:** a new physics layer (16) that nothing walks into. The hoe, fences and buildings check it, so you can't till or build on debris or rubble.
- **Library:** `r3a_library.gd` functions take an optional set name, and the farm always asks for `r3a3` by name. The validation scene can still switch sets without affecting the farm.

### Mining

Mining is unchanged except for when the blow lands. The tool is the **mallet**: the game has no pickaxe tool (only a decorative pickaxe prop).

| | Before | Now |
| --- | --- | --- |
| Tool | mallet | mallet |
| Blows (basic / iron / gold mallet) | 6 / 4 / 3 | 6 / 4 / 3 |
| Stone | +2 at the big rock's break, +2 at the medium's, +1 at the small's (5 in all) | the same |
| Durability, stamina | none in the game | none (nothing to preserve; none added) |
| When the blow lands | at the start of the swing | **on the swing's impact frame**, once per swing. This is the same delayed strike the R2 deposits use. |
| Look | big → mid → small sprites, then gone | intact → cracked → heavily cracked → breaking (0.18 s) → rubble |
| After breaking | the rock vanished | rubble lies there until the next morning |

**How the art follows the mining stages:**
- big = intact;
- mid = cracked;
- small = heavily cracked;
- the final blow shows the breaking frame for 0.18 s (the same timing as the R2 deposits), then the rubble.

**No duplicate stone:** a broken rock leaves `quarry.rocks` straight away. Rubble can't be targeted by the mallet, and hitting it directly returns 0 stone.

**Reach:** this is now measured to the edge of the rock's footprint (24 px), not to its centre. That way the 61-pixel boulder can be hit from its sides.

**Overnight:** rubble and its shadow are cleared. Then, as before, each empty spot has a 15% chance of its rock surfacing again. That now happens only if nothing (tilled soil, a fence, a building or the farmer) is on any tile the whole rock would cover, not just its centre tile.

**Raiders' pathfinding:** this avoids every tile a rock's footprint covers (40 tiles now, against 21 single tiles before). Debris and rubble aren't avoided.

### Saving and loading (`scripts/save_system.gd`)

- **Each rock:** its kind, stage and blows taken are saved, so a partly broken rock comes back as the same rock, cracked as it was.
- **Rubble:** rubble from rocks broken that day is saved (`rock_rubble`). It comes back as rubble, with no collision and no stone.
- **Older saves:** these have no rock kind, so each rock takes its spot's kind and keeps its stage and blows. The save format version is unchanged.

## 2. Validation

**Full suite:** two runs, **768 of 768 passing** both times. That's the earlier 759 plus 9 new checks; one season check was rewritten (section 3).

**New and changed checks in the playable farm:**
- **Placement:** all 21 spots hold a rock, and all 17 kinds are present.
- **Drawing:** for every rock:
  - the intact R3-A3 frame at the R1 origin on its spot;
  - Y-sorted in the world;
  - its R1 shadow in the layer below;
  - its R1 footprint, which blocks (debris_04 doesn't);
  - its tile can't be tilled.
- **Pathfinding:** raiders' paths avoid every tile under a blocking rock's footprint.
- **The mallet's impact frame:** the blow is queued when the swing starts and lands on the impact frame.
- **Every one of the 21 rocks mined with the basic mallet in the farm:**
  - it takes exactly 6 blows;
  - stone after each blow is 0, 0, 2, 2, 4, 5;
  - frames go intact → cracked → heavily cracked → breaking (for 0.18 s or less) → rubble;
  - collision is gone at the break (a physics probe finds nothing);
  - rubble has the rubble shadow;
  - further swings and direct hits give no stone, and the rubble can't be targeted or tilled.
- **Pathfinding after breaking:** rubble doesn't block raiders' paths.
- **Overnight:** rubble and shadows are cleared, and nothing surfaces where something's in the way.
- **Stone section:** updated for the impact-frame delay, with new checks that only rubble is left after breaking and that it's cleared overnight. The rock that surfaces again is the same kind.
- **Save and load:**
  - a partly broken rock (mid stage, 1 blow) comes back as the same kind, stage, blows and frame;
  - a broken rock comes back as rubble with no collision and no stone.
- **Archive and isolation:**
  - only the farm's `rock.gd` and `quarry.gd` use R3-A3;
  - the R1 library, R2 deposits and other scripts don't;
  - R3-A is archive only.

**Existing checks, all still passing:**
- R1, R2 (deposits, minerals, drops, respawn) and the R3-A/R3-A3 asset checks;
- the gold mallet cracking a rock in one blow;
- stone walls, tilling, fences, buildings, raids, seasons and save/load.

## 3. Outstanding issues and notes

1. **No seasonal rock art.**
   - **Before:** the old farm rocks had fall and winter versions (snow on top).
   - **Now:** the approved R1 rocks look the same all year (`05_winter_boulder_02_1x.png`). The season check "rocks get their fall art" became "rocks keep their approved R1 look in the fall".
   - **Fix:** winter versions would need new art.
2. **Hidden under trees in the south-east.** The 12 spots in the overgrown south-east sit among young trees, whose leaves cover most of the small rocks (`02_all_21_farm_rocks_1x.png`, `06_south_east_mixed_stages_1x.png`). This is the existing layout, which I didn't change; the old, smaller rocks sat in the same spots.
3. **Size doesn't affect yield.** Every rock, from debris_04 to boulder_02, takes the same blows and gives the same 5 stone, because the existing mining rule was kept. Different blows or yields by size would be a design change.
4. **Bigger rocks cover more ground.** The largest rocks span 2–3 tiles, so they block tilling, building and raiders' paths on the tiles beside them, where the old 27-pixel rock blocked one tile.
5. **The pickaxe prop is hidden.** The decorative pickaxe "left by the orchard rocks" stands at (1440, 214), now behind cluster_04 (spot 0), until that rock is broken (`03_mining_stages`, bottom-right). Moving it would be a small layout change, so I've left it.
6. **Rubble stays until morning.** You can walk over it during the day but can't till or build on it.
7. **Old art kept.** The old farm rock sprites (`assets/sprites/rock_*.png` and their seasonal copies) are archived, not deleted. The ENV-001 test scene still shows one, and the wilds' decorative `rocks` sprite is unchanged.
8. **Earlier art note carried over:** in the breaking frame, grass shows through the fracture gaps for its 0.18 s.

## 4. Screenshots (`docs/env002_r3a3_farm/`)

| File | Shows |
| --- | --- |
| `01_mining_boulder_02_1x.png` | the full game screen: swinging the mallet at boulder_02 |
| `02_all_21_farm_rocks_1x.png` | every farm rock in place, at gameplay size |
| `03_mining_stages_1x.png`, `03_mining_stages_3x.png` | boulder_02 and cluster_04 in the farm at each stage |
| `04_fall_cluster_02_1x.png`, `05_winter_boulder_02_1x.png` | the same rocks in fall and winter |
| `06_south_east_mixed_stages_1x.png`, `06b_…_3x.png` | the south-east with rocks at mixed stages among the trees |

**How they were made:** `tools/screenshot.gd` has two new options. `SHOT_ROCKS=i` stands by rock i with the mallet; `SHOT_ROCK_STAGES=i:stage,...` sets rocks to big, mid, small, breaking or rubble.

## 5. Files

**Changed:**
- `scripts/rock.gd` (rewritten)
- `scripts/quarry.gd` (rewritten)
- `scripts/r3a_library.gd`: the set parameter
- `scripts/main.gd`: the shadow layer and raider path cells
- `scripts/player.gd`: the impact-frame strike
- `scripts/save_system.gd`
- `scripts/farm.gd`, `scripts/fences.gd` and `scripts/construction.gd`: the clutter layer added to their checks
- `tests/smoke_test.gd`
- `tools/screenshot.gd`

**Not changed:** any PNG, the R2 deposit scripts and data, the farm layout, the R1 library.

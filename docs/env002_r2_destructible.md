# ENV-002 R2: Destructible Rocks and Mineral Resources (staging review)

**Status:** integrated in a separate test scene for review. Not approved yet. Nothing is placed on the playable farm.
**Package:** `ENV002_R2_staging.zip` (7 atlases, a manifest and a README).
**Checkpoint before this work:** git tag `env002-r2-checkpoint`.

## 1. Summary

- **Integration:** all 7 atlases and the manifest are installed byte-for-byte as delivered, in `assets/env/env002/r2/`. No art was changed, resized or substituted.
- **Destruction system:** one data-driven deposit scene covers every rock and mineral family, with five states each:
  - intact;
  - cracked;
  - heavily cracked;
  - breaking;
  - broken rubble.
- **Mining:** uses the game's existing rock tool, the **mallet**; the game has no pickaxe. Reach, facing, tool level, impact timing, effects, drops, collision and save/load are all handled.
- **Tests:** a new test scene, `scenes/env002_test.tscn`, shows every family in every state. 34 new automated checks all pass, and the full suite (714 checks) passes on two runs.
- **Art defects, reported rather than fixed** (section 6):
  1. Every region's art is stretched to nearly the full 64 px cell, so a small rock, a boulder and their rubble are all about the same width.
  2. 26 regions have enclosed transparency holes.
  3. 13 regions have loose specks.
  4. Several regions have slivers from neighbouring cells.
  5. There's no drop art for silver or obsidian.
  6. No sounds or contact shadows were supplied.

## 2. Imported assets

| File (in `assets/env/env002/r2/`) | Size | Regions | Content | MD5 |
| --- | --- | --- | --- | --- |
| `atlases/rocks_small_medium.png` | 320×384 | 30 | small_a, small_b, medium_a to medium_d × 5 states | 7dbeb53fc0cc002327a3d260758d2377 |
| `atlases/rocks_large_boulders.png` | 320×256 | 20 | large_a, large_b, boulder_a, boulder_b × 5 | 3427e184b11903ba41ce87f251fd16fd |
| `atlases/rocks_moss_clusters.png` | 320×448 | 35 | mossy_a, mossy_b, cluster_a to cluster_d, debris × 5 | faa6b23b19b601355ed8302e5f5f71f2 |
| `atlases/ores_metals.png` | 320×384 | 30 | copper, tin, iron, silver, gold, platinum × 5 | 0b4c06c21eb38ec44a0d475f61401a7c |
| `atlases/ores_gems.png` | 320×384 | 30 | mythril, crystal, ruby, sapphire, emerald, obsidian × 5 | 8372a869ff2e32c901b3170bb66be42f |
| `atlases/effects.png` | 448×192 | 21 | spark, dust, fragments × 7 frames | aa6370a14b1f393d754141876ea79d21 |
| `atlases/drops.png` | 512×192 | 24 | stone_ore_01–08, ore_gem_01–08, crystal_01–08 | 6b1839c61871889c38e9730925e258c0 |
| `manifest.json` | | 190 | regions, all 64×64, origin (32, 60) | 5f4997335ef04bf5cb053905cb8a44a6 |
| `README_r2.md` | | | the package's README, kept for reference | |

**Import settings:** lossless, no mipmaps, nearest filtering.

**What the checks confirmed:**
- All 190 regions are 64×64 cells on the grid, inside their atlas, with the base on row 59 so the (32, 60) origin is right.
- Every pixel is either fully clear or fully opaque. There are no labels, borders or checkerboards.

**Duplicate IDs:** crystal_01 to crystal_05 exist in both the gem atlas and the drops atlas, so the code keys every region as `atlas/id`.

## 3. Implementation

### New files

| File | What it does |
| --- | --- |
| `scripts/mineral_data.gd` | All tunable numbers, in one place: per-category health, required mallet level, drops, display scale and respawn days; per-mineral value, rarity, tool level and health; state thresholds; reach. |
| `scripts/destructible_library.gd` | Reads the manifest, returns frames for a family and state, effect frames and drop icons, and works out each family's footprint from its intact frame (the R1 method). It also holds the supplied checksums. |
| `scripts/destructible_rock.gd` | The reusable deposit (StaticBody2D). It handles states, strikes, the breaking frame, rubble, collision switch-off, effects, sound hooks, shake, drops (rolled once), respawn and save state. |
| `scripts/deposit_field.gd` | Manages a set of deposits: placement, finding the deposit the swing reaches, striking, collecting drops into the inventory, advancing days, and saving and restoring. |
| `scripts/env002_test.gd`, `scenes/env002_test.tscn` | The test scene: layouts for screenshots, plus the walk checks for collision and Y-sort. |

### Changes to existing files

All changes are small and additive. The playable farm doesn't create a deposit field, so none of these change anything there.

| File | Change |
| --- | --- |
| `scripts/player.gd` | When a deposit field is attached and a deposit is in reach, `smash()` schedules one strike for the mallet's impact frame, instead of striking at once. A new function, `impact_delay()`, gives that time. |
| `scripts/game_state.gd` | A `minerals` dictionary (mineral → count), included in saves. Old saves load with none. |
| `scripts/save_system.gd` | Saves and restores deposit states when the scene has a deposit field. |
| `scripts/inventory_screen.gd` | Mined minerals are listed on the Items page, with their icon and name. |

### How mining works

1. **Reach:** a deposit is in reach when the point 18 px in front of the farmer's body is within 6 px of its footprint along the swing, or 8 px across it. The deposit must also be in front of him, not behind. The nearest deposit wins.
2. **Timing:** the blow lands on the mallet's impact frame, `hammer_1`, 0.15 s into the 0.30 s swing. Each swing lands only one blow.
3. **Tool level:** a mallet below the deposit's required level "clangs": sparks and a message, but no damage.
   - Otherwise the blow does the mallet's power in damage: basic 1, iron 2, gold 4. These are the existing tool upgrade values.
4. **States:** the state follows the damage taken as a share of health. Below 33% it's intact, below 66% cracked, and from 66% heavily cracked.
   - On the final blow it shows the breaking frame for 0.18 s, then rubble.
   - The collision switches off at once, so the farmer can walk over the rubble.
5. **Effects:**
   - sparks on every blow;
   - dust and fragments when it breaks;
   - a short shake on every hit.

   All three play at 20 fps, scaled to the deposit's size.
6. **Drops:** these are rolled once when the deposit breaks, and added straight to the inventory, as farm rocks do now. An icon pops up to show what you got.
   - Striking the rubble does nothing.
   - A deposit broken before saving stays broken after loading.
7. **Sound:** each deposit plays `res://assets/sfx/rock_hit.wav`, `rock_clang.wav` and `rock_break.wav` if they exist. None were supplied, so it's silent for now.
8. **Respawn:** the number of days before rubble grows back is configurable per category. Ore deposits are set to 0, which means they never grow back.

### Data (all provisional; the economy isn't final)

| Category | Display scale | Health | Mallet needed | Stone dropped | Respawn (days) |
| --- | --- | --- | --- | --- | --- |
| small | 0.5 | 2 | basic | 1 | 7 |
| medium | 0.5 | 4 | basic | 2 | 7 |
| large | 0.75 | 6 | basic | 3–4 | 10 |
| boulder | 1.0 | 10 | iron | 5–6 | never |
| mossy | 0.75 | 6 | basic | 3–4 | 10 |
| cluster | 0.85 | 6 | basic | 3–4 | 10 |
| debris | 0.5 | 1 | basic | 1 | 5 |

| Mineral | Value | Rarity | Mallet needed | Health | Drop icon used |
| --- | --- | --- | --- | --- | --- |
| copper | 15 | common | basic | 6 | stone_ore_03 |
| tin | 15 | common | basic | 6 | stone_ore_05 |
| iron | 30 | uncommon | iron | 8 | stone_ore_04 |
| silver | 45 | uncommon | iron | 8 | none supplied |
| gold | 70 | rare | iron | 10 | stone_ore_06 |
| platinum | 110 | rare | gold | 12 | ore_gem_04 |
| mythril | 160 | very rare | gold | 14 | crystal_02 |
| crystal | 60 | uncommon | iron | 8 | crystal_04 |
| ruby | 120 | rare | gold | 12 | ore_gem_07 |
| sapphire | 120 | rare | gold | 12 | ore_gem_05 |
| emerald | 120 | rare | gold | 12 | ore_gem_08 |
| obsidian | 90 | rare | gold | 14 | none supplied |

**Mineral drops:** a mineral deposit drops 1–2 of its mineral and 1 stone. Minerals are kept in the inventory and can't be sold yet.

**Drop icons:** these are my matches between the provisional drop IDs and the minerals, chosen by colour. Please confirm them or supply named art.

**Placement:** no deposits are placed anywhere in the game. Rare minerals aren't on the farm.

## 4. Test results

**Full suite:** 714 checks, all passing on two runs. That's 680 existing checks plus 34 new ones.

The new checks cover:

- **Files:**
  - the 7 atlases and the manifest are byte-for-byte as delivered;
  - lossless import with no mipmaps;
  - 190 regions in the expected counts, all 64×64 on the grid, inside the atlas and anchored at (32, 60);
  - binary alpha.
- **Coverage:**
  - 29 families (17 rocks and 12 minerals) with all five states;
  - all 12 minerals have data;
  - each effect has 7 frames.
- **Damage states:** mining each of the 29 families with the weakest mallet that works moves it forward through the states and never back. Anything taking three or more blows shows both crack states. Every family ends on the breaking frame, then rubble.
- **Drops:**
  - each deposit's drops reach the inventory exactly once;
  - striking rubble three more times adds nothing;
  - mining a gold deposit gives gold ore.
- **Collision:** a broken deposit's collision is off for every family.
- **Tool level:**
  - a basic mallet clangs off platinum without doing damage;
  - a gold mallet does 4 damage.
- **Reach and facing:**
  - the swing hits a deposit just in front of the farmer;
  - it misses when he faces away;
  - it misses from 30 px further back.
- **Save and load:**
  - every damaged and broken deposit is the same after a save and reload, using the same text format as save files;
  - broken deposits can't be mined again after loading;
  - mineral counts are part of the saved game.
- **Respawn:**
  - a small rock grows back after 7 days;
  - ore deposits never grow back.
- **Impact timing:** with the real player, nothing happens at the start of the swing. The blow lands on `hammer_1`, 56% of the way through the swing, and only once.
- **Inventory:** minerals show on the Items page with their name and icon.
- **Collision and Y-sort, for all 29 families:** a farmer walked in from below, above, the left and the right:
  - stops at the footprint every time;
  - sorts in front when below and behind when above;
  - walks past just in front and just behind without being blocked;
  - walks straight through the rubble.
- **The farm is untouched:** the playable farm has no deposit field or deposits.

**Known art defects:** these are printed as "KNOWN ART DEFECT R2" rather than failed (see section 6). Delete an entry from `KNOWN_R2_DEFECTS` in `tests/smoke_test.gd` to make its check strict once corrected art arrives.

## 5. Screenshots (`docs/env002_r2/`)

| File | Shows |
| --- | --- |
| `01_rocks_all_five_states.png` | all 17 rock families × 5 states at gameplay scale |
| `01b_rocks_enlarged_2x.png` | the same, enlarged |
| `02_ores_all_five_states.png` | all 12 mineral deposits × 5 states at gameplay scale |
| `02b_ores_enlarged_2x.png`, `02c_closeups.png` | the same, enlarged; close-ups |
| `03_intact_frames_as_supplied_scale1.png` | every family's intact frame at 1×, showing the uniform 58 px width |
| `04_on_five_grasses.png` | rocks and ores on maintained, meadow, shaded, wild and flowered grass |
| `05_farmer_beside_each_category.png` | the farmer beside one of each category |
| `06_collision_and_ysort_debug.png`, `06b_debug_overview.png` | footprints, origins, and farmers stopped in front of, behind and beside deposits |
| `07_mining_sequence.png` | the real player mining: wind-up, impact with sparks, breaking with dust, rubble |
| `08_effects_frames.png` | spark, dust and fragments, all 7 frames |
| `09_r1_and_r2_side_by_side.png` | the approved R1 natural rocks beside R2 |
| `10_atlas_<name>_defects_3x.png` (7 files) | each atlas at 3× on magenta, with holes (red), specks (cyan) and slivers (orange) marked |

## 6. Outstanding problems (for ChatGPT)

### 6.1 Each region is stretched to fill the cell (the main issue)

**What's wrong:** the art in nearly every region spans x 3 to 60, 58 px wide, whatever the rock's real size. The package's README says the same: "current extraction normalizes sprites individually". As a result:
- **Categories:** a small rock, a medium rock, a boulder and an ore deposit are all drawn the same width.
- **States:** the broken rubble is as wide as the intact rock, and the crack states don't keep a constant size.

**Exceptions:** small_a and small_b states 1–3 (35–55 px), mossy_a_01 and mossy_b_01 (55 px), and iron_03 to iron_05 (57 px).

**My workaround:** each category gets a display scale in `mineral_data.gd`, chosen to match the R1 sizes. Small, medium and debris are 0.5, large and mossy 0.75, cluster 0.85, ore 0.75, and boulder 1.0.
- **Why it's only a stopgap:** scaling at run time drops pixels, so outlines get uneven at 0.5 and 0.75. Compare the R2 small and medium rocks with R1 in `09_r1_and_r2_side_by_side.png`.

**Request:** deliver each family at its final in-game pixel size, the same in all five states. Rubble should be smaller than the intact rock, and the base should sit on row 59. Matching the R1 footprints would be ideal:

| Category | R1 width |
| --- | --- |
| small | about 14–18 px |
| medium | about 20–26 px |
| large | about 30–36 px |
| boulder | about 44–58 px |

Once delivered, I'll set every display scale to 1.0.

### 6.2 Enclosed transparency holes (26 regions)

Coordinates are within the 64×64 region.

| Atlas | Region: hole (x, y) and size |
| --- | --- |
| rocks_small_medium | medium_c_05 (22,42) 1 px; medium_d_01 (13,28) 13 px; medium_d_02 (12,31) 5 px, (12,38) 21 px, (21,40) 1 px, (15,44) 1 px; medium_d_03 (14,27) 44 px, (11,32) 4 px; medium_d_04 (33,29) 28 px, (28,35) 17 px; medium_d_05 (29,30) 4 px, (49,43) 5 px, (30,51) 1 px |
| rocks_large_boulders | boulder_b_01 (10,33) 3 px |
| rocks_moss_clusters | cluster_d_05 (28,41) 3 px |
| ores_metals | tin_05 (56,46) 4 px, (54,48) 5 px; iron_01 (30,22) 1 px, (28,23) 13 px; iron_05 (55,48) 2 px, (54,49) 1 px; silver_03 (23,22) 102 px, (24,26) 2 px; platinum_01 (24,25) 4 px; platinum_03 (34,21) 1 px |
| ores_gems | mythril_02 (21,25) 61 px; ruby_01 (26,22) 1 px; sapphire_01 (22,23) 24 px; sapphire_03 (25,24) 20 px; emerald_02 (36,23) 1 px, (35,24) 2 px, (30,26) 6 px |
| effects | spark_01 (45,41) 1 px; spark_02 (23,48) 1 px; dust_05 (27,20) 2 px, (36,27) 6 px |
| drops | stone_ore_02 (7,38) 63 px, (28,39) 5 px; ore_gem_01 (32,39) 2 px, (13,44) 1 px; ore_gem_02 (4,38) 15 px; crystal_06 (32,55) 3 px, (33,57) 2 px |

**Which are most visible:** the large holes in medium_d, silver_03, mythril_02, sapphire_01, sapphire_03 and stone_ore_02 show grass through the rock. Some sparkle highlights in the gems may be intended, so ChatGPT should confirm.

**Open notches:** besides these enclosed holes, stone_ore_01, stone_ore_02, tin_02 and medium_d have open magenta notches at their edges. These are visible in the 3× atlas maps.

### 6.3 Loose specks (4 px or less, 13 regions)

- **Rocks and ores:**
  - medium_d_02 (8,34), medium_d_03 (8,35), medium_d_05 (13,41);
  - boulder_b_05 (59,58);
  - iron_01 (17,24);
  - obsidian_05 (60,46).
- **Effects:**
  - dust_04 to dust_07 (several);
  - fragments_01 (35,58), fragments_04 (3,47).

  Specks in dust and fragments may be intended particles.
- **Drops:** ore_gem_01 (22,37), (6,40).

### 6.4 Slivers and bleed from neighbouring cells

- **Deposits:**
  - emerald_05: a sliver at x 59–60;
  - obsidian_05: vertical lines at x 3 and x 60.
- **Effects:** fragments_04 and fragments_05, at the left edge.
- **Drops:**
  - ore_gem_01: a 24 px sliver at the right edge;
  - ore_gem_02: the left side is cut off;
  - crystal_03, 04, 05, 07 and 08: edge bleed.
- **Clipped rubble:** pebbles in tin_05, silver_05, sapphire_05, emerald_05 and others are cut off at the right edge.

### 6.5 State continuity

- **Clusters a to d:** the moss disappears between states.
- **medium_d:** it's a different, white-blue stone from medium_a to medium_c.
- **Size:** each state was normalised separately, so a rock changes size as it cracks (see 6.1).

### 6.6 Missing art

- **Drop art:** none for silver or obsidian, so their inventory entries have no icon.
- **Drop names:** the drop IDs are provisional (stone_ore_NN, ore_gem_NN, crystal_NN). Named drops, one per mineral plus stone, would remove the guesswork.
- **Ore variants:** there are no second variants of the ore deposits.
- **Shadows:** none were supplied. R1 had shadows; R2 deposits stand directly on the grass.
- **Sounds:** none were supplied. The hooks are `assets/sfx/rock_hit.wav`, `rock_clang.wav` and `rock_break.wav`.

### 6.7 Engine notes (not art)

- **Tool:** mining uses the mallet, the game's existing rock tool. There's no pickaxe.
- **Facing:** the farmer's mallet frames are drawn side-on, so a swing facing up or down still shows the side view. This was already the case before R2.

## 7. Not done (as instructed)

- No deposits on the playable farm.
- No caves, no trees and no other new systems.
- The economy (selling, prices) isn't final.

**Waiting for review and approval of ENV-002.**

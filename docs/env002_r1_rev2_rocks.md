# ENV-002 R1 Revision 2: natural rocks validation report

**For ChatGPT review: artistic and technical approval.** Revision 2 is installed in the isolated rock validation scene. Unchanged: the playable farm, the approved spring terrain, and gameplay. Nothing was added for mining, destruction or resource drops, and nothing was started on the destructible rock collection.

## Summary

| | Verdict |
| --- | --- |
| **Technical** | **Passes.** All 678 automated checks pass on two runs, 9 more than R1. **Pinholes:** none left inside any single rock (R1 had 87), and the pinhole check is now strict. **Shadows:** draw under every rock without changing collision or draw order. **Movement:** collision and Y-sort pass from every direction for all 45 rocks. **Known art defects (reported, not failed):** 8 enlarged rocks have repeated pixel columns; debris_01 has a 2 px speck. |
| **Artistic** | **Big improvement; close to approval.** The rocks now look grounded, and sizes vary naturally. **Open questions:** whether the resized rocks' uneven pixel density is acceptable; the moss is still a bright yellow-green against maintained and wild grass; the tuft-free variants leave a few loose fragments. |

**Recommendation:**
- **Approve** the single rocks and the contact shadows.
- **Decide** whether the resize artifacts are acceptable at game scale; I think they barely show (see 08c).
- **Make a small targeted fix** for debris_01 and the tuft-free fragments before using those.

## What was installed

**Backup:** the R1 library (45 sprites, 7 atlases, manifest, README) is kept in `art/source/env/env002_r1/superseded_r1/`.

**Replaced or added in `assets/env/env002/rocks/`, byte for byte as delivered:**
- `sprites/`: 45 rocks.
- `atlases/`: 7 atlases.
- `shadows/`: 45 shadows.
- `tuft_free/`: 5 variants.
- `manifest.json` and `shadow_manifest.json`.
- `README_r1_rev2.md`.

That's 104 files with checksums, all checked by the tests. The package preview is in `art/source/env/env002_r1_rev2/`.

**IDs and atlas layout:** all 45 IDs, cell sizes and atlas rectangles are unchanged from R1. Only origins changed: 21 rocks moved their origin 1 px left, to centre it on the new outlines. Each sprite still matches its atlas region pixel for pixel.

**Code changes** (rock validation scene only):
- **`scripts/rock_library.gd`:** reads `shadow_manifest.json`, and `make_shadow()` places a shadow at a rock's base. `make()` and `texture()` take a tuft-free option, and the checksums cover the new files.
- **`scripts/rock_test.gd`:**
  - draws shadows on a layer under the Y-sorted rocks;
  - `ROCK_SHADOWS=0` hides them and `ROCK_TUFT_FREE=1` swaps in the tuft-free rocks;
  - adds a `tufts` layout;
  - the `sizes` layout now shows the smallest and largest rock of each category.
- **`tests/smoke_test.gd`:** the pinhole check is strict, and new checks cover shadows and tuft-free variants.

## Pinholes, outlines and loose pixels

| Check | R1 | Revision 2 |
| --- | --- | --- |
| Enclosed pinholes in the 31 single rocks | 87 in 19 rocks | **0**; the check is now strict |
| Edge notches (small bites a 3 × 3 closing would fill) in single rocks | 5–51 px per rock in most large, boulder and mossy rocks | **0** in every single rock |
| Loose specks of 3 px or less | debris_06 (2), debris_07 (1) | Those are **removed**. **New:** debris_01's smallest pebble went from 4 px to 2 px, at (23, 25), when it was resized |
| Gaps inside clusters and debris | 64 in clusters, 25 in debris | 52 in clusters, 23 in debris: slightly fewer. Mostly real gaps between stones; reported for information, not failed |
| Alpha | binary | binary (only 0 or 255) |

**How the repairs look:**
- **Filled holes:** they use nearby rock colours, as the package README says, and in the magnified sheets (08, 08b) they read as crevice shading.
- **Outlines:** smooth and continuous, with no step or blob where a notch was filled.

## Size variation and pixel density

The rocks were resized from R1, by 0.75× to 1.12×, so each category now varies.

| Category | Visible size (px) | Footprint (w × h, px) |
| --- | --- | --- |
| small | 17–21 × 13–16 | 12–17 × 6 |
| medium | 26–28 × 19–24 | 22–24 × 7–8 |
| large | 39–49 × 33–45 | 35–45 × 12–16 |
| boulder | 53–67 × 45–70 | 49–63 × 16–24 |
| mossy | 39–49 × 28–46 | 35–45 × 10–16 |
| cluster | 42–54 × 28–37 | 38–50 × 10–13 |
| debris | 21–28 × 13–22 | none (walk-over) |

**Size results:**
- **Variation:** each category now varies by about ±12%, which reads as natural in the meadow (06) and forest (05) scenes.
- **Medium rocks:** at least 2 px clear on each side of the 32 px cell, as R1's report requested.
- **Farmer comparison:** the smallest rock of each category is still clearly smaller than the next category's (03). The largest boulder, boulder_04, is 70 px tall, about 1.5× the farmer.

**Pixel density (known art defect, reported, not failed):**
- **The cause:** the resizing used nearest-neighbour, as the package README says.
- **Enlarged rocks repeat pixels:** every eighth or ninth pixel column and row is a copy of its neighbour, in small_04, large_04, boulder_04, mossy_04, mossy_06, cluster_04, cluster_06 and debris_06.
- **Reduced rocks drop pixels:** the others had pixel columns removed instead.
- **Result:** a slightly different pixel density between neighbouring rocks.
- **Visibility:** at 1× and 2× in the game it's hard to spot. At 6× (08c) you can see the doubled columns in boulder_04 as slightly wider bands.
- **A clean fix:** redraw the enlarged rocks at their new size, rather than resizing.

## Contact shadows

| Check | Result |
| --- | --- |
| A shadow for every rock | 45 of 45, positioned by `offset_from_origin` |
| Colour and alpha | One flat dark colour (39, 39, 37) with only 0 or 255 alpha; a dithered checker band at the edge |
| Placement | Straddles each rock's base line, about 4–7 px above and 4–11 px below, and covers its base width |
| Drawing | Its own layer, under all Y-sorted things |
| Collision | None |
| Y-sort | Unchanged: all movement and draw-order checks pass with shadows on |

**How they look on the five grasses** (04, 04b, 04c):
- **Grounding:** this is the biggest artistic improvement in Revision 2. The rocks now sit on the ground instead of floating.
- **Maintained, meadow, wild and flowered:** the shadow reads clearly.
- **Shaded grass:** the shadow is fainter, since the grass is already dark, but still visible.
- **The dithered edge:** shows as a fine checker pattern at 4×, and blends at 1×.
- **Over a dirt path:** the same flat colour reads slightly heavier than on grass (07). That's acceptable; reducing its opacity, if wanted later, would mean semi-transparent pixels, which the 1-bit alpha rule doesn't allow.

## Mossy rocks

**Colour change:** the moss is cooler and darker than R1's. Average moss colour:

| | R1 | Revision 2 |
| --- | --- | --- |
| Moss | (122, 142, 17), hue 70° | (92, 118, 16), hue 75° |
| Grasses | hue 81–120° (maintained (97, 130, 34), wild (86, 138, 27)) | |

**Distinct from plain rocks:** yes. Every mossy rock and mossy boulder shows a clear moss cap or patches (01, 04).

**Distinct from the grass:**
- **Shaded and meadow grass:** clear.
- **Maintained and wild grass:** the moss is now closer to their colour than R1's was. In the game the moss cap is still lit bright yellow-green in places, so the top edge of a mossy rock can blend into maintained or wild grass (04c).
- **What helps:** the stone body and the new shadows keep the overall shape readable.
- **For approval:** acceptable. If ChatGPT wants more separation, a slightly bluer, darker moss shade would separate it from the grass.

## Tuft-free variants (experimental)

**Checks:** the five variants are cluster_05, cluster_06 and debris_06 to debris_08.
- Each is the same size as its rock.
- All green grass pixels are removed.
- No stone pixel was added or recoloured.

**Findings:**
- **No stone is missing:** removing the tufts didn't cut into any rock.
- **Loose fragments remain:** small leftover tuft pixels (1–3 px each, 2–4 per sprite) that weren't green enough to be removed. They show as yellowish specks beside the rocks (02b and 04d), for example around cluster_05.
- **Better on shaded grass:** where the tufted originals looked pasted on, the tuft-free versions look right.

**Recommendation:** clean up the leftover fragments, then keep both versions. Tufted rocks suit meadow and wild grass; tuft-free ones suit shaded, maintained and path edges.

## Collision and Y-sort

- **Footprints:** recalculated from the Revision 2 sprites with the same method as R1. Each is a horizontal capsule on the base line, as wide as the base less 2 px on each side, and 45% of that width deep (at least 6 px). Debris has no collision.
- **Results:** all pass, for every one of the 45 rocks, with shadows present:
  - walking up from below stops at the base and sorts in front;
  - walking down from above stops at the footprint and sorts behind;
  - walking in from the left or right stops at the footprint;
  - passing just in front, or just behind, isn't blocked;
  - debris never blocks.

## Screenshots (`docs/env002_r1_rev2/`)

| # | File | Shows |
| --- | --- | --- |
| 1 | `01_collection.png` | All 45 rocks from the atlases, with shadows |
| 2 | `02_before_after_all_45_source_3x.png` | R1 against Revision 2 for every rock, 3× on magenta |
| 2b | `02b_before_after_with_shadow_and_tuft_free_4x.png` | Selected rocks: R1, Revision 2, Revision 2 with shadow, and the tuft-free variant |
| 2c | `02c_before_after_in_game.png` | The R1 and Revision 2 collections side by side in the game |
| 3 | `03_farmer_beside_smallest_and_largest.png` | The farmer beside the smallest and largest rock of each category |
| 4 | `04_every_category_on_five_grasses.png` | Every category on each of the five grasses |
| 4b | `04b_shadows_off_and_on.png` | The same scene with shadows off and on |
| 4c | `04c_shadows_magnified.png` | Shadows magnified on four grasses |
| 4d | `04d_tuft_free_alternatives_on_five_grasses.png` | Tufted against tuft-free rocks on each grass |
| 5 | `05_forest_boundary.png` | Formations along a forest edge |
| 6 | `06_meadow_scatter.png` | Rocks scattered through a meadow |
| 7 | `07_dirt_paths.png` | Rocks beside dirt paths |
| 8 | `08_magnified_single_rocks_4x.png`, `08b_magnified_clusters_and_debris_4x.png`, `08c_pixel_density_6x.png` | Magnified transparency and outlines, with holes, loose pieces and repeated columns marked; pixel density compared |
| 9 | `09_collision_and_ysort_debug.png`, `09b_debug_overview.png` | Collision and Y-sort debug, with farmers walked into rocks |

## Automated checks

**678 checks, all passing on two runs.** That's 9 more than R1:
- the strict pinhole check;
- one shadow check for all rocks;
- one tuft-free check;
- a shadow check per category during movement.

**Known art defects** (listed in `KNOWN_ROCK_DEFECTS`, so they're reported rather than failed):
- `resampled`: repeated pixel columns in the 8 enlarged rocks;
- `stray`: the 2 px speck in debris_01.

R1's pinhole entry and its debris_06/07 speck entry are removed, because those defects are confirmed fixed.

## For a targeted correction (if wanted)

1. **debris_01:** restore the small pebble at (23, 25) to at least 4 px, or remove it.
2. **Tuft-free variants:** remove the leftover 1–3 px fragments.
3. **Pixel density (optional):** redraw the 8 enlarged rocks at their new size, rather than resizing with nearest-neighbour.
4. **Moss (optional):** a slightly bluer, darker moss, to separate it from maintained and wild grass.

Mining, destruction, resource drops, farm placement and the destructible rock collection stay on hold until ENV-002 is approved.

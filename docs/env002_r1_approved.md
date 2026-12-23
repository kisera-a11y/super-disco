# ENV-002 R1: natural rock library, approved

**Status: approved and archived (2026-12-23).**

ChatGPT gave technical approval and conditional artistic approval of Revision 2, on condition of the final acceptance corrections. Those are done, and every automated check passes on two runs.

**Next asset milestone:** ENV-002 R2, destructible rocks, to be supplied separately.

**Still on hold:** mining mechanics, resource drops, destruction, and any change to the playable farm.

## Approved without further revision

- Rock shapes and silhouettes.
- Size variation.
- Stone colour palette.
- Moss colour, as it is now.
- Contact shadows.
- Compatibility with all five approved grasses.
- Collision footprints and Y-sort.
- Minor nearest-neighbour resizing artifacts at normal gameplay scale (see below).

## Final acceptance corrections

All the corrections are pixel removals only. Nothing was redrawn, resized or recoloured, and every other pixel is unchanged (checked file by file against the backups).

| File | Removed | Pixels (x, y) |
| --- | --- | --- |
| `sprites/debris_01.png` and its region in `atlases/debris.png` | the isolated 2 px speck | (23, 25), (23, 26) |
| `tuft_free/cluster_05.png` | 25 px of loose tuft fragments | (16, 36), (24, 36), (16–17, 37), (23, 37), (16–17, 38), (22–23, 38), (17–18, 39), (12–13, 40), (17–18, 40), (22–23, 40), (13, 41), (18–19, 41), (22, 41), (13–14, 42), (18, 42), (11, 46) |
| `tuft_free/cluster_06.png` | 4 px of loose fragments | (54, 55), (55–56, 56), (27, 58) |
| `tuft_free/debris_06.png` | 10 px of loose fragments | (17, 12–15), (14, 14), (21–22, 14), (20, 15), (24–25, 16) |
| `tuft_free/debris_07.png` | 13 px of loose fragments, plus a 2 px stalk stub sticking up above the stone outline | (8, 10–12), (12, 10–12), (9, 12), (14, 13–14), (5, 14–15), (6, 15–16), (7, 17), (5, 18) |
| `tuft_free/debris_08.png` | 7 px of loose fragments, plus a 4 px stalk stub sticking up above the stone outline | (7, 9–11), (7, 13), (11, 13–14), (4, 14), (16, 12), (15, 13), (14, 14), (13, 15) |

**Kept on purpose:**
- **cluster_06:** the yellow-green on the stones is moss painted on the rock, not leftover tuft. Removing it would cut holes in the stones.
- **debris_06:** a few olive pixels in the crevice between its two stones lie inside the stone outline. Removing them would notch the rock.

**Both versions stay:** the five tufted rocks in `sprites/` and their tuft-free variants in `tuft_free/`.

**Manifests:** unchanged. No ID, atlas rectangle, origin or shadow offset depended on the removed pixels.

**Backups:** the files as they were before the clean-up are in `art/source/env/env002_r1_rev2/before_final_cleanup/`.

## Accepted limitation (non-blocking)

**What it is:** rocks enlarged for size variety were resized with nearest-neighbour, so an occasional pixel column and row is repeated, about every eighth or ninth. This affects 8 rocks:
- small_04 and large_04;
- boulder_04;
- mossy_04 and mossy_06;
- cluster_04 and cluster_06;
- debris_06.

**Why it's accepted:** it can't be seen at normal gameplay scale; at 6× it shows as slightly wider bands.

**In the tests:** it's listed in `KNOWN_ROCK_DEFECTS` as an accepted limitation, so it's printed but doesn't fail.

**If the rocks are ever redrawn:** draw these at their final size rather than resizing them.

## The archived library

**Where it lives:** `assets/env/env002/rocks/`, with 104 files whose checksums are in `scripts/rock_library.gd`:

| Folder or file | Contents |
| --- | --- |
| `sprites/` | 45 rocks: small 8, medium 8, large 5, boulder 4, mossy 6, cluster 6, debris 8 |
| `atlases/` | 7 atlases, one per category; each region is pixel-identical to its sprite |
| `shadows/` | 45 contact shadows, placed from `shadow_manifest.json` |
| `tuft_free/` | the tuft-free variants of cluster_05, cluster_06 and debris_06 to debris_08 |
| `manifest.json` | each rock's ID, file, atlas, rectangle, origin and collision |
| `shadow_manifest.json` | each shadow's file and offset from its rock's origin |

**Frozen copy:** a copy of the approved library with its checksums is archived as `art/source/env/env002_r1_approved/ENV002_R1_natural_rocks_approved.zip`.

**Validation history:**
- `docs/env002_r1_rocks.md` (R1);
- `docs/env002_r1_rev2_rocks.md` (Revision 2);
- this record.

**Final screenshots:** `docs/env002_r1_approved/`.

## Using the library

- **Code:** `scripts/rock_library.gd`. `make(id, use_atlas, tuft_free)` builds a rock, and `make_shadow(id, base)` builds its shadow.
- **Placement:** set a rock's position to the point where its base meets the ground (its origin).
- **Collision:**
  - every rock except debris blocks, with a capsule along its base;
  - debris can be walked over.
- **Shadows:**
  - Put them on a layer drawn under the Y-sorted objects.
  - They have no collision.
- **Not yet placed on the playable farm.**

## Placement guidelines (for production maps)

| Ground | What to place |
| --- | --- |
| Maintained grass | Mostly clean rocks (small, medium, large, boulder_01) |
| Meadow | Mixed natural rocks, with occasional tufted clusters |
| Shaded forest | Mossy rocks and mossy boulders, with tuft-free clusters |
| Wild grass | Tufted rocks and natural formations (clusters, boulders) |
| Flowered grass | Sparse rocks only, so the flowers stay readable |
| Dirt paths | Clean rocks, with occasional small debris along the edges |

**Avoid evenly spaced formations.** Use irregular clusters, varied spacing and deliberate open areas. The validation scene's grids exist only for side-by-side comparison.

## Final validation

**680 automated checks, all passing on two runs.** The rock checks cover:
- **Files:** checksums, manifest counts, import settings and sizes; every atlas region matching its sprite; binary alpha; origins.
- **Defect checks, now strict:** no pinholes in single rocks; no loose specks of 3 px or less in any rock; no loose yellow-green fragments in the tuft-free variants. The last check was confirmed to catch every fragment in the files before the clean-up.
- **Footprints and shadows:** footprints, shadows, and the tuft-free variants' integrity (same size, no grass, no stone added or recoloured).
- **Movement:** collision and Y-sort from every direction, for all 45 rocks, with shadows on.

**Screenshots (`docs/env002_r1_approved/`):**

| File | Shows |
| --- | --- |
| `01_cleanup_before_after_magnified.png` | Every removed pixel, boxed, before and after |
| `02_tufted_and_tuft_free_on_five_grasses.png` | Tufted rocks beside their tuft-free variants on each grass |
| `03_tufted_and_tuft_free_shaded_4x.png` | The same comparison on shaded grass, at 4× |
| `04_approved_collection.png` | The approved collection, with shadows |

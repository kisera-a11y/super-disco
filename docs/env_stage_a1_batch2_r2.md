# Stage A.1: ENV-001 Batch 2 Revision 2 integration

The eight supplied files (four grass sheets, four transition sheets) replace Batch 2 Revision 1:
- **Unchanged:** used exactly as delivered (checksums tested), as native 32 × 32 tiles with nearest-neighbour filtering.
- **No run-time edges:** the supplied transition sheets replace them. The run-time edges remain only as a fallback for a grass type supplied without one.
- **Nothing else changed:** Revision 4 maintained grass and dirt, the soil, the cobblestone, the farm and gameplay are unchanged.

## Recommendation

| | Verdict |
| --- | --- |
| **Technical** | **Passes.** Every check passes, the transition sheets are correct in every shape and variation, and the edge brightness defect is fixed. The only measurable defect is one dark line in one flowered variation. |
| **Artistic** | **Close, but revise once more.** Meadow, shaded and wild are a big step up and could be approved. Two things hold the batch back: the flowered line, and the approved maintained grass now clashing with the new greens. |

**Suggested decisions:**
- **(a) Approve** meadow, shaded and wild Revision 2 as they are.
- **(b) Request a one-line fix** to flowered (variation 3).
- **(c) Decide what to do about the maintained grass** (defect 1 below), the main obstacle to a cohesive look.

## Ordering

The supplied ordering matches the existing implementation exactly:
- **Columns:** shapes 0–15, with corner bits top-left 1, top-right 2, bottom-left 4, bottom-right 8.
- **Rows:** the four variations.
- **Fixed columns:** column 0 empty, column 15 the full tile.

No changes were needed. The transition masks are identical to the approved dirt masks, as the README says.

## Screenshots

All are at 960 × 640. "×" figures are the game camera's zoom, with nearest filtering.

| # | File (`docs/stage_a1_batch2_r2/`) | Shows |
| --- | --- | --- |
| 1 | `01_full_test_scene.png` | The garden scene, the same one as before |
| 2 | `02_compare_revision1_revision2.png` | Revision 1 next to Revision 2, same scene |
| 3 | `03a`–`03e_large_area_<material>.png` | Each grass type over a whole screen, nothing on it |
| 4–7 | `04_maintained_to_meadow.png`, `05_…_shaded`, `06_…_wild`, `07_…_flowered`, plus `04-07_all_transitions_overview.png` | Each type as a patch on maintained grass: outside corners, inside corners and a hole |
| 8 | `08a`–`08d_all_16_shapes_<material>.png`, plus `08_all_shapes_overview.png` | A sampler showing all 15 shapes for each material (single spots, diagonals both ways, strips, an L, a bay, a ring); the 16th is "none" |
| 9 | `09_forest_floor.png` | Trees on shaded grass, with wild grass at the edge |
| 10 | `10_flowered_by_path.png`, `10b_flowered_by_path.png` | Flowered grass along the track |
| 11 | `11_character_on_each_grass_1x.png` | The farmer on each grass type at normal zoom |

## Automated test results

**609 checks, all passing on two runs.** That's the 572 from Revision 1 plus 37 new; two Revision 1 checks were rewritten for supplied transitions.

**Rules for all six grass and dirt sheets:**

| Check | Result |
| --- | --- |
| Edge brightness shift at most 8 (now enforced on all six sheets) | Pass, all six |
| Edge detail 85–115%, no smoothing across joins, variations different, fully opaque | Pass, all six |
| No hard 1-pixel lines 16+ px long that would repeat as a grid (new) | Pass for five. Flowered is listed as a known art defect, so it's reported, not failed. |

**The four transition sheets** (meadow, shaded, wild, flowered), each 512 × 128 with 64 tiles. Each check passes on all four sheets (28 checks in all):

| Check | Result |
| --- | --- |
| Size | Pass |
| Only fully clear or fully solid pixels | Pass |
| Corner-bit order in all 4 variations | Pass |
| Side midpoints, covering inside corners, outside corners and diagonals | Pass |
| Every shape meets every compatible neighbour exactly | Pass, 0 stray pixels |
| Each shape's 4 variations differ | Pass |
| The full shape matches the ground sheet | Pass |

**The garden** uses the supplied ground and transition sheets, with no run-time edges: pass.

**Known art defects in the tests:**
- The known-defect list (`KNOWN_ART_DEFECTS` in `tests/smoke_test.gd`) holds exactly one entry: the flowered line.
- Once corrected art arrives, deleting that entry makes the check strict for flowered too.

## Edge brightness (largest shift between an edge band and the tile's middle, 0–255)

| Sheet | ChatGPT | Mine, whole sheet (enforced) | Mine, each variation (information only) |
| --- | --- | --- | --- |
| Meadow | 1.5 | **0.7** | 2.9, 2.0, 3.2, 1.7 |
| Shaded | 3.6 | **1.5** | 4.7, 2.7, 2.2, 7.7 |
| Wild | 3.5 | **2.9** | 1.9, 7.6, 8.2, 3.4 |
| Flowered | 3.9 | **4.6** | 7.4, 1.2, **16.3**, 5.4 |
| Maintained (Revision 4) | — | 3.5 | 8.6, 3.5, 10.2, 16.0 |
| Dirt (Revision 4) | — | 6.9 | 7.8, 5.9, 7.3, 13.7 |

**Method:**
- 3-pixel bands on each side, compared with the 16 × 16 middle of the tile, using luminance.
- Per sheet, each band is averaged over all four variations; the enforced value is the largest of the four sides.

**Single variations aren't enforced:** one variation measured alone varies a lot even in the approved sheets. For example, maintained variation 3 measures 16.0 and doesn't look framed in play. The flowered 16.3 is mostly the dark line (defect 2).

## Edge detail (edge band detail compared with the interior; target 85–115%)

| Sheet | Whole sheet | Each variation | Across joins |
| --- | --- | --- | --- |
| Meadow | 109% | 113, 105, 108, 108% | 97% |
| Shaded | 108% | 106, 108, 108, 108% | 96% |
| Wild | 109% | 110, 111, 106, 110% | 98% |
| Flowered | 105% | 106, 103, 109, 105% | 98% |

Every sheet and every variation is inside the target.

## Transition compatibility

- **Shapes:** all 16 configurations × 4 variations are correct on all four sheets.
- **On screen:** the samplers (screenshot 8) show every configuration with no gaps, overlaps or stray rectangles:
  - single spots: outside corners on all four sides;
  - diagonal pairs both ways (shapes 6 and 9), which meet at a point;
  - strips, an L, a bay (inside corners), and a ring with a hole.
- **With maintained grass:** the patches in screenshots 4–7 have ragged grass-blade edges, no straight lines, and no strip of other grass between the two.
- **With paths:** each grass type carries on under the track, so the track's edges sit directly on meadow and flowered grass (screenshot 10).
- **Between grass types:** forest shade to wild grass to meadow layers cleanly (screenshot 9).

## Remaining visual defects

1. **Maintained grass now clashes (the main artistic issue).**
   - **The mismatch:** the approved Revision 4 maintained grass is a dull olive (average colour 98, 131, 34) with diagonal streaks. Revision 2's meadow is a clean mid-green (88, 146, 32).
   - **The effect:** next to each other, the maintained lawn around the house reads as a faded, striped rug laid on the meadow (screenshots 1 and 2), and on its own it's now the most repetitive texture on screen (3a).
   - **What I can and can't do:** the brief forbids modifying Revision 4, so I've left it alone.
   - **Recommendation:** a maintained-grass Revision 5, in the same palette and style as Revision 2's meadow but shorter and tidier, with no diagonal streak. Until then the lawn won't look like it belongs.
2. **A dark line in flowered variation 3.**
   - **What it is:** a dark line one pixel wide running the full height of the tile, 27 px from its left edge. It looks like a seam left from building the sheet.
   - **Where it shows:** wherever that variation lands, including the transition tiles made from it, at normal zoom (screenshots 7, 10 and 11).
   - **Fix:** a one-line repaint of that variation; the rest of the sheet is fine.
3. **Flower density.**
   - **Small patches:** dense but believable (screenshot 10).
   - **Large areas:** the flowered grass reads as a solid carpet of flowers (3e).
   - **Placement fix:** flowered grass is for small patches, which is how the scene uses it.
   - **Optional art fix:** a lower-density variation or two would help larger areas.
4. **Meadow is fine-grained and uniform.**
   - **The improvement:** no rows or stripes any more.
   - **The remaining issue:** over a whole screen, meadow reads as an even carpet with little larger-scale variation (3b). In the scene it's broken up by everything else and looks good.
   - **Optional improvement:** a variation or two with a slightly lighter or darker patch would add depth to open fields.
5. **Meadow and wild are clearly different now.** Wild grass is taller and brighter, with seed heads (screenshots 6 and 9). No defect.
6. **Shaded grass** has no stripes. Under trees it reads as a deep, cool forest floor (screenshot 9) and is the best of the four. No defect.
7. **The farmer is clearly visible** on all five grass types at normal zoom (screenshot 11). He's least distinct on flowered, but still clear. No defect.
8. **Depth:** forest, then shaded, then wild, then meadow gives a real sense of depth at the forest edge (screenshots 1 and 9).
9. **Compared with the farm concept:**
   - **Matches:** the greens, and the forest floor.
   - **Missing:**
     - a softer, mown, lighter lawn around buildings (defect 1);
     - darker shading at grass edges;
     - shadows under trees, which belong to the shadow layer, not the ground tiles.
   - **Carried over:** the house sprite's baked-in grass rectangle, from last time.

## Changed files

**New art (copied unchanged):**
- `assets/env/env001/spring/ground_meadow_spring.png`, `ground_shaded_spring.png`, `ground_wild_spring.png`, `ground_flowered_spring.png`: replaced with Revision 2. Revision 1 is still in git history.
- `assets/env/env001/spring/blend_meadow_spring.png`, `blend_shaded_spring.png`, `blend_wild_spring.png`, `blend_flowered_spring.png`: new.
- `assets/env/env001/spring/README_batch2_revision2.txt`
- `art/source/env/batch2_revision2/`: the supplied previews and `validation.json`.

**Changed code:**
- `scripts/env_library.gd`: the eight new checksums. No code change was needed to use the transition sheets: the library already prefers supplied sheets.
- `scripts/env_test.gd`: two new sampler scenes, `ENV_SCENE=shapes` (all 15 shapes per material) and `ENV_SCENE=blobs` (organic patches on maintained grass).
- `tests/smoke_test.gd`:
  - **New checks:** edge brightness enforced on all six sheets; the thin-line check; 7 checks for each transition sheet.
  - **Updated:** the garden checks, for supplied transitions.
  - **New helpers:** `KNOWN_ART_DEFECTS`, `_thin_lines`, `_blend_sheet_report`.

**Docs:** `docs/env_stage_a1_batch2_r2.md`, `docs/stage_a1_batch2_r2/*.png`

No gameplay code, farm files, soil, cobble or Revision 4 files were changed.

## Performance impact

| | Revision 1 | Revision 2 |
| --- | --- | --- |
| Ground build time | 99 ms (with run-time edges) | 45 ms (supplied transitions) |
| Ground layers | 12 | 12 |
| Tiles | 1,302 | 1,302 |
| Extra memory | about 1 MB of run-time edge textures | none (the four transition sheets are ordinary imported textures, about 1 MB) |

Frame rendering is unchanged.

## Additional asset requirements

1. **Flowered (required):** `ground_flowered_spring.png` and `blend_flowered_spring.png` with variation 3's dark line removed. Same format.
2. **Maintained grass Revision 5 (recommended):**
   - **Files:** `ground_maintained_spring.png` (128 × 32), plus a matching `blend_maintained_spring.png` only if maintained should ever be drawn over other grass. Today it's the base layer, so no transition sheet is needed.
   - **Style:** match Revision 2's palette and technique (meadow averages about 88, 146, 32); shorter, tidier, slightly lighter blades for a mown lawn.
   - **No diagonal streaks,** and edge brightness within 8.
   - **This replaces approved Revision 4 art,** so it needs the owner's approval to request.
3. **Optional:** one lower-density flowered variation, and one meadow variation with a soft lighter or darker patch, for large areas.
4. **Carried over:** the farmhouse sprite without its baked-in grass base (buildings collection).

## Next steps

1. **Owner review:**
   - approve meadow, shaded and wild Revision 2;
   - request the flowered fix;
   - decide on maintained Revision 5.
2. **When the flowered fix arrives:** integrate it, remove its known-defect entry, and run the same screenshot set.
3. **Then the farm pass:**
   - add a materials map beside `farm_layout.gd`: maintained around the house and fields, meadow in the open, shaded under the orchard and forest and along the cliffs, wild at the edges and the overgrown south-east, flowered in small patches by the paths;
   - draw the playable farm with the ground layers. Collision, tilling and saves don't change.

Stage B and seasonal variations stay on hold.

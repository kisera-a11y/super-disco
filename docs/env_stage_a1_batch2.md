# Stage A.1: ENV-001 Batch 2, spring grass expansion

The four supplied spring grass sheets (meadow, shaded, wild, flowered) are in the environmental asset library and in a new designed test scene, the "garden":
- **Unchanged art:** used exactly as delivered (checksums tested), as native 32 × 32 tiles with nearest-neighbour filtering.
- **Revision 4 untouched:** the maintained grass, dirt and dirt transitions are the approved Revision 4 files.
- **Nothing else changed:** the cobblestone, soil, farm and gameplay are unchanged.

**Summary:**
- **Technically the batch passes:** edge detail, smoothing across joins, distinct variations and opacity are all within limits.
- **Visually it needs one more revision before approval:**
  - **Shaded grass has dark vertical stripes** every 32 px.
  - **Meadow and wild grass form horizontal rows** of repeated tufts.
  - **Flowered grass lines its flowers up in rows.**
  - **Meadow is much brighter and more saturated** than the approved maintained grass, so the two don't sit together well.

  All four have the same cause: a brighter or darker band along the tile edges. This report measures it and adds a check for it.

## Screenshots

All are at 960 × 640. Close-ups are the game camera zoomed in, with nearest filtering.

| # | File | Shows |
| --- | --- | --- |
| 1 | `stage_a1_batch2/01_full_test_scene.png` | The full garden scene |
| 2 | `02_five_grass_types.png` | The five grass types side by side, each a strip of its own full-screen render |
| 3 | `03_natural_environment.png` | All five in the designed scene |
| 4 | `04_closeup_maintained_to_meadow.png` | The maintained lawn around the house meeting the meadow |
| 5 | `05_closeup_shaded_under_forest.png`, `05b_closeup_shaded_under_lone_tree.png` | Shaded grass under the forest edge and under the lone tree |
| 6 | `06_closeup_wild_forest_boundary.png` | Wild grass along the forest edge |
| 7 | `07_closeup_flowered_by_path.png`, `07b_closeup_flowered_by_path.png` | Flowered patches by the track and the signpost |
| 8 | `08a`–`08e_large_area_<material>.png` | Each grass type filling the whole screen with nothing on it |
| 9 | `09_character_on_each_material.png` | The farmer on each grass type |
| 10 | `10_compare_rev4_vs_batch2.png` | The same scene, before batch 2 (grass types from the reference cuts) and with batch 2 |

**The garden scene** (`scripts/env_test.gd`, `GARDEN`):
- **Maintained:** a farmhouse with its tilled plot, well and mailbox on a maintained lawn.
- **Track:** a dirt track leaves the door and winds east and south through open meadow.
- **Forest edge** (top right): shaded grass under the trees, a ragged fringe of wild grass in front.
- **Lone tree:** stands in the meadow with its own patch of shade.
- **Overgrown corner** (bottom right): wild and shaded grass, a stump, a rock and pines.
- **Flowered:** three small, irregular patches, by the well, the signpost at the bend, and the track.
- **Boundaries:** none of them are straight. The original material lab is still available with `ENV_SCENE=lab` and is what the tests use.

## Automated test results

**572 checks, all passing on two runs.** That's the 542 from Revision 4 plus 30 new:

| New check | Result |
| --- | --- |
| All 9 supplied spring files byte-for-byte as delivered (replaces the 5-file version) | Pass |
| Meadow, shaded, wild, flowered: supplied, 128 × 32 | Pass (4) |
| Each of the 4 new sheets: edge detail 85–115%, no smoothing across joins, variations different, fully opaque | Pass (16) |
| Maintained and dirt: no edge band brighter or darker than the tile (new, at most 8 of 255) | Pass (2): maintained 4, dirt 7 |
| The garden uses all five grass types | Pass |
| The new types come from the supplied sheets; their edges are made at run time (none supplied) | Pass |
| Whole tiles are drawn straight from the supplied sheet | Pass |
| Edge tiles show the supplied pixels unchanged wherever they're solid | Pass |
| Meadow continues under the track's edge, so no strip of other grass shows between them | Pass |
| No grass tile repeats the variation beside or above it | Pass |
| Decorations stay light on supplied grass (26 in the garden) | Pass |
| The garden ground builds in under a second | Pass |

**Edge brightness is reported, not enforced, for batch 2.** The new edge-brightness check is enforced on the approved sheets. Batch 2 would fail it, so its results are printed as a report line instead of failing the suite. Once a corrected batch arrives, it will be enforced on those too.

**Revision 4 results** are documented in `env_stage_a1_rev4.md`.

## Edge-detail measurements

**Method:** the same as for Revision 4. Detail is the average red + green + blue change between neighbouring pixels; the edge is the outer 4-pixel band; the interior is the middle 24 × 24.

| Sheet | Whole sheet | Each variation | ChatGPT | Across joins | Edge brightness shift |
| --- | --- | --- | --- | --- | --- |
| Meadow | **88%** | 98, 84, 85, 86% | 83% | 79% | **25** of 255 (top edge brighter) |
| Shaded | **91%** | 94, 88, 86, 97% | 85% | 93% | **17** (right edge darker, top brighter) |
| Wild | **92%** | 101, 83, 89, 98% | 87% | 86% | **18** (top brighter) |
| Flowered | **88%** | 94, 85, 87, 86% | 83% | 76% | **16** (right edge darker) |
| Maintained (Revision 4) | 114% | 115, 111, 114, 115% | ~107% | 95% | 4 |
| Dirt (Revision 4) | 89% | 89, 90, 94, 83% | ~97% | 73% | 7 |

**Results:**
- **Whole sheets:** all four new sheets meet the 85–115% target on my measure.
- **Single variations:** meadow 1 (84%) and wild 1 (83%) fall just short. So does dirt 3 (83%) from Revision 4.
- **Why ChatGPT's figures are lower:** they include the wrap-around join, which their README describes as "periodic wrap".

**Edge brightness is what's actually wrong.** Edge detail is fine, but the edges are brighter or darker than the tile itself, so the tile outline shows on screen. The approved sheets stay within 4–7 levels; batch 2 is 16–25.

## Visual defects

1. **Stripes in the shaded grass (blocking).**
   - **What it looks like:** a dark vertical line every 32 px, very obvious under the forest and on a large area (screenshots 5 and 8c).
   - **Cause:** the right edge is about 11 levels darker than the tile; the top edge is about 11 brighter.
2. **Repeating rows in meadow and wild (blocking for large areas).**
   - **What it looks like:** every tile has its tall tuft near the bottom middle and a brighter top edge, so open meadow reads as neat horizontal rows (screenshot 8b). Wild grass does the same, less strongly (8d).
   - **Why it matters:** meadow is the most common grass in the scene and will cover most of the farm.
3. **Flowers in rows.** The flowered grass puts its flowers in horizontal bands, with a darker right edge (8e). In small patches (screenshot 7) it looks good; only large areas show the rows. The flower density itself is fine for patches.
4. **Colour mismatch between maintained and meadow.**
   - **The colours:** meadow is a bright yellow-green with almost no blue (average colour 103, 140, 10); the approved maintained grass is a duller olive (98, 131, 34).
   - **The effect:** side by side, the maintained lawn looks grey and faded, and the soft edge between them is obvious (screenshots 4 and 10). Compared with the reference-cut version of the same scene (screenshot 10, left), the batch 2 scene is more saturated and less cohesive.
   - **The question:** one of the two needs to move toward the other. Since maintained is approved, the simplest fix is to tone meadow down.
5. **Shaded against the other grass types.** Shaded is a deep blue-green (38, 96, 43). Under trees it reads well as shade (screenshot 5b), but where it meets wild grass the change is sudden, because neither has an in-between shade.
6. **Wild and meadow look alike.** At game size the wild grass is only slightly darker and taller than meadow (screenshot 6). It needs a clearer identity: longer, more uneven blades, a few seed heads or brown stalks.
7. **Transitions work but are generated.** The batch has no transition sheets, so I draw each new type's edges at run time: the supplied tiles seen through the soft grass-edge masks generated from the reference sheets.
   - **Pixels:** the supplied pixels themselves are never changed; only their edge opacity is.
   - **The result:** soft, natural edges with no rectangles (screenshots 4, 6 and 7). The soft fade isn't strict pixel art; transition sheets drawn for these materials would be crisper.
   - **Gaps:** each grass type now carries on under the types and paths above it, so no strip of maintained grass shows between meadow and the track, or between shaded and wild.
8. **The farmer stands out** on all five types (screenshot 9). He's least distinct on wild and flowered, where the ground is busiest, but still clear thanks to his outline.
9. **The house sprite** carries a rectangle of its own baked-in grass around its base (screenshot 1). This existing asset needs a version with a transparent base, from the buildings art.

## Changed files

**New art (copied unchanged):**
- `assets/env/env001/spring/ground_meadow_spring.png`, `ground_shaded_spring.png`, `ground_wild_spring.png`, `ground_flowered_spring.png`
- `assets/env/env001/spring/README_batch2.txt`
- `art/source/env/batch2/`: the two supplied previews.

**Changed code:**
- `scripts/env_library.gd`: the batch 2 checksums, and lighter decorations for supplied materials (no extra flowers on flowered grass).
- `scripts/ground_layers.gd`:
  - **Run-time edges:** for supplied grass with no transition sheet, the edges are built at load time from the supplied tiles and the grass-edge masks; whole tiles come straight from the supplied sheet.
  - **Grass under neighbours:** each grass type carries on under the layers above it.
  - **Variation picker:** never repeats the left or upper neighbour.
  - **Other:** build-time measurement, and a `cut_only` option for comparisons.
- `scripts/env_test.gd`: the designed `GARDEN` scene with props, plus view modes: `ENV_SCENE=lab`, `ENV_PLAIN=<material>`, `ENV_FARMER=1`, `ENV_CUT=<materials>`.
- `tests/smoke_test.gd`: the 30 new checks, and an edge-brightness measurement helper.

**Docs:** `docs/env_stage_a1_batch2.md`, `docs/stage_a1_batch2/*.png`

## Performance impact

| | Before batch 2 | With batch 2 |
| --- | --- | --- |
| Ground build time | 48 ms | 76 ms |
| Ground layers | 12 | 12 |
| Tiles | 1,302 | 1,302 |

- **Build time:** the 28 ms difference is building the four run-time edge sheets. It happens once, when the scene loads; drawing frames costs the same as before, since there are no extra layers or tiles.
- **Memory:** about 1 MB more (four 512 × 128 edge textures).
- **If supplied transition sheets replace the run-time edges,** the build-time cost goes away.

## Additional artwork requirements (for ChatGPT)

**1. Corrected versions of the four sheets.** Same names and format: 128 × 32, four 32 × 32 variations side by side, fully opaque RGBA.
- **Edge brightness:** each edge band (outer 3 px) within ±8 levels of the tile's middle.
- **Edge detail:** 85–115% of the interior, per variation.
- **Tuft and flower placement:** different in each variation (not always bottom-centre or in rows).
- **Meadow colour:** move it toward the maintained grass (less yellow, a touch more blue in the greens).
- **Wild grass:** more distinct (longer, uneven blades, a few seed heads or dry stalks).

**2. Optional: crisper transition sheets** to replace the run-time edges:
- **Files:** `blend_meadow_spring.png`, `blend_shaded_spring.png`, `blend_wild_spring.png`, `blend_flowered_spring.png`.
- **Format:** each 512 × 128 RGBA, laid out exactly like `blend_dirt_spring.png`:
  - columns are the shapes 0–15 (corner bits: top-left 1, top-right 2, bottom-left 4, bottom-right 8);
  - rows are the four variations;
  - column 0 is empty and column 15 is the full tile.
- **Pixels:** the material is opaque where its corners are set and transparent elsewhere, with only fully clear or fully solid pixels. Edges should be ragged grass blades, not straight lines.
- **Side midpoints:** solid where both corners of that side are set, clear where neither is, so neighbours join.
- **Drawing order:** maintained, meadow, flowered, shaded, wild, then the paths. Each sheet draws over the ones before it, so it only needs edges against "anything beneath".
- **What happens on arrival:** the library uses them automatically and drops the run-time edges for that material.

**3. Buildings:** the farmhouse (`house.png`) without its baked-in grass base. This belongs to the buildings collection, but it showed up here.

## Recommended corrections

1. Correct the four sheets as in "Additional artwork requirements" item 1. Shaded first, then meadow.
2. Decide which colour leads: tone meadow down to match the approved maintained grass, or ask for a brighter maintained grass to match meadow.
3. Optionally, ask for the four transition sheets for crisper edges.
4. Once corrected, I'll enforce the edge-brightness check on all six sheets.

## Recommended next milestone

1. **Finish Batch 2:** a corrected Batch 2, checked with the same tests and screenshots.
2. **Approve the five grass types and the dirt together,** in the garden scene.
3. **Convert the farm's ground (Stage A.1 farm pass):** add a materials map beside `farm_layout.gd`:
   - maintained around the house and fields;
   - meadow over the open land;
   - shaded under the orchard and along the cliffs;
   - wild at the forest edges and the overgrown south-east.

   Then draw the farm with the ground layers. Collision, tilling and saves don't change.

Stage B and other seasons stay on hold until then.

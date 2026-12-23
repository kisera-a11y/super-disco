# Stage A.1: ENV-001 Revision 4 integration

The three Revision 4 files replace Revision 3 in the isolated test area:
- **Unchanged:** they're used exactly as supplied (checksums are checked by the tests), as native 32 × 32 tiles with nearest-neighbour filtering.
- **Soil:** the soil is still the first spring batch's.
- **Nothing else changed:** no gameplay code, no farm and no other season.

**Summary:**
- **The checkerboard is fixed:** edge detail is back to the level of the tile interior.
- **The tiles pass every technical check,** including the 12 new permanent ones.
- **The art now has a different visual problem:** a clearly repeating pattern on open grass and on dirt paths (defects 1 and 2). It isn't a grid of squares any more, but it's still regular enough to notice on a large lawn.

## Screenshots

All are at 960 × 640. "Close-up" means the game camera zoomed in, with nearest filtering.

| # | File | Shows |
| --- | --- | --- |
| 1 | `stage_a1_rev4/1_full_test_area.png` | The full test area |
| 2 | `stage_a1_rev4/2_plain_grass_area.png` | A full screen of maintained grass with nothing on it (new `ENV_PLAIN=1` mode) |
| 3 | `stage_a1_rev4/3_closeup_maintained_grass.png` | Maintained grass close-up, plain |
| 4 | `stage_a1_rev4/4_closeup_dirt_path.png` | The dirt path close-up |
| 5 | `stage_a1_rev4/5_transition_shapes.png` | The sampler: all 15 dirt shapes (single spots, diagonal pairs, strips, L-shapes, bays) |
| 6 | `stage_a1_rev4/6_compare_rev3_rev4.png` | Revision 3 and Revision 4, full test area |
| 6b–6d | `6b_compare_plain_grass.png`, `6c_compare_grass_closeup.png`, `6d_compare_dirt_closeup.png` | The same comparison: plain lawn, grass close-up, dirt close-up |
| 7 | `stage_a1_rev4/7_character_on_terrain.png` | The farmer on the grass beside the path |

## Automated test results

**542 checks, all passing on two runs:** the 530 existing checks plus 12 new permanent ones. The new checks run on every future batch.

| New check | Revision 4 | Limit |
| --- | --- | --- |
| Grass: edge detail compared with the interior | 114% (variations 115 / 111 / 114 / 115%) | 85–115% |
| Dirt: edge detail compared with the interior | 89% (variations 89 / 90 / 94 / 83%) | 85–115% |
| Grass: detail across every tile join (all 16 pairs, sideways and up-down) | 95% of interior | at least 70% |
| Dirt: detail across every tile join | 73% of interior | at least 70% |
| Grass: variations are different pictures (closest pair, brightness correlation inside the tile) | 0.29 | under 0.5 |
| Dirt: variations are different pictures | 0.21 | under 0.5 |
| Grass and dirt sheets fully opaque | Yes | — |
| All 64 transition tiles use only fully clear or fully solid pixels | Yes | — |
| Shape 0 empty, shape 15 all dirt, shapes 1–14 mixed, in all 4 variations (order) | Yes | — |
| Each shape's 4 variations differ | Yes | — |
| Every transition side meets its neighbour cleanly, including the diagonal shapes 6 and 9 | Yes | — |

The existing checks also still pass on Revision 4:
- **Files:** byte-for-byte as supplied, at the requested sizes.
- **Seams:** none, horizontally or vertically, in any order.
- **Corner bits:** every shape's corners match its bits, and all 64 tiles meet every compatible neighbour with 0 stray pixels.
- **Fill tile:** shape 15 matches the plain dirt sheet.
- **Test area:** all 15 dirt shapes appear on screen; nearest filtering; no collision; decorations stay reduced (40).

**Revision 3 would fail the new checks:** its edge detail is 37–39% and its join detail 40–44%. The checks catch the checkerboard problem.

## Edge-detail measurements

**Method:** detail is the average colour change (red + green + blue) between each pixel and its right-hand and lower neighbours.
- **Edge detail:** detail in the outer 4-pixel band on all four sides, compared with the 24 × 24 interior.
- **Join detail:** detail in the 8-pixel band straddling each join (4 px each side), compared with the 16 × 16 core.

| Sheet | Your measurement | Mine | Join |
| --- | --- | --- | --- |
| Grass | ~107% | 114% | 95% |
| Dirt | ~97% | 89% | 73% |

The gaps between the two edge measurements are only down to the method (band width, colour weighting). Both put the sheets inside 85–115% as a whole. On my measure, **dirt variation 3 alone is 83%**, just under the target. The dirt's join figure of 73% is close to the 70% minimum.

## Tile compatibility results

**Ground sheets:**
- Every variation joins every other, sideways and up-down, with no visible seam.
- **Duplicated edge pixels:** the left and right edge columns of each tile are identical, as are the top and bottom rows, and all four variations share them. Every join therefore has two identical pixel columns side by side. It doesn't produce a visible line at game size, but it adds to the regular rhythm in defect 1.

**Transition sheet:**
- All 64 tiles are correct.
- The alpha masks are identical to Revision 3's. Only the colours changed.

## Remaining visual defects

1. **The grass repeats noticeably (the main issue).**
   - **What it looks like:** on a plain lawn (screenshot 2), the grass forms a regular pattern of the same blade clump about every 32 px, with diagonal light streaks running from the upper left to the lower right across the whole screen. Screenshot 3 shows the same thing close up.
   - **Not the placement:** I checked the variation placement. Neighbouring tiles share a variation about 25% of the time, as chance predicts, with no diagonal bias.
   - **Cause:** each variation is built the same way, with one dark clump near the middle and a light streak running diagonally. The edges continue the streak into the neighbouring tile, so the streaks line up.
   - **Fix (artwork):**
     - vary where the clumps sit (off-centre, a different spot in each variation, sometimes two small clumps or none);
     - break up the diagonal streak, or run it in a different direction per variation;
     - 8 variations instead of 4 would also help. The library takes any multiple of 4 with no code change.
2. **The dirt repeats.** The pebbles form a visible regular grid along the path (screenshot 4), for the same reason: each tile has a similar pebble cluster in a similar place. **Fix:** spread the pebbles unevenly, and leave some variations with almost none.
3. **Grass-to-dirt edges are good.** There's grass overhanging the dirt and a ragged, natural line, and the diagonal shapes are clean two-corner joins (screenshot 5). There's no defect here. The slight softness at some edges, where the dirt shading fades, is fine.
4. **Colour:** the new grass matches the meadow, flowered and wild patches well, and the path reads clearly against it (screenshot 1). No defect.
5. **The farmer stands out clearly** against both the grass and the dirt (screenshot 7). His dark outline separates him from the busy grass. No defect.
6. **In the full scene** (screenshot 1) the repetition is softened by the other grass types, but it shows on any open stretch of maintained grass. The farm has large open lawns, so this will matter when the farm is converted. I haven't added decorations to hide it.

## Changed files

- `assets/env/env001/spring/ground_maintained_spring.png`, `ground_dirt_spring.png`, `blend_dirt_spring.png`: replaced with Revision 4, unchanged. Revision 3 is still in git history.
- `assets/env/env001/spring/README_revision4.txt`: the supplied README.
- `scripts/env_library.gd`: the new checksums.
- `scripts/env_test.gd`: `ENV_PLAIN=1` shows a plain lawn of the base grass, for judging repetition.
- `tests/smoke_test.gd`: the 12 new permanent tile-quality checks, plus helpers that measure detail, join detail and how alike two variations are.
- `docs/env_stage_a1_rev4.md`, `docs/stage_a1_rev4/*.png`

No gameplay code, no soil, and nothing on the farm was changed.

## Known limitations

- **Repetition isn't tested:**
  - The new checks catch a grid of squares and copied variations, but not the same layout repeated in every variation (defects 1 and 2).
  - That's hard to measure reliably. The plain-lawn screenshot is the dependable check for now.
  - A check comparing the large-scale brightness pattern between variations could be added later.
- **Soil:** still the first spring batch's, with the green corner dots reported before.
- **Other materials:** the other grass types, the cobblestone and the decorations are still the art cut from the reference sheets.
- **Scope:** spring only, and only the test area; the farm is not converted.

## Recommended next steps

1. **Decide on the repetition:**
   - **(a)** Ask for a Revision 5 that breaks up the clump and pebble placement and the diagonal streak (recommended before converting the farm, which has large open lawns).
   - **(b)** Approve Revision 4 as it is and revisit later.
2. **After final approval:** convert the farm's ground. Stage B and other seasons stay on hold until then.

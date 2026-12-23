# Stage A.1: ENV-001 Revision 3 integration

The three Revision 3 files replace the first spring batch's grass, dirt and dirt blend in the isolated test area:
- **Unchanged:** they're used exactly as supplied (checksums are checked by the tests), as native 32 × 32 tiles with nearest-neighbour filtering.
- **Soil:** this revision doesn't include soil, so the soil is still the first spring batch's.
- **Nothing else changed:** no gameplay code, no farm and no other season.

**A visual defect needs a decision before final approval:** the tiles form a visible grid in the game (see "Defects found" below). As instructed, the artwork has not been modified.

## Screenshots

All are at 960 × 640. The close-ups are the game camera zoomed in, with nearest filtering.

| # | File | Shows |
| --- | --- | --- |
| 1 | `stage_a1_rev3/1_full_test_area.png` | The full test area |
| 2 | `stage_a1_rev3/2_closeup_maintained_grass.png` | Maintained grass |
| 3 | `stage_a1_rev3/3_closeup_dirt_path.png` | The dirt path and its edges |
| 3b | `stage_a1_rev3/3b_closeup_dirt_shapes.png` | The sampler: single spots, diagonal pairs, strips and L-shapes, all 15 dirt shapes |
| 4 | `stage_a1_rev3/4_compare_side_by_side.png` | The first spring batch next to Revision 3, full screen |
| 4b, 4c | `stage_a1_rev3/4b_compare_grass_closeup.png`, `4c_compare_dirt_closeup.png` | The same comparison, close up |

## Automated test results

**530 checks, all passing, on two runs.** Revision 3 needed no new code: only the recorded checksums changed. The checks that cover this art:

| Check | Result |
| --- | --- |
| Files are byte-for-byte as supplied | Pass |
| Sizes: 128 × 32 and 512 × 128 | Pass |
| Four different variations per sheet | Pass |
| No seams in any order, sideways and up-down | Pass. The worst join is 0.22× a normal pixel step. |
| 16 shapes × 4 variations: column 0 empty, corners match their bits (TL 1, TR 2, BL 4, BR 8) | Pass |
| Every shape meets every compatible neighbour, in every variation | Pass, 0 stray pixels |
| The all-dirt shape matches the plain dirt sheet | Pass |
| Transparency: only fully clear or fully solid, and the plain sheets fully solid | Pass. There are no semi-transparent pixels. |
| All 15 dirt shapes appear in the test area | Pass |
| Nearest filtering, no collision, decorations stay reduced (40) | Pass |

## Defects found

1. **A visible grid (blocking).**
   - **Cause:** the README says "common edge bands blended". Each grass and dirt tile has an outer band about 4 px wide that is smoothed into one flat colour, shared by all four variations.
   - **Effect:** the joins are seamless, but every tile reads as a detailed square inside a plain frame. A screen of grass looks like a checkerboard (screenshots 1 and 2), and the dirt path shows the same crosshatch (screenshot 3).
   - **Measured:**

     | Sheet | Detail in the 4 px edge band, compared with inside the tile |
     | --- | --- |
     | Revision 3 grass | 37% |
     | Revision 3 dirt | 39% |
     | First spring batch | 87–90% |

   - **Why the tests passed:** the seam check only compares pixels across a join, and those match exactly. A new check would be needed for this kind of grid.
   - **Fix (artwork, not code):** carry the full grass detail (blades, highlights) right up to the edges. Make each edge continue into the opposite edge (wrap-around tiling), not fade into a band. Variations can share the same edge pixels, but those edges need the same detail as the middle of the tile.

2. **Blend tiles have the same banding.** The dirt-shape tiles inherit the bands, so faint lines run across paths and dirt patches at the half-tile positions (screenshot 3b). The same fix applies.

3. **Diagonal shapes.** Shapes 6 and 9 now meet as two corners touching at a single point, a diamond. That's correct and clean (screenshot 3b, top left). There's no defect: the striped band from the first batch is gone.

4. **Variations are close.** The dirt variations correlate 0.93 with each other and the grass 0.82, so they are very similar. Once the grid is fixed this is probably fine, but more different dirt variations would hide repetition on long paths.

5. **Colour against the other grass types.** Revision 3's grass is brighter and more yellow-green than the first batch's. It sits well next to the meadow, flowered and wild patches (screenshot 1), so this is no longer a problem.

## Known limitations

- **One patch of grass type:** only the maintained grass and the dirt come from Revision 3. The other grass types, the cobblestone and the decorations are still the art cut from the reference sheets. The soil is still the first spring batch's, so the plots still show the green corner dots reported last time.
- **Spring only;** no other seasons.
- **The farm** still uses its Stage A art.
- **The grid** isn't caught by the automated checks. I can add a check that compares detail at the tile edges with the inside, if you want it enforced.

## Changed files

- `assets/env/env001/spring/ground_maintained_spring.png`, `ground_dirt_spring.png`, `blend_dirt_spring.png`: replaced with the Revision 3 files, unchanged. The first batch is still in git history.
- `assets/env/env001/spring/README_revision3.txt`: the supplied README.
- `scripts/env_library.gd`: the new checksums.
- `docs/env_stage_a1_rev3.md`, `docs/stage_a1_rev3/*.png`

## Next steps

1. **Decide on the grid:**
   - **(a)** Return the grass and dirt sheets for an edge fix (recommended).
   - **(b)** Approve as is, for now.
2. **After final in-game approval:** convert the farm's ground, as planned. Stage B and other seasons stay on hold.

# ENV-002 R1: natural rocks validation report

**For ChatGPT review before ENV-002 R2.** The package was installed exactly as delivered and tested in a separate rock validation scene. Nothing in the playable game uses it:
- no mining, destruction or resource drops;
- no farm changes;
- the approved spring terrain is unchanged.

## Summary

| | Verdict |
| --- | --- |
| **Technical** | **Passes integration:** files, atlases, alpha, origins, Y-sort, collision and import all check out. Two art defects are confirmed: **87 pinholes inside 19 rocks**, and 3 loose specks in 2 debris sprites. |
| **Artistic** | **Direction works; R2 needed for clean-up and grounding.** The rocks fit the palette and read well on all five grasses, but they need: the colour-key damage repaired (pinholes and notches), a contact shadow, and natural size variation within each category. |

**Recommendation: revise (R2).** No implementation change would fix any of the defects below; each needs corrected artwork.

## What was installed

- `assets/env/env002/rocks/sprites/`: 45 sprites, as supplied.
- `assets/env/env002/rocks/atlases/`: 7 atlases, as supplied.
- `assets/env/env002/rocks/manifest.json`
- `assets/env/env002/rocks/README_r1.md`
- `art/source/env/env002_r1/preview.png`

All 53 files are checked byte for byte by the automated tests (MD5s in `scripts/rock_library.gd`).

**Counts:**

| Category | Sprites | Sprite size |
| --- | --- | --- |
| small | 8 | 32 × 32 |
| medium | 8 | 32 × 32 |
| large | 5 | 64 × 64 |
| boulder | 4 | 96 × 96 |
| mossy | 6 | 64 × 64 |
| cluster | 6 | 64 × 64 |
| debris | 8 | 32 × 32 |
| **Total** | **45** | |

Large has 5 sprites rather than 8, as the package README says. That's noted, not treated as a defect, and nothing was duplicated.

**New code** (the playable game doesn't load any of it):
- `scripts/rock_library.gd`: reads the manifest, loads each sprite or its atlas region, works out footprints, and builds a placed rock.
- `scripts/rock_test.gd` and `scenes/rock_test.tscn`: the validation scene.
- `tests/smoke_test.gd`: the rock checks.

## Import and scale

- **Import:** lossless, with no mipmaps. Drawn with nearest filtering, the project default. Checked by the tests for all 52 PNGs.
- **Scale:** drawn at 1:1, the established pixel scale. No upscaling: there are no duplicated pixel rows or columns. The "every pixel different" texture, with a high colour count, matches the approved grass and trees.

**Visible size compared with the farmer** (34 × 48):

| Category | Visible size (px) | Compared with the farmer |
| --- | --- | --- |
| small | 19–20 × 14–15 | knee height |
| medium | 30 × 21–26 | waist height |
| large | 44 × 36–40 | chest height |
| mossy | 44 × 32–48 | up to his height |
| boulder | 59–60 × 51–63 | taller than him (up to 1.3×) |
| cluster | 48 × 31–33 | |
| debris | 28 × 13–26 | flat; grass tufts make some taller |

The proportions between categories read correctly (screenshot 02).

**Scaling problem: every rock in a category is exactly the same width.**
- **Widths:** all 8 medium rocks are 30 px wide, all large and mossy rocks 44 px, all clusters 48 px, all debris 28 px, and all boulders 59–60 px. This matches the README: each rock was resized to fit its cell.
- **Consequences:**
  - **No size variety:** a field of rocks lacks natural variation in size; the variety is only in shape.
  - **Uneven pixel density:** rocks that were different sizes in the concept now have different pixel densities. One rock's detail is finer than its neighbour's.
- **Cramped medium rocks:** each medium rock reaches 1 px from the edges of its 32 px cell, leaving no room for a shadow or a slightly bigger variant.

## Transparency and edges

| Check | Result |
| --- | --- |
| Alpha | Only fully clear or fully opaque pixels in every sprite; no partial alpha and no soft halos. **Pass** |
| Colour-key fringe | No magenta or keyed-colour fringe on outlines. **Pass** |
| Atlas regions | Every manifest rect is pixel-identical to its sprite file (45 of 45). **Pass** |
| **Pinholes** | **87 enclosed transparent pixels or groups inside 19 of the 31 single rocks.** The ground shows through as green dots in crevices. **Defect** |
| **Edge notches** | Gaps bitten into the outline, open to the outside. Most visible at the bases of large_04, mossy_01 and boulder_01. **Defect** (same cause) |
| **Loose specks** | debris_06: two 1 px specks at (29, 21) and (29, 24). debris_07: a 2 px speck at (28, 12). **Defect** |
| Gaps inside clusters and debris | 64 enclosed gaps in clusters, 25 in debris. Some are real gaps between stones, so they're reported but not failed; the larger ones look like the same keying damage. **Info** |

**Pinholes by sprite** (enclosed holes; full map in `06b_source_pinholes_magnified.png`):

| Category | Sprites with pinholes |
| --- | --- |
| medium | medium_01 1, medium_04 1, medium_05 1, medium_06 2 |
| large | large_01 2, large_02 5, large_03 2, large_04 4, large_05 9 |
| boulder | boulder_01 7 (one 18 px hole at (63, 67)), boulder_02 5, boulder_03 8 (13 px at (55, 63)), boulder_04 7 |
| mossy | mossy_01 4, mossy_02 7, mossy_03 8, mossy_04 6, mossy_05 2, mossy_06 6 |

All 8 small rocks are clean.

**Likely cause:** the colour key removed dark crevice and shadow pixels that were close to the background colour. Exact coordinates of every hole are in the magnified map, and can be produced as a list on request.

## Y-sort

- **Origins:** every origin is 1 px below the rock's lowest opaque row, centred on it, as the manifest says.
- **How a rock is placed:** a placed rock's node sits at its origin with the sprite drawn above, so the existing Y-sort compares rocks with characters at their base.
- **Results** (screenshot 07):
  - a farmer stopped below any rock is drawn in front of it;
  - a farmer stopped above any rock is drawn behind it;
  - walking just behind a boulder hides him behind it, except for his hair.

## Collision

The manifest leaves footprints to be reviewed, so I set them like this:
- **Everything except debris blocks.** Debris has no collision at all.
- **Shape:** each footprint is a horizontal capsule with its bottom edge on the base line. Rounded ends let the farmer slide round a rock rather than catch on a corner.
- **Width:** the rock's base width (its opaque span across the bottom third), 2 px in on each side.
- **Depth:** 45% of that width, at least 6 px.

| Category | Footprint (w × h, px) |
| --- | --- |
| small | 14–16 × 6 |
| medium | 26 × 7–9 |
| large | 40 × 13–14 |
| mossy | 40 × 11–17 |
| boulder | 55–56 × 18–22 |
| cluster | 43–44 × 11–12 |
| debris | none |

**Movement tests:** run for every one of the 45 rocks in the automated suite, using the real player's collision circle and sort point (8 px circle, feet 13 px below the node). All pass:
- walking up from below stops exactly at the base, and the farmer sorts in front;
- walking down from above stops at the footprint, and he sorts behind;
- from the left and from the right, he stops at the footprint's ends;
- walking past just in front, or just behind, isn't blocked;
- debris never blocks; he walks straight over it.

**Note for later:** small rocks block, the same as the farm's current small rocks. If small rocks should be walk-over scenery instead, that's a one-word change per category.

## Against the five approved grass materials (screenshot 08)

Each category was tested on maintained, meadow, shaded, wild and flowered grass:
- **Stone:** the mauve-grey stone reads clearly on all five grasses.
- **Maintained and wild:** the moss on mossy rocks and boulders is a bright yellow-green, close to maintained and wild grass, so their mossy tops blend into those grasses.
- **Shaded:** the grass tufts baked into cluster_05, cluster_06 and debris_06 to 08 are brighter than shaded grass, so they look pasted on there. They suit meadow and wild.
- **No contact shadow (all five):** nothing darkens the ground at the base, so on bright grass the rocks look placed on top rather than sitting in the ground. This is the main artistic issue after the pinholes.

## Scenes (screenshots 03 to 05)

- **Forest boundary:** boulders and mossy rocks along the shaded-to-wild edge make a convincing tree line. This is the strongest use of the set.
- **Meadow:** scattered small and medium rocks read well. Because every rock in a category is the same width, the scatter looks slightly uniform.
- **Dirt paths:** the stone colour is distinct from the dirt path, and debris sits naturally along path edges.

## Screenshots (`docs/env002_r1/`)

| # | File | Shows |
| --- | --- | --- |
| 1 | `01_collection_from_atlases.png`, `01b_collection_source_3x_on_magenta.png` | All 45 rocks drawn from the 7 atlases; the source sprites at 3× on magenta, with origins marked |
| 2 | `02_player_beside_each_size.png` | The farmer beside one rock of each category |
| 3 | `03_forest_boundary.png` | Formations along a forest edge |
| 4 | `04_meadow_scatter.png` | Rocks scattered through a meadow |
| 5 | `05_dirt_paths.png` | Rocks beside dirt paths |
| 6 | `06_edges_magnified_in_game.png`, `06b_source_pinholes_magnified.png` | Edges in the game at 4–5×; the source sprites at 5× with every pinhole and speck marked |
| 7 | `07_collision_and_ysort_debug.png`, `07_debug_overview.png` | Footprints, origins and sort points, with farmers walked into rocks from every side |
| 8 | `08_every_category_on_five_grasses.png` | Every category on each of the five grasses |

## Automated checks

See the test run at the end of this report. The suite adds these rock checks:

**Assets:**
- the 53 checksums;
- the manifest counts;
- the import settings;
- sprite sizes;
- atlas regions matching the sprites;
- binary alpha;
- origins;
- native pixel scale;
- footprints.

**Movement and Y-sort:** 8 checks for each of the six blocking categories, and 2 for debris.

**Known art defects:** pinholes and loose specks are listed in `KNOWN_ROCK_DEFECTS`, so they're reported rather than failed. Deleting an entry once R2 fixes it makes that check strict.

## Requests for ENV-002 R2

1. **Repair the colour-key damage.**
   - Fill every enclosed pinhole and edge notch with rock pixels (map in `06b`).
   - Remove the 3 loose specks in debris_06 and debris_07.
   - Better still, extract with a key that can't match dark rock colours, or paint the dark crevices back in by hand.
2. **Add a contact shadow.** A soft dark band at each rock's base, kept to 1-bit alpha: either a dithered dark band, or a separate shadow sprite per rock drawn under it. Say which; a separate sprite is easier to keep consistent.
3. **Restore natural size variation.**
   - Don't resize each rock to a fixed width. Within a category, rocks can vary by about ±15%.
   - Keep the original pixel scale consistent across all sprites.
   - Medium rocks need at least 2 px clear on each side of their 32 px cell.
4. **Moss and tufts.**
   - Move the moss slightly toward a cooler, deeper green, so mossy rocks don't vanish against maintained and wild grass.
   - Ship tuft-free versions of cluster_05, cluster_06 and debris_06 to 08, or make the tufts a separate overlay, so the same rock works on shaded grass.
5. **Keep everything that works:**
   - the manifest format, origins (1 px below the base, centred), cell sizes and atlas layout;
   - 1-bit alpha;
   - the palette;
   - the 5 large rocks (no padding).

Mining, destruction, resource drops and farm placement stay on hold until ENV-002 is approved.

## Test run

**669 automated checks, all passing on two runs.** That's the 610 from before plus 59 new rock checks. Two known art defects are reported, not failed: the pinholes and the loose specks.

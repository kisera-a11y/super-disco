# Stage A.1: ENV-001 spring batch integration

The five supplied PNGs from `ENV-001_spring_batch.zip` are in the isolated test area, **exactly as delivered**:
- **Storage:** they're in `assets/env/env001/spring/`. Their checksums are recorded and checked by the tests.
- **Rendering:** native 32 × 32 tiles, nearest-neighbour filtering, no scaling, no regeneration.
- **The farm is unchanged.**

This report lists the visual problems found in the supplied art. **Nothing in the artwork has been modified.**

## Screenshots

All are at the game's resolution (960 × 640). The close-ups are the game camera zoomed in, with nearest filtering.

| # | File | Shows |
| --- | --- | --- |
| 1 | `stage_a1_spring/1_full_test_area.png` | The full test area |
| 2 | `stage_a1_spring/closeup_2_maintained_grass.png` | Maintained grass |
| 3 | `stage_a1_spring/closeup_3_dirt_path.png` | The dirt path and its edges |
| 3b | `stage_a1_spring/closeup_3b_dirt_shapes.png` | The shape sampler: single spots, diagonal pairs, strips and L-shapes |
| 4 | `stage_a1_spring/closeup_4_plots.png` | Dry and watered plots side by side |
| 5 | `stage_a1_spring/5_compare_side_by_side.png` | The previous ENV-001 art (cut from the reference sheets) next to the spring batch |
| 5b | `stage_a1_spring/5b_compare_three_way.png` | The Stage A farm art, the reference cuts and the spring batch |

**What the test area uses:** the spring batch covers the maintained grass, the dirt paths and the soil. Everything else still uses the art cut from the reference sheets, since this batch doesn't include it: the meadow, flowered, shaded, wild, rocky, mossy and worn grass, the cobblestone and the decorations.

## Checks

**530 automated checks, all passing.** That's the 519 existing checks plus 11 new ones.

| Check | Result |
| --- | --- |
| The five supplied files are byte-for-byte as delivered (MD5) | Pass |
| Sizes: grass, dirt and soil 128 × 32; blend 512 × 128 | Pass |
| Each sheet has 4 different variations | Pass |
| Grass and dirt variations join in any order, sideways and up-down | Pass. The worst join is 0.00× a normal pixel step. See problem 2. |
| Blend column 0 is empty; every shape's corners match its bits (TL 1, TR 2, BL 4, BR 8) | Pass, all 16 shapes × 4 rows |
| Every dirt shape meets every compatible neighbour exactly | Pass, 0 stray pixels |
| The all-dirt shape (15) equals the plain dirt sheet | Pass. The test area uses `ground_dirt_spring.png` for those tiles. |
| Dry and watered soil have exactly the same outline | Pass |
| The test area shows all 15 dirt shapes (the 16th is "no dirt") | Pass. A small sampler in the bottom-left corner puts them all on screen. |
| The test area draws the supplied files | Pass |
| Nearest-neighbour filtering | Pass |
| No collision on any ground art or decoration | Pass |
| Decorations are fewer and land in the same places every time | Pass, 40 (was 81) |

**Technically the batch is correct.** The dimensions, bit order, binary alpha, seams, neighbour agreement and dry/wet alignment all match the request.

## Visual problems found in the supplied art

1. **Grass and dirt are flat noise.**
   - Each tile is per-pixel noise: 13 colours for the grass, 9 for the dirt, with no blades, clumps, pebbles or cracks.
   - At game size they read as flat felt (close-ups 2 and 3).
   - Next to the farmer, the trees and the other grass types, they look much less detailed, so the meadow, rocky and wild patches look pasted on.
   - **Suggested fix:** small hand-placed blade clusters (3–5 px) in 2–3 tones, lit from the top left; pebbles and small cracks in the dirt.

2. **Identical edge lines.**
   - In every variation, the left and right columns are identical, and so are the top and bottom rows. Those edges are also the same in all four variations.
   - That's why the joins measure as perfect, but it means every 32 px there are two identical pixel columns side by side, with the same pattern on every grid line.
   - It's faint at this low contrast, but it will show as a lattice once the grass has more detail.
   - **Suggested fix:** edges that continue the texture (the left edge continues from the right edge), not duplicate it, varying between variations while still matching.

3. **Dirt edges look like stencils.**
   - The 16 shapes are smooth arcs and straight runs, with no grass overhang, edge shadow or outline, and little break-up (close-ups 3 and 3b).
   - Paths look cut out of the grass. The brief asks to avoid exactly this kind of artificial boundary.
   - **Suggested fix:** grass blades overhanging the dirt, a 1-px darker rim inside the dirt, and an irregular line, while keeping each side's midpoint where it is so neighbours still meet.

4. **Stripes in the diagonal shapes.** Shapes 6 (TR + BL) and 9 (TL + BR) have a band of diagonal hatching joining the two corners. It shows at every diagonal join (close-up 3b, top left).
   - **Suggested fix:** draw the diagonal as two separate rounded corners with grass between, or as a solid narrow neck.

5. **Colour mismatch.**
   - The grass is a dark, desaturated olive; the dirt is a flat mid-brown.
   - Next to the other grass types (meadow and so on, still from the reference cuts) the edges show a clear brightness jump (screenshot 1).
   - This will sort itself out once all eight grass types come from the same palette. Until then, the patches look inconsistent.

6. **Soil corner dots.**
   - Each soil tile leaves exactly one transparent pixel in each corner.
   - Plots now join into one continuous bed, as requested, but every place four plots meet shows a single green dot, in a regular grid (close-up 4).
   - **Suggested fix:** no transparent corner pixels. If the bed's outer corners should be rounded, that needs an edge set like the dirt's.

7. **Watered soil:** it's correctly darker and lines up exactly with the dry soil, but has no wet sheen. This is minor; a few highlight pixels would make watering easier to read at a glance.

**Nothing technical needs fixing in the files.** All seven problems are visual.

## What changed in the project

The artwork was not changed.

- `assets/env/env001/spring/`: the five supplied PNGs and the batch's README, copied unchanged.
- `scripts/env_library.gd`:
  - **Batch lookup:** a supplied batch file is used when one exists; otherwise the reference cut is used. Supplied files are never regenerated: `tools/make_env001.py` doesn't touch the `spring/` folder.
  - **Checksums:** the supplied files' checksums are recorded.
  - **Decorations:** density is about halved (81 to 40 in the test area), including fewer path-edge tufts.
- `scripts/ground_layers.gd`:
  - draws a chosen batch;
  - uses the plain dirt sheet for all-dirt tiles;
  - picks a soil variation per tile.
- `scripts/env_test.gd`:
  - uses the spring batch by default;
  - adds a shape sampler (bottom-left) so all 15 dirt shapes appear;
  - adds `ENV_ZOOM` for close-ups and `ENV_BATCH=cut` for the previous art.
- `tests/smoke_test.gd`: 11 new checks; the decoration check now also expects fewer decorations.
- `docs/env_stage_a1_spring.md`, `docs/stage_a1_spring/*.png`

Collision, navigation and gameplay logic are untouched, and the farm still uses its Stage A art.

## Waiting for review

As asked, I haven't touched other seasons, other collections or Stage B. Waiting for:
1. **Approval or revision** of the spring batch, after looking at problems 1–7.
2. **A decision on the remaining spring grass types** (meadow, flowered and so on): supplied files, or keep the reference cuts in the meantime.

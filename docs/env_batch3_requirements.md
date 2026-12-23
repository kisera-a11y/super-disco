# ENV-001 Batch 3 requirements: cobblestone and farming soil (spring)

This brief can go to ChatGPT as it is. It describes the four materials Batch 3 should deliver, how the game uses them, and the exact file format each needs.

**Format:** it follows the approved Batch 2 format: 32 × 32 tiles at 1:1 scale, 4 variations, and the same 16-shape transition sheet.

**Ground rules:**
- **Integration:** files will be integrated exactly as delivered. They won't be redrawn, recoloured, resized or smoothed.
- **Defects:** any defect is reported back with exact pixel coordinates.

## 1. What the game does now (inspection)

### Farming
- **Farm grid:** the farm is a grid of 32 × 32 cells. Each cell stores `{tilled, watered, crop, age}` (`scripts/farm.gd`).
- **Tilling:** the hoe tills any open grass cell. You can't till paths, water, cliffs, wild ledges, or cells under fences or buildings.
- **Watering and planting:** the watering can marks a tilled cell watered, and seeds plant a crop.
- **Overnight:** watered crops grow one stage, and every cell dries out.
- **Clearing soil:** the mallet flattens empty soil back to grass. Out-of-season crops wither, leaving tilled soil.

### Farming states that need ground art

| State | Shown now as |
| --- | --- |
| Untilled grass | The grass library |
| Tilled, dry | `soil_dry`, one square per cell |
| Tilled, watered | `soil_wet`, one square per cell |
| Planted (any stage) | The crop's growth sprite, which **includes its own soil patch**, darkened when watered. The soil tile isn't drawn under it. |

### Problems with the current soil (`docs/env_batch3/current_soil_issues.png`)
1. **Square per-cell tiles.** A plot is a hard-edged rectangle, and a watered cell is a hard dark square inside it.
2. **Grass dots at corners.** Each soil tile has its four corner pixels transparent, so a dot of grass shows where four tilled cells meet.
3. **No edge tiles.** There's no transition art, so a plot's edge against grass is a straight line.
4. **Crops carry their own soil.** Every crop sprite (`crop_<crop>_<0-4>.png`, 7 crops) has a soil patch painted in, in the old style. It won't match any new soil.

### Cobblestone
- **Ground art:** the ground system has a cobblestone layer, but its art is a stand-in cut from the original atlas. It's grey-mauve (average RGB 132, 120, 125), not supplied art.
- **Mossy cobblestone:** there's none yet.
- **Where cobblestone goes:** on the farm, the lane in front of the house. Later, the village streets.

## 2. Decision: soil becomes a transition material like the paths

Tilled soil will use the same dual-grid system as the paths and grasses:
- **Which corners are soil:** each corner of a display tile is "soil" when the farm cell at that corner is tilled.
- **Results:**
  - a single tilled cell becomes a rounded patch;
  - a field becomes one continuous area with natural edges;
  - watered cells blend into dry ones instead of showing as squares.
- **No gameplay change:** gameplay cells, tilling rules and saves stay exactly as they are. Only the drawing changes, which is my integration work.

The same applies to watered soil: a second layer, above dry soil, whose corners are the watered cells.

## 3. Deliverables (8 files)

All files go in a folder `spring/`, use these exact names, and are PNG, RGBA, 8-bit.

| # | File | Size | Contents |
| --- | --- | --- | --- |
| 1 | `ground_cobble_spring.png` | 128 × 32 | Standard village cobblestone, 4 variations |
| 2 | `blend_cobble_spring.png` | 512 × 128 | Its 16 transition shapes × 4 variations |
| 3 | `ground_cobble_mossy_spring.png` | 128 × 32 | Aged, moss-covered cobblestone, 4 variations |
| 4 | `blend_cobble_mossy_spring.png` | 512 × 128 | Its transitions |
| 5 | `ground_soil_dry_spring.png` | 128 × 32 | Dry tilled soil, 4 variations |
| 6 | `blend_soil_dry_spring.png` | 512 × 128 | Its transitions |
| 7 | `ground_soil_wet_spring.png` | 128 × 32 | Watered tilled soil, 4 variations |
| 8 | `blend_soil_wet_spring.png` | 512 × 128 | Its transitions |

**Also include:**
- a README listing each file's MD5 checksum;
- any previews or validation figures, which will be kept for reference.

**Naming:** the soil files are named `ground_soil_*`, not the old `soil_*`, so the current soil stays in place until the new set is approved.

## 4. Ground sheets (files 1, 3, 5, 7)

**Layout:** 4 tiles of 32 × 32 side by side. Tile *n* is at x = 32·*n* to 32·*n* + 31; *n* is the variation, 0 to 3.

**Every pixel fully opaque** (alpha 255).

**Tiling:**
- **Joins:** every variation must join seamlessly with itself and with every other variation, on all four sides. The game picks variations per cell, so any two can end up side by side.
- **No outlines:** no outline, frame, border shading or lighter or darker band at the tile edges.

**Limits from the approved tests:**
- **Edge brightness:** the edge bands' brightness may differ from the tile's middle by at most **8** (0–255 scale), averaged over the four variations.
- **Edge detail:** within **85–115%** of the interior; no smoothing or blurring toward edges.
- **Joins:** at least **70%** of the interior detail across every join.
- **Distinct variations:** the four variations must be different pictures (interior correlation below 0.5).
- **No grid lines:** no straight dark or light pixel lines 16 px or longer that would repeat as a grid. This is the flowered defect from Batch 2.

**No large-scale repeat:** no feature should make a grid visible at 2× zoom over a full screen (60 × 40 tiles). That includes one big stone, a bright highlight or a single dark furrow.

## 5. Transition sheets (files 2, 4, 6, 8)

**Exactly the Batch 2 layout.**

**Layout:**
- **Columns:** 16 columns, shape 0–15, x = 32·shape.
- **Rows:** 4 rows, the variations 0–3, y = 32·variation.
- **Which ground each row uses:** row *v* uses ground variation *v*.

**Shape number:** each shape's number is the sum of the corners that are this material:

| Corner | Value |
| --- | --- |
| Top-left | 1 |
| Top-right | 2 |
| Bottom-left | 4 |
| Bottom-right | 8 |

So column 0 is fully transparent, column 15 is identical to the ground tile in that row, column 6 is the top-right plus bottom-left diagonal, and so on.

**Alpha:** binary only, 0 or 255; no partial transparency.

**Pixel source:** every visible pixel must be the ground sheet's pixel at the same position (row *v* takes its pixels from ground variation *v*). That means:
- no outlines, rims, drop shadows or grass tufts in the transition tiles;
- the edge is made only by the shape of the alpha mask.

The game layers materials on top of each other, so any extra pixels would show up as seams inside an area.

**Corners and edge midpoints:**
- each corner pixel region is solid exactly when its bit is set;
- the edge midpoints between two corners of the same kind are solid or clear to match, so neighbouring tiles always meet without a gap.

This is the same rule the approved masks follow, and the tests check it.

**Masks shared within a family:**
- `blend_soil_wet_spring.png` must use **exactly the same alpha masks** as `blend_soil_dry_spring.png`.
- `blend_cobble_mossy_spring.png` must use **exactly the same masks** as `blend_cobble_spring.png`.
- Reusing the approved dirt masks is acceptable for any of them, as Batch 2 did.

## 6. Material direction

### Standard village cobblestone
- **Look:** rounded, irregular, hand-laid field stones in warm grey with some brown and blue-grey stones. Dark, slightly earthy joints.
- **Style:** matches the farm and town concept art.
- **Mask:** the transition mask should follow stone outlines where possible, so the edge doesn't cut stones in half.
- **No grass in the tile:** no grass in the ground tile, except a very few tiny sprigs in joints. The cobble meets several grass types, so grass is provided by the grass layer underneath.
- **Brightness:** average luminance roughly 110–130, close to the dirt path (120) and the grasses (117–125), so neither dominates.
- **Contrast with dirt:** it must read clearly against the dirt path (RGB about 164, 112, 62) and the maintained lawn.

### Aged moss-covered cobblestone
- **The same stones:** this is the standard cobblestone after years of neglect. **Each variation must have the same stone layout as the matching standard variation** (same stones in the same places), with:
  - moss filling the joints and creeping over the stones;
  - some stones darker or sunken.
- **Why:** where mossy and standard cobble meet, the binary mask then changes only the moss, not the stones, and the join doesn't show. The game will draw both with the same variation at each cell.
- **Colour:** about 30–50% of the visible area green; slightly darker overall than standard cobble. It should read as stone first.

### Dry tilled soil
- **Look:** hoed earth with furrows. Warm medium brown, clearly different from the dirt path:
  - darker;
  - redder or richer;
  - no stones or grass.
- **Furrows:** horizontal (running left to right), at a period that divides 32. Either 4 furrows of 8 px or 8 of 4 px, so furrows continue across horizontal joins and line up across vertical joins.
- **Brightness:** average luminance roughly 70–90. The current soil is about 78 and the dirt path about 120.
- **Crops on top:** crops will be drawn on this soil, so keep it quiet. No bright specks that would compete with seedlings.

### Watered tilled soil
- **The same soil, wet:** each variation must have **exactly the same furrow layout as the matching dry variation**, but:
  - darker and slightly cooler;
  - with a few small wet highlights on the furrow tops.
- **Why:** watering one cell inside a dry field then changes only the colour, not the furrow pattern.
- **Brightness:** average luminance roughly 45–60, clearly darker than dry soil at a glance (current wet soil is about 57).

## 7. Additional assets identified

These aren't part of Batch 3, but they'll be needed and should be planned:

1. **Crop sprites without baked soil (needed before the farm uses the new soil).**
   - **What to redraw:** the 7 crops (cabbage, carrot, corn, potato, strawberry, tomato, turnip), each with 5 stages (strawberry 4), on a transparent background.
   - **Size:** at most 32 px wide and about 32–44 px tall (the current sprites are up to 35 × 42).
   - **Base:** the plant's base sits at the bottom centre of the 32 × 32 cell.
   - **Stage 0:** a small seeded-furrow overlay (seeds or a tiny sprout), not a soil square.
   - **Watered look:** the game will darken the soil layer, not the plant, once crops sit on soil.
2. **Withered crop:** an optional single sprite for crops killed by a season change. Today they simply vanish, leaving soil.
3. **Seasonal versions** of all Batch 3 materials: later, only when requested.
4. **Optional:** one paving-edge or kerb variant for town streets, if straight-edged streets are wanted later. The dual grid gives organic edges only.

## 8. Integration plan (my side, after delivery)

1. **Check the package:** verify the checksums, dimensions, alpha, ordering and the shared-mask rules.
2. **Install:** add the eight files and their checksums.
   - **Layer order:** grasses, then dry soil, then wet soil, then dirt path, then cobble, then mossy cobble.
   - **Shared variation choice:** cobble and mossy cobble, and dry and wet soil, use the same variation at each cell.
3. **Extend the automated checks to the four new materials:**
   - all the Batch 2 rules;
   - the same masks within each pair;
   - the same structure within each pair: the furrow and stone outlines line up between dry and wet, and between standard and mossy;
   - soil furrows continue across joins;
   - the brightness ranges above.
4. **Test scene:** soil patches (single cells, a field, wet cells inside dry), the cobble lane with mossy sections, and all 16 shapes for each material. Then rendered-frame verification and the standard screenshot set.
5. **Report, then wait for approval.** The playable farm isn't converted, and crops keep their own soil until the crop sprites in section 7 arrive.

## 9. Constraints

- **Leave the approved library alone:** the approved Batch 2 grass library and the Revision 4 maintained grass and dirt are not to be changed. Batch 3 must sit next to them as they are.
- **Spring only:** no seasonal versions.
- **No substitute art:** no generated substitute art on the implementation side. If something is missing or defective, it's reported with coordinates.
- **Playable farm untouched:** the farm and all gameplay stay as they are until the owner approves the conversion.

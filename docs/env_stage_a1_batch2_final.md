# ENV-001 Batch 2: final validation, and the flowered seam investigation

## Finding: the seams are in the supplied artwork, not the game

**The dark vertical seams in flowered grass come from one pixel column in the source PNG.** The rendering code, the atlas, the transition masks and the variation picker all show the art exactly as supplied. **No implementation change was needed, and none was made.** The artwork was not touched.

The magnified comparison is in `stage_a1_batch2_final/01_seam_cause_magnified.png`:
- **Panel A:** the four flowered variations at 9×, with the defect column marked.
- **Panel B:** four transition shapes from row 3 at 6×, showing the same column.
- **Panel C:** the line in the game, alongside the column brightness chart.

### How each possible cause was checked

| Possible cause | Check | Result |
| --- | --- | --- |
| **Source PNG: base tiles** | Scanned every column and row of every tile of all six ground sheets for 1-pixel lines at least 8 px long and 30+ brightness levels off both neighbours | **Found.** `ground_flowered_spring.png`: x 123 (variation 3, local x 27), rows y 1–30 (28 of 32 rows). The column is near-black (RGB about 0, 23, 4); average brightness 31, against 126–153 in its neighbours. No other ground sheet has any line. |
| **Source PNG: transition tiles** | The same scan on all five transition sheets | **Found, only in flowered.** `blend_flowered_spring.png` row 3 (y 96–127) has the same column at local x 27 in shapes 2, 3 and 6–15 (sheet x 91, 123, 219, 251, 283, 315, 347, 379, 411, 443, 475, 507). Row 3's pixels come from ground variation 3, so the line was carried into it. Rows 0–2 are clean. |
| **Transition masks** | Compared every mask with the approved dirt masks | Identical in all five sheets. The masks can't make a line: the line is in the colours, not the alpha. |
| **Atlas sampling and alignment** | The new render check (below) records each tile's atlas region | 0 tiles off the 32 px grid. Every region is exactly 32 × 32. |
| **Rendering** | Rebuilt the expected screen pixel by pixel from the source PNGs, compared with Godot's frame | **0 of 614,400 pixels differ** in each of four scenes: plain flowered, plain meadow, the shape sampler and the patches. The largest difference is 0.004, which is colour rounding. |
| **Gaps from transparency** | The same check counts screen pixels with no opaque ground | 0 in every scene. There are no gaps between neighbouring transition tiles. |
| **Variation picker** | Checked which variations appear in the line's position | The line appears exactly where variation 3 is placed, about a quarter of the flowered tiles, never elsewhere. The picker only decides how often it's seen. |

### For ChatGPT: the targeted correction

| File | Where | Fix |
| --- | --- | --- |
| `ground_flowered_spring.png` | Column **x 123**, rows **y 1–30** (variation 3, local x 27) | Repaint that column to continue the grass and flowers on either side (x 122 and x 124) |
| `blend_flowered_spring.png` | Row 3 (y 96–127), local **x 27**, in shapes 2, 3, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 | Repaint the same column with the corrected pixels |

Nothing else in either file needs to change: same sizes, masks and alpha. No other material is affected.

### Not defects, for the record

- **Short dark runs in variations 1 and 2** (local x 26 and x 18) are scattered stem pixels, not lines. They pass the line check.
- **Small specks:** each transition sheet has 37 small specks of 1–3 opaque pixels in its clear areas. They're the grass-overhang specks of the approved dirt mask and appear identically in all five sheets. On flowered they're flower-coloured, so they stand out slightly more. Changing them would mean changing the shared mask, so I'd leave them.

## Character-on-material screenshot uses Revision 2

The farmer-on-flowered screenshot from the Revision 2 report was compared with a fresh, verified Revision 2 render of the same map:
- **Differences:** only 843 pixels, all inside the farmer sprite's own box (x 450–478, y 261–306).
- **Ground:** identical, so it was drawn from the current Revision 2 files, not cached Revision 1 art.

The other four materials were rendered in the same run, after the same import.

## Updated Revision 2 validation

**Automated checks: 609, all passing.**
- **Known defect:** `KNOWN_ART_DEFECTS` now records the exact coordinates above. It's the only entry, and it's reported, not failed.
- **Effect of a fix:** once the corrected flowered files arrive, deleting that entry makes the line check strict for flowered too.

**Edge brightness** (enforced, limit 8; largest shift between an edge band and the tile's middle):

| Sheet | Shift |
| --- | --- |
| Meadow | 0.7 |
| Shaded | 1.5 |
| Wild | 2.9 |
| Flowered | 4.6 |
| Maintained (Revision 4) | 3.5 |
| Dirt (Revision 4) | 6.9 |

**Edge detail** (target 85–115%):

| Sheet | Whole sheet | Each variation | Across joins |
| --- | --- | --- | --- |
| Meadow | 109% | 113, 105, 108, 108% | 97% |
| Shaded | 108% | 106, 108, 108, 108% | 96% |
| Wild | 109% | 110, 111, 106, 110% | 98% |
| Flowered | 105% | 106, 103, 109, 105% | 98% |
| Maintained | 114% | 115, 111, 114, 115% | 95% |
| Dirt | 89% | 89, 90, 94, 83% | 73% |

**Transition compatibility:** all five transition sheets (meadow, shaded, wild, flowered, dirt) pass the same checks:
- 512 × 128, with only fully clear or fully solid pixels;
- corner-bit order in all 4 variations (top-left 1, top-right 2, bottom-left 4, bottom-right 8; shape 0 empty, 15 full);
- side midpoints correct, covering inside corners, outside corners and diagonals;
- 0 stray pixels between compatible neighbours;
- each shape's variations differ;
- the full shape matches the ground sheet.

**Checksums** (MD5, all checked by the tests):

| File | MD5 |
| --- | --- |
| ground_maintained_spring.png | bfce74d75cfc19510ac547ae6ce7c32f |
| ground_dirt_spring.png | 8d5c8e40083afd4d498efcdbf264aa78 |
| blend_dirt_spring.png | 9df9f0b04bc17cab45efdeff37756d44 |
| ground_meadow_spring.png | 89421878b0f11bad0888aa22b27d5c06 |
| blend_meadow_spring.png | de9b1b1f7dd77d8c9796c2f184c2ab92 |
| ground_shaded_spring.png | 1c60a7f42194786e2b59e9d9611f6e25 |
| blend_shaded_spring.png | 84019ae34b74310ea515667dec086e36 |
| ground_wild_spring.png | a526a30a3d7a76d64622143f7fba59e1 |
| blend_wild_spring.png | dfaed82d2cf3dcc0cb61ffc915345b2f |
| ground_flowered_spring.png | 3da65784d4445789253047908dbf0ca5 |
| blend_flowered_spring.png | 27d794b22cd273d812a0802e8d0f60ce |
| soil_dry_spring.png | 0c5f792173dd21ea3830aa82a8d46541 |
| soil_wet_spring.png | 8fc786762d141014fe8ecabe9f2cadc0 |

**Performance:**
- **Garden ground build:** 49–68 ms over three runs (45 ms in the Revision 2 run); 12 layers, 1,302 tiles, 26 decorations.
- **Frame rendering:** unchanged.
- **No run-time edges** are built for any supplied material.

## Changed files

- `scripts/env_test.gd`: a new render check, `ENV_VERIFY=1`, which compares the rendered frame with the source PNGs, tile alignment and coverage. Run it with any scene or plain material.
  - **Why it isn't one of the 609 checks:** it needs a real rendered frame, and the automated checks run without a display.
- `tests/smoke_test.gd`: the known-defect entry now gives the exact coordinates.
- `docs/env_stage_a1_batch2_final.md`, `docs/stage_a1_batch2_final/01_seam_cause_magnified.png`

No artwork, other grass material, the farm or any gameplay was changed.

## Status

- **Spring grass library:** ready for final approval, apart from the flowered correction above (two files, one column).
- **On hold:** further asset work. Batch 3 (cobblestone roads, farming soil), the farm conversion and Stage B wait for approval.

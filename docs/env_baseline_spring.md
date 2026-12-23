# ENV-001 spring environment library: approved baseline

**Status: approved and closed.** The project owner approved ENV-001 Batch 2 after ChatGPT's visual review of the final flowered correction.

This library is the baseline for all later environment work:
- **No changes without approval:** any change to these files needs a new numbered revision and the owner's approval.
- **Tests guard every file:** the automated tests check each file byte for byte.

## Approved files (`assets/env/env001/spring/`)

| Material | Ground sheet (128 × 32, 4 variations) | MD5 | Transition sheet (512 × 128) | MD5 | Approved in |
| --- | --- | --- | --- | --- | --- |
| Maintained grass | `ground_maintained_spring.png` | bfce74d75cfc19510ac547ae6ce7c32f | none (it's the base layer) | | Revision 4 |
| Meadow grass | `ground_meadow_spring.png` | 89421878b0f11bad0888aa22b27d5c06 | `blend_meadow_spring.png` | de9b1b1f7dd77d8c9796c2f184c2ab92 | Batch 2 Revision 2 |
| Shaded grass | `ground_shaded_spring.png` | 1c60a7f42194786e2b59e9d9611f6e25 | `blend_shaded_spring.png` | 84019ae34b74310ea515667dec086e36 | Batch 2 Revision 2 |
| Wild grass | `ground_wild_spring.png` | a526a30a3d7a76d64622143f7fba59e1 | `blend_wild_spring.png` | dfaed82d2cf3dcc0cb61ffc915345b2f | Batch 2 Revision 2 |
| Flowered grass | `ground_flowered_spring.png` | dafb57e1de7775d44e9d5a168f3035f2 | `blend_flowered_spring.png` | 46e34db8f5ff78eee854c6725863bc44 | Batch 2 final correction |
| Dirt path | `ground_dirt_spring.png` | 8d5c8e40083afd4d498efcdbf264aa78 | `blend_dirt_spring.png` | 9df9f0b04bc17cab45efdeff37756d44 | Revision 4 |

**Soil:** the first-batch soil (`soil_dry_spring.png` 0c5f792173dd21ea3830aa82a8d46541, `soil_wet_spring.png` 8fc786762d141014fe8ecabe9f2cadc0) is integrated and checked byte for byte. It's **not** part of the approved baseline, and Batch 3 is meant to replace it (see `env_batch3_requirements.md`).

**Cobblestone:** still the stand-in cut from the original atlas (`assets/env/env001/ground_cobble.png`, `blend_cobble.png`), not supplied art. Batch 3 replaces it.

## Validation at approval

- **Automated checks:** 610, passing on two runs, with no known-defect exceptions (`KNOWN_ART_DEFECTS` is empty).
- **Rendered frame:** the render check (`ENV_VERIFY=1` in `scenes/env_test.tscn`) matches the source PNGs exactly in four scenes (0 of 614,400 pixels differ). Every tile is on the 32 px grid, with no gaps.
- **Edge brightness shift** (limit 8): maintained 3.5, dirt 6.9, meadow 0.7, shaded 1.5, wild 2.9, flowered 5.1.
- **Edge detail** (85–115%): every sheet and every variation passes.
- **Transition sheets:**
  - binary alpha;
  - corner-bit order;
  - corners, midpoints and diagonals;
  - 0 stray pixels between neighbours;
  - distinct variations;
  - full shape identical to the ground sheet.
- **Performance:** the 30 × 20 garden test scene builds its ground in about 40–55 ms (12 layers, 1,302 tiles).

## Records

| Step | Report | Screenshots |
| --- | --- | --- |
| First integration | `env_stage_a1.md`, `env_stage_a1_spring.md` | `stage_a1/`, `stage_a1_spring/` |
| Revision 3 | `env_stage_a1_rev3.md` | `stage_a1_rev3/` |
| Revision 4 (maintained grass, dirt) | `env_stage_a1_rev4.md` | `stage_a1_rev4/` |
| Batch 2 Revision 1 | `env_stage_a1_batch2.md` | `stage_a1_batch2/` |
| Batch 2 Revision 2 | `env_stage_a1_batch2_r2.md` | `stage_a1_batch2_r2/` |
| Batch 2 seam investigation and final correction | `env_stage_a1_batch2_final.md` | `stage_a1_batch2_final/` |

- **Superseded art:** kept for reference in `art/source/env/` and in git history.
- **ChatGPT's own files:** supplied previews and validation files are in `art/source/env/batch2*/`.

## Known limits of the baseline (not defects)

- **Spring only:** no seasonal versions yet, by instruction.
- **Test scene only:** the playable farm doesn't use the library yet. Converting it is planned once Batch 3 is approved.
- **House sprite:** the farmhouse sprite still has a grass base baked in.
- **Crop sprites:** they still carry their own patch of old soil. See Batch 3.

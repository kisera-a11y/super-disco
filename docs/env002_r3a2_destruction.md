# ENV-002 R3-A2: Natural Rock Destruction (validation report)

**Status:** validated in a separate environment. **Very close, but not yet clean:** two small art defects fail the strict checks (section 3). Everything else passes, including every problem raised against R3-A.
**Package:** `ENV002_R3A2_Natural_Destruction.zip` (17 sheets, a manifest, a README and a preview).

**Installed:** in its own directory, `assets/env/env002/r3a2/`. The previous candidate, R3-A, stays in `assets/env/env002/r3a/` for comparison.

**Unchanged:**
- the playable farm;
- the approved R1 assets;
- the R2 mineral deposits;
- mining, drops and the inventory.

**Not wired in:** nothing in the game uses R3-A2.

## 1. Results against the brief

| Requirement | Result |
| --- | --- |
| Intact sprites pixel-identical to approved R1 | **Pass:** all 17, compared pixel for pixel at the shared origin. |
| All frames 112 × 112 | **Pass:** 85 frames. |
| Origin (56, 104) | **Pass:** every rock. |
| Ground baseline row 103 | **Pass:** every stage of every rock ends on row 103. Nothing is below it, and rubble rests on it. |
| No horizontal transparency band in breaking | **Pass:** the R3-A straight band is gone. Each rock now splits along an irregular, jagged fracture (`06a`/`06b`). |
| Rubble grounded and compact | **Pass.** Every rubble is one connected, low heap on the base line, with no floating pieces or slivers. It's about 30% of the rock's pixels and stays within its width. |
| Cracks distinguishable at gameplay resolution | **Pass.** The cracks are the same pixels as R3-A, drawn about 20–25% darker. At 1× the cracked stage now reads on medium rocks and larger; heavily cracked reads on every rock. On small_01, small_02 and debris_04, cracked is still subtle but visible. |
| No stray pixels | **Fail:** one 1 px speck in cluster_04's breaking frame (3.2). |
| No transparency defects | **Fail:** 1–2 px pinholes beside the fracture in the breaking frame of all 12 single rocks (3.1). Otherwise binary alpha, with no new holes in the crack stages. |
| Collision and Y-sort | **Pass in every stage of every rock.** Rocks block from all four sides until rubble; farmers sort in front from below and behind from above; walking past behind isn't blocked; rubble has no collision; debris_04 never blocks. |
| Five grass types | **Pass:** maintained, meadow, shaded, wild and flowered, with no fringe or halo (`02`, `03`). |

## 2. Automated tests

**The full suite was run twice, with identical results:** 759 checks, 757 passing.
- **The 2 failures:** both are strict R3-A2 art checks, listed in section 3.
- **Everything else** in the game, R1, R2 and the R3-A comparison passes.

**R3-A2 checks:** 26. They cover:
- the files;
- the manifest;
- binary alpha;
- R1 identity;
- the crack-stage outlines;
- crack growth;
- the rubble size;
- 7 strict art checks;
- non-integration;
- shadows;
- 8 collision and Y-sort checks across all 85 frames.

**R3-A checks:** these are unchanged, and its defects are still reported rather than failed.

### Strict art checks for R3-A2

The R3-A known-defect checks are strict for this candidate, as asked.

| Strict check | R3-A | R3-A2 |
| --- | --- | --- |
| No straight clear band through a breaking frame | 17 rocks | **pass** |
| Nothing below the base line in any stage | 17 rocks | **pass** |
| Rubble rests on the base line | large_02 | **pass** |
| No rubble piece stands clear of the base | 12 rocks | **pass** |
| No loose specks of 4 px or less | cluster_04 | **fail:** cluster_04 |
| No pinholes of 2 px or less in a single rock | none | **fail:** 12 rocks |
| Cracks dark enough to read (new) | 16 rocks | **pass** |

**Two new checks:**
- **Pinholes:** clusters and debris are exempt, because their gaps between stones are part of the approved R1 art; R1's own checks treat them the same way.
- **Crack darkness:** this needs crack pixels to be at least 70 of 255 brightness levels darker than the stone they replace, on average, in both crack stages.
  - **How I set it:** after comparing the two candidates by eye, so it records that judgement rather than an outside standard.
  - **Margin:** R3-A2's lowest average is 72, on cluster_01's heavy stage. R3-A's was 53.

## 3. Remaining defects (for ChatGPT)

Coordinates are within each 112×112 cell. The breaking frame is the 4th cell, x 336–447 on the sheet.

### 3.1 Pinholes beside the fracture (breaking frame, 12 single rocks)

**What's wrong:** single transparent pixels sit just off the main fracture opening, enclosed by stone. At gameplay size each shows as one grass-coloured dot. They're marked with white rings on `06a`/`06b`.

| Rock | Pinholes (x, y) |
| --- | --- |
| small_01 | (55, 96) |
| small_02 | (59, 101) |
| medium_01 | (49, 99) |
| medium_02 | (50, 97), (49, 98) |
| medium_03 | (50, 97), (49, 98) |
| medium_04 | (49, 98) |
| large_01 | (55, 77) |
| large_02 | (54, 71), (49, 94), (47, 95) |
| boulder_01 | (56, 96) |
| boulder_02 | (54, 56) |
| mossy_01 | (55, 82) |
| mossy_02 | (54, 71), (49, 94), (47, 95) |

**Fix:** fill each pixel with stone, or join it to the fracture opening.

### 3.2 Loose speck (cluster_04, breaking frame)

**What's wrong:** one opaque pixel at (57, 67) floats above the rock's top, unconnected to it. It's marked with a yellow ring on `06b`.

**Fix:** remove it.

### 3.3 Observation (not a failed check)

**What it looks like:** at gameplay size, the breaking frame's fracture openings show the grass through them. On shaded and meadow grass this can read as a green vein in the rock rather than a split.

**Severity:** the frame is on screen for only 0.18 s, so this is an artistic note rather than a defect. Compare `03_five_grasses_cracked_breaking_rubble_1x.png` across the grasses.

## 4. Screenshots (`docs/env002_r3a2/`)

| File | Shows |
| --- | --- |
| `01_all_stages_1x.png` | all 17 rocks at gameplay size: R1 as approved, then intact, cracked, heavy, breaking, rubble |
| `01b_all_stages_3x.png` | the same at 3×, 2880×1920 |
| `02_five_grasses_intact_heavy_rubble_1x.png`, `02b_…_3x.png` | 9 rocks on all five grasses: intact, heavily cracked, rubble |
| `03_five_grasses_cracked_breaking_rubble_1x.png`, `03b_…_3x.png` | the same rocks: cracked, breaking, rubble |
| `04_r3a_vs_r3a2_1x.png`, `04b_r3a_vs_r3a2_3x.png` | R3-A beside R3-A2, at gameplay size and 3× |
| `05_collision_and_ysort_debug_4x.png`, `05b_debug_overview_1x.png` | farmers walked into rocks in every stage, footprints and sort points; rubble walked through |
| `06a_inspection_4x.png`, `06b_inspection_4x.png` | every stage at 4× on magenta, with the base line and any band, sinking, speck or pinhole marked |

**ChatGPT's preview:** the package's `preview.png` is kept, unchanged, as `art/source/env/env002_r3a2/chatgpt_preview.png`.

## 5. Implementation notes

- **Library:** `scripts/r3a_library.gd` now holds both candidate sets, each with its own checksums, and `use("r3a" | "r3a2")` switches between them.
- **Validation scene:** `scenes/r3a_test.tscn` shows R3-A2 by default; `R3A_SET=r3a` shows R3-A.
- **Shadows:** unchanged from R3-A. The R1 shadow is used for every stage; for rubble it's shrunk to 60% and faded to 60%.
- **Tests:** `tests/smoke_test.gd` runs `_r3a_checks("r3a", false)` and `_r3a_checks("r3a2", true)`.

## 6. For approval

Correcting the 18 pinholes in 3.1 and the speck in 3.2 would make every strict check pass. Nothing else needs to change. After that, R3-A2 would be ready for ChatGPT's and your approval.

**Not integrated into the playable farm**, as instructed.

# Development log

Milestones are newest first. Each links to its full report. Gameplay features before Stage A are described in `README.md`, and the architecture in `technical_overview.md`.

## 2026-12-23: ENV-002 R3-A3 production integration (in review)

- **Rocks:** the farm's 21 rocks are now the approved R1 rocks (all 17 kinds) with R3-A3 destruction stages, R1 shadows and footprints.
- **Mining:** unchanged: the mallet, 6/4/3 blows and 5 stone. The blow now lands on the impact frame; then breaking (0.18 s) and rubble until morning.
- **Saves:** store each rock's kind, damage and rubble.
- **Checks:** 768 of 768 on two runs.
- **Outstanding:**
  - no seasonal rock art;
  - small rocks hidden under the south-east saplings;
  - the same yield for every size;
  - the pickaxe prop is hidden behind cluster_04.
- **Report:** `env002_r3a3_farm_integration.md`

## 2026-12-23: ENV-002 R3-A3 final pixel cleanup (approved)

- **What changed:** R3-A2's breaking frames, at only the reported defect pixels:
  - 22 pinhole pixels filled with a neighbouring stone colour. The R3-A2 report had listed 18 holes; four of them are 2 px wide.
  - 1 speck cleared.
- **Unchanged:** every other pixel, the dimensions, origins, baselines, shadows, collision and Y-sort.
- **Checks:** 759 of 759 passing on two runs. The R3-A3 checks replace the R3-A2 ones and include a pixel-by-pixel comparison with R3-A2.
- **Report:** `env002_r3a3_destruction.md`. Package: `art/source/env/env002_r3a3/ENV002_R3A3_Natural_Destruction.zip`.

## 2026-12-23: ENV-002 R3-A2 natural rock destruction (superseded by R3-A3)

- **Art:** the replacement candidate, installed as supplied in its own directory. R3-A is kept for comparison.
- **Fixed since R3-A:**
  - no straight band in the breaking frames;
  - nothing below the base;
  - rubble is a compact, grounded heap;
  - darker cracks that read at 1×.
- **Still to fix:** 18 one- or two-pixel pinholes in 12 breaking frames, and one speck in cluster_04's breaking frame.
- **Checks:** the R3-A known-defect checks are now strict for this candidate. 759 checks, 757 passing on two runs; the 2 failures are those art defects.
- **Report:** `env002_r3a2_destruction.md`

## 2026-12-23: ENV-002 R3-A natural rock destruction (superseded by R3-A2)

- **Art:** 17 R1 rocks with five destruction stages, installed exactly as supplied, in a separate validation scene (`scenes/r3a_test.tscn`).
- **Passed:**
  - the intact stages are the R1 sprites pixel for pixel;
  - the crack stages keep the outline exactly;
  - binary alpha;
  - R1 shadows;
  - collision and Y-sort in every stage;
  - rubble passable;
  - all five grasses.
- **Problems found:**
  - a straight clear band through every breaking frame, which also sinks 2 px below the base;
  - the rubble is a hollow crescent with floating pieces;
  - cracks are faint at 1×;
  - specks in cluster_04's breaking frame.
- **Checks:** 19 new; 733 in all, passing on two runs.
- **Report:** `env002_r3a_destruction.md`

## 2026-12-23: ENV-002 R2 destructible rocks and minerals (in review)

- **Art:** 7 atlases (29 families × 5 states, plus effects and drops) installed exactly as supplied.
- **Systems added:**
  - reusable deposits with five states;
  - mining with the mallet, landing on the impact frame;
  - tool-level gating;
  - effects;
  - drops collected once;
  - respawn;
  - save and load;
  - minerals in the inventory.
- **Test scene:** `scenes/env002_test.tscn`. Nothing is placed on the playable farm.
- **Checks:** 34 new; 714 in all, passing on two runs.
- **Problems found:**
  - every region is stretched to the full cell width;
  - holes in 26 regions;
  - specks in 13 regions;
  - slivers;
  - no silver or obsidian drop art;
  - no sounds or shadows.
- **Report:** `env002_r2_destructible.md`

## 2026-12-23: ENV-002 R1 natural rocks approved and archived

**Approval:** ChatGPT approved Revision 2: technically, and artistically on condition of final corrections.

**Final corrections (pixel removals only, every one listed in `env002_r1_approved.md`):**
- the 2 px speck in debris_01, in its sprite and atlas;
- loose tuft fragments in the five tuft-free variants, 2 to 25 px each.

**Tests:** the stray-speck and tuft-fragment checks are strict now. The nearest-neighbour resize artifacts are recorded as an accepted, non-blocking limitation. 680 checks pass on two runs.

**Archive:** the library is archived in `art/source/env/env002_r1_approved/`.

**Next asset milestone:** ENV-002 R2, destructible rocks. The playable farm and mining are untouched.

## 2026-12-23: ENV-002 R1 Revision 2 natural rocks in validation

**What was installed:**
- 45 revised rocks, 7 atlases, 45 contact shadows and 5 tuft-free variants, unchanged, in the rock validation scene.
- R1 is backed up in `art/source/env/env002_r1/superseded_r1/`.

**Fixed:** all 87 pinholes and the R1 specks. The pinhole check is strict now.

**Shadows:** drawn on a layer under the rocks, with no effect on collision or Y-sort.

**Known art defects:**
- 8 rocks enlarged with nearest-neighbour have repeated pixel columns;
- a 2 px speck in debris_01.

**Tests:** 678 checks.

**Report:** `env002_r1_rev2_rocks.md`. It's awaiting ChatGPT's approval.

## 2026-12-23: ENV-002 R1 natural rocks in validation

**What was installed:** the 45 rock sprites and 7 atlases, installed unchanged into `assets/env/env002/rocks/`. They're tested in a separate rock validation scene, `scenes/rock_test.tscn`.

**What works:**
- Y-sort at the base;
- base-line collision footprints (debris doesn't block);
- movement in front of and behind every rock;
- every category on all five approved grasses.

**Defects:** 87 colour-key pinholes in 19 rocks, and 3 loose specks.

**Artistic requests for R2:** a contact shadow, and natural size variation.

**Tests:** 669 checks.

**Report:** `env002_r1_rocks.md`. It's awaiting ChatGPT's review before R2.

## 2026-12-23: ENV-001 Batch 2 closed; spring grass library approved

**Approved:** the project owner approved the spring grass library after ChatGPT's visual review.
- **Baseline:** recorded in `env_baseline_spring.md`, which lists the files, checksums, validation figures and report history.
- **Validation at approval:** 610 automated checks passing, with no known-defect exceptions.
- **Render check:** the rendered frame matches the source art exactly.

**Next asset batch:** Batch 3 (cobblestone and farming soil) is specified in `env_batch3_requirements.md`.
- **Soil becomes a transition material,** so fields get natural edges and watered cells blend into dry ones.
- **Crop sprites without baked soil** were identified as a follow-up need.

**On hold:** Batch 3 integration, converting the playable farm, and Stage B wait for the art package and approval.

## 2026-12-23: Batch 2 final correction

- **Cause:** the dark vertical seams in flowered grass were traced to one pixel column in the supplied art. The renderer was proven exact: 0 of 614,400 pixels differ from the source PNGs.
- **Fix:** ChatGPT repaired that column, and the correction is installed.
- **Report:** `env_stage_a1_batch2_final.md`

## 2026-12-23: Batch 2 Revision 2

- **Art:** meadow, shaded, wild and flowered grass, now with supplied transition sheets. Run-time edge masking is no longer used.
- **Edge brightness:** fixed. It had been 16–25 in Revision 1.
- **Speed:** the ground builds in about half the time.
- **Report:** `env_stage_a1_batch2_r2.md`

## 2026-12-23: Batch 2 Revision 1

- **Art:** the first meadow, shaded, wild and flowered grass, with run-time transitions.
- **Problems found:** brightness bands at the tile edges, and stripes.
- **Report:** `env_stage_a1_batch2.md`

## 2026-12-23: Revisions 3 and 4

- **Art approved:** Revision 4 maintained grass, dirt and dirt transitions.
- **Permanent checks added:** tile quality (edge detail, smoothing, variations, transition order, alpha).
- **Reports:** `env_stage_a1_rev3.md`, `env_stage_a1_rev4.md`

## 2026-12-22: Stage A.1 started (ENV-001)

- **Ground system:** a dual-grid ground-layer system and an environmental test scene (`scenes/env_test.tscn`), separate from the playable farm.
- **First art:** the first spring batch was integrated.
- **Reports:** `env_stage_a1.md`, `env_stage_a1_spring.md`

## Stage A: farm redesign

- **Rebuilt farm:** the farm was rebuilt on three levels using TileMapLayers, with collision and pathfinding.
- **Report:** `farm_stage_a.md`

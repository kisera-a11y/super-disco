# Super Disco Farm: art asset list

This is the art the game uses now, where each piece came from, and what's
still needed. Every size is in game pixels: the game draws at 1:1 in a
960×640 window, and the ground grid is 32×32.

## 1. How to deliver art so it can go straight in

These rules matter more than anything else on this list. Art that follows them
can be cut and added quickly; art that doesn't usually can't be used at all.

1. **One animation or one set per image.** For example, "farmer, side view, hoe
   swing, 8 frames" is one image. Big overview charts with many small
   animations and labels are useful as plans, but they can't be cut into the game.
2. **Transparent background.** Use a PNG with real transparency. No painted
   backgrounds, no checkerboard, no glow or blur behind the sprites. Plain
   white is acceptable for ground tiles only.
3. **No text, labels, frames or panels** on the image.
4. **Frames in an even grid,** left to right, top to bottom, with clear space
   between them. Every frame of a set is drawn at the same scale, standing on
   the same ground line.
5. **Large is fine.** Drawing at 4–8× and letting the game scale down works well.
   Only the proportions need to match across sheets (see the sizes below).
6. **The same design as the current reference.** For the farmer, that's the
   new design: spiky brown hair, a red headband with a tail, a red scarf, a
   blue tunic, a silver shoulder guard and brown boots
   (`art/source/player_walk_4dir.png`).
7. **Facing:** side views face right, and the game mirrors them for left.
   Separate left-facing art isn't needed.
8. **Tools drawn in the hands** should have plain grey metal heads. The game
   repaints the head blue for iron and gold for gold upgrades.
9. **Weapons:** either one sheet per weapon with the weapon drawn in, or one
   set of empty-handed swing poses that the game puts any weapon sprite into
   (see section 4).

### Target sizes (game pixels)

| Thing | Size |
| --- | --- |
| Ground tile | 32×32 |
| Farmer, townsfolk, bandits | about 32×48; the farmer stands 46 tall |
| Portraits (dialogue and battle) | about 140×150, chest up |
| Crops | 32 wide, 32–40 tall (tall crops can rise above the tile) |
| Item and tool icons | about 24–32 |
| Chickens / cows / horses | about 21×22 / 42×32 / 58×48 |
| Trees | small 50–60 tall, big about 85×110 |
| Fence post / rail | about 11×27 / 42×27 (posts join with rails) |
| Farm buildings | barn about 120×180, stable 104×170, house 142×190 |
| Room interiors | about 140–220 tall, drawn top-down as one picture |
| Battle foes (front view) | 60–120 tall |

## 2. Already in the game (no need to redo)

| Art | Source image (`art/source/`) |
| --- | --- |
| **Farmer, new design:** walk, run and idle in 4 directions | `player_walk_4dir.png` |
| **Farmer, new design, facing down:** hoe, sword slash, shield block | `player_front_hoe.png`, `player_front_sword.png`, `player_front_shield.png` |
| Farmer, **old design:** every other action (see 3a) | `player_sheet.png` |
| Ground: grass, dirt road, tilled soil (dry and watered), all 4 seasons | `ground/ground_<season>.png` |
| Crops: 7 crops × 4–5 growth stages, seed packets, produce, tools | `farm_sheet_c.png` |
| Weapons (7) and shields (4), as icons and as held sprites | `weapons_sheet.png` |
| Trees, bushes, flowers, rocks, stumps, fences, gates, ponds in 4 seasons | `seasons_sheet.png`, `farm_sheet_a.png` |
| **Spring ground library (ENV-001, approved):** maintained, meadow, shaded, wild and flowered grass, dirt, with transitions | `assets/env/env001/spring/` ([baseline](env_baseline_spring.md)) |
| **Natural rocks (ENV-002 R1, approved):** 45 rocks (small 8, medium 8, large 5, boulder 4, mossy 6, cluster 6, debris 8), 7 atlases, 45 contact shadows, 5 tuft-free variants | `assets/env/env002/rocks/` ([approval record](env002_r1_approved.md)) |
| Town: the whole town as one painted map | `town_concept.png` |
| Farm buildings (house, barn, stable) and 9 room interiors | `town_sheet.png` |
| Townsfolk (Lila, Ardan, Tessa, Ronan), raiders, portraits (also Shade and the farmer) | `characters_sheet.png` |
| Animals (chickens, chicks, cows, horse), cats, butterflies, farm props | `farm_sheet_a/b.png`, `seasons_sheet.png` |

These are references only and aren't cut: `player_front_plan.png`,
`player_plan_8dir.png`, `player_plan_actions.png`,
`player_plan_complete.png`, `player_plan_equipment.png`.

**Environment art in progress:**
- **Cobblestone and farming soil (ENV-001 Batch 3):** [specification](env_batch3_requirements.md).
- **Natural rock destruction (ENV-002 R3-A3, canonical, in the playable farm):** the farm's 21 rocks (all 17 kinds) use it; see the [integration report](env002_r3a3_farm_integration.md). Still wanted: winter (snow) versions of the rocks, since the old farm rocks had them.
- **Natural rock destruction (ENV-002 R3-A3, validation):** R3-A2 with 23 pixels cleaned up (22 pinhole pixels filled, 1 speck cleared), in `assets/env/env002/r3a3/`. All strict checks pass. See the [R3-A3 report](env002_r3a3_destruction.md).
- **Natural rock destruction (ENV-002 R3-A2, superseded by R3-A3):** the replacement candidate, in `assets/env/env002/r3a2/`; see the [R3-A2 report](env002_r3a2_destruction.md). It fixes every R3-A problem. Remaining: 18 pinholes in 12 breaking frames, and one speck in cluster_04's.
- **Natural rock destruction (ENV-002 R3-A, superseded by R3-A2, kept for comparison):** five stages for 17 R1 rocks, in `assets/env/env002/r3a/`; see the [R3-A report](env002_r3a_destruction.md). Intact stages match R1 exactly. Corrections needed: the breaking stage's straight cut and sinking, and the rubble's shape.
- **Destructible rocks and minerals (ENV-002 R2, staging, in review):** 29 families × 5 states, effects and drops, in `assets/env/env002/r2/`; see the [R2 report](env002_r2_destructible.md). Corrections needed: final pixel sizes, holes, specks, slivers, silver and obsidian drop art, sounds.

## 3. Needed, in priority order

### Priority 1: finish the farmer in the new design

Every action below still uses the old design, so he changes look whenever he
does one. Each line is one sheet of about 6–8 frames. **Side** means facing
right, **up** means seen from behind, **down** means facing the camera.

**a. Tools** (side, up, down unless noted; tool heads grey):
- Watering can (pouring)
- Axe (chop)
- Mallet / hammer (overhead smash; also used for building)
- Scythe (sweep)
- Hoe: side and up (down is done)
- Planting seeds (kneel and sprinkle)
- Harvesting (reach down and pull up)
- Fishing: cast, wait holding the rod, bite (rod bends), reel in. Side, up, down.

**b. Combat:**
- Sword slash: side and up (down is done), plus a back-slash and a 360° spin
  attack (the third hit of a combo)
- Spear thrust: side, up, down
- Bow: draw and shoot, side, up, down
- Shield raised and held (block): side and up (down is done)
- Hurt (flinch): one set, side
- Dodge roll: side, up, down
- Knocked out (collapse): one set
- Victory cheer: one set, facing down

**c. Other:**
- Sitting (resting at the inn or in the hay), facing down
- Opening a chest / using the shipping bin (reach forward), side
- Riding the horse: walk and gallop, side, up, down, with the horse drawn in.
  Ideally each horse colour; otherwise one horse.
- Getting on and off the horse

### Priority 2: tile pieces for real maps

The farm is drawn as one big grass field with plain rectangles for roads.
Using the atlases' edge and corner pieces needs tiles that join on the 32×32
grid. Make each of these for all 4 seasons, in the same style as the ground
atlases:

- **Grass–dirt edges:** a 16-piece set (4 straight edges, 4 outside corners,
  4 inside corners, and 4 plain fill variations)
- **Grass–cobblestone edges:** the same 16-piece set
- **Water with grass shore:** the same 16-piece set, plus 2–3 animation frames
  for the open water
- **Tilled soil edging** (optional): a 16-piece set, so a field reads as one
  plot rather than separate squares
- **Cliffs:** a 32-px grid set with top edge, face, left and right ends,
  corners, and stairs up the face
- **Bridges:** wooden and stone, crossing a gap 1–3 tiles wide, both
  across and up-down
- **Waterfall:** 3–4 animation frames

### Priority 3: crops without soil

Each crop's growth picture includes its own patch of the old soil, so planted
tiles don't match the new soil. Needed: each growth stage with just the
plant, on a transparent background, so the game puts it on the season's soil.

- Turnip, carrot, potato, tomato, corn, cabbage: 5 stages each (seed, sprout,
  young, grown, ripe)
- Strawberry: 4 stages
- A withered or dead plant (for crops that die at the season change)

### Priority 4: people and enemies

- **Townsfolk** (Lila, Mentor Ardan, Tessa, Ronan): an 8-frame walk in 4
  directions and a 2–4-frame idle. Today each has one frame per direction and
  a single walking frame.
- **Bandits and thieves:**
  - 8-frame walk in 4 directions
  - hacking at a fence or door (side)
  - hurt
  - knocked down
  - Two looks: scout and raider. Today all bandits use one raider sprite,
    recoloured in battles.
- **Shade (bandit leader):** a full sprite to match his portrait, 4-direction
  walk and idle
- **Future comrades:** the same set as the farmer's walk, plus a portrait.
  Each comrade's battle sprites come later, once the story says who they are.
- **More portraits:** 2–3 expressions each (normal, happy, angry or worried)
  for the farmer and each townsperson. Today there's one each.

### Priority 5: battles

- **Foe battle sprites,** front-facing, with an idle pose (2 frames), an
  attack and a hurt frame:
  - Bandit scout and bandit (raider)
  - Thornling (a thorny plant creature), Mudling (a mud blob) and Dusk Crow
    (a dark crow). These three are stand-ins drawn by a script.
  - Shade, as a boss
- **Battle backdrops,** 960×640, one each for the wilds (forest meadow), the
  town at night and the farm. Today the backdrop is a blurred screenshot.
- **Skill effects** (optional): slash, arrow rain, a healing sparkle,
  each 4–6 frames

### Priority 6: buildings and building states

- **Farmhouse extension wings** that join the house (left and right). Today
  the blue cottage stands in.
- **Construction stages** (foundation, frame, half-built) for the barn,
  stable, house wing and the town buildings. Today the game draws plain
  scaffolding lines.
- **Wrecked versions** of each town building that bandits can wreck:
  inn, chapel, windmill, West and East cottages, both farmhouses. Today they're
  just darkened.
- **Damaged fences and walls** (cracked, broken), for wood fences, gates
  and stone walls
- **Town buildings as separate pieces** (later): the town is one painted map
  for now. Separate building art would let it change, for example when buildings
  are wrecked and rebuilt.
- **Castle and fish shop interiors** (the castle tower currently reuses a hall)

### Priority 7: animals

Today each animal is one side-view picture that bobs as it walks.

- **Chicken, chick, cow (white and brown), horse (each colour):** 4-frame walk
  (side, up, down), plus eating and sleeping
- **Mood bubbles:** happy, unhappy and hungry, about 16 px. Today the game
  draws simple hearts.

### Priority 8: items, icons and interface

- **Fish:** the 10 fish are stand-ins drawn by a script. Needed: bluegill, carp,
  catfish, golden koi, perch, salmon, sardine, sea bass, squid and trout, about 24×12.
- **Product icons:** large egg, rich milk, fodder (hay bundle) and stone.
  The egg, milk and wood icons exist.
- **Tool tiers:** iron and gold hoe; gold axe; gold mallet. These are
  recoloured stand-ins today (the iron and gold watering cans, iron axe and mallet,
  and both scythes have real art).
- **Hotbar and inventory slot frames, a dialogue box frame and menu panels.**
  Today these are plain panels.
- **Small effects:** water splash, swing swoosh, hit spark, dust puff, fishing
  bobber and ripple, an arrow in flight. Today these are drawn by the game as
  simple lines.
- **Title logo** for "Super Disco Farm"

## 4. Notes for the art plan

- **Weapons in the farmer's hands:** with 7 weapons, drawing every swing for
  every weapon is a lot of work. The cheaper route is one set of swing poses
  with **empty hands**, plus one held sprite per weapon. The game places the
  weapon in his hand frame by frame, as it does today with the old design.
  For that route, mark where the hand is on each frame (for example, a
  bright pixel), or say so and I'll find it.
- **Shields** work the same way: one set of block poses with an empty arm
  and one sprite per shield. Alternatively, draw it with the Blue Buckler and
  the game repaints it for the other three.
- **Seasons:** anything outdoors can have 4 seasonal versions with the same
  file name, and the game picks the right one. Anything without them gets a
  tinted stand-in look.
- **New sheets** go in `art/source/`. A script cuts each one, so tell me
  what's on it (for example, "row 1 down, row 2 up").

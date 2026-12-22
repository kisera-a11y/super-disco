# Starting farm redesign: Stage A report

Stage A of the redesign brief ("Super Disco Farm: Starting Farm Redesign") is done: the new farm foundation, following `art/source/farm_concept.png`. Stages B to D haven't started.

![The new farm in all four seasons](stage_a/map_seasons.png)

## What Stage A covers

| Brief item | Done |
| --- | --- |
| Backup / branch | All work is on `claude/dreamy-franklin-uzcxcf`. The last commit before the redesign is `b3bfe28`. |
| Audit of the existing farm | Covered below, under "What changed". |
| Map boundaries and layout | 60 × 40 tiles (unchanged size), laid out after the concept. |
| Terrain, paths, elevation | TileMapLayers for water, dirt, cobblestone, cliffs, stairs and bridges, plus animated waterfalls. Three levels: the ridge and orchard, the main farm, and the south meadow. |
| Collision | Every blocked tile (forest, cliff, water, waterfall) is solid. Walls are merged into row runs, 1 body. |
| Navigation | `AStarGrid2D` over the layout. Trees, rocks and buildings are added as obstacles when a raid starts. |
| Town connection | Town is now reached up the north road; you arrive back under the arch. The wilds are reached down the south trail. |
| Everything else still works | All 511 automated checks pass (twice): farming, seasons, animals, riding, fishing, building, fences, raids, battles, saves, input. |

## The layout

One character per 32 px tile, in `scripts/farm_layout.gd`:

| Char | Ground | Walk | Till |
| --- | --- | --- | --- |
| `~` | forest border (trees drawn on it) | no | no |
| `.` | grass | yes | yes |
| `,` | wild grass: the ridge, the orchard terrace, the west bank, the ruins ledge | yes | no |
| `d` | dirt path | yes | no |
| `c` | cobblestone | yes | no |
| `s` | stairs | yes | no |
| `b` | bridge / dock | yes | no |
| `#` | cliff face | no | no |
| `w` | pond water | no | no (fish: pond) |
| `r` | stream water | no | no (fish: river) |
| `F` | waterfall | no | no (fish: river) |
| `t` | a choppable tree spot (grass under it) | tree blocks | after clearing |
| `o` | a breakable rock spot (grass under it) | rock blocks | after clearing |

Where things are, as the brief asked:

- **North:** the cobbled road in from town (cols 30–33), down a 4-wide flight of stairs off the ridge. A lantern and signboard mark it.
- **North-west:** the farmhouse on a cobbled lane, with the bin, mailbox, pots, planter, tools and barrel. Its extension wings still grow east of it, and that space is clear.
- **West:** a stream from the north cliffs with two waterfalls, a footbridge to the wild west bank (where a mill can go), and the south-west pond with a dock.
- **Centre:** open fields between the lane, the main road and the stream path. All of it is tillable.
- **North-east:** the orchard terrace, raised, with its own stairs. Nothing is planted there yet (Stage B).
- **East:** open meadow along a dirt path, for the barn, stable and pastures (there are hay bales there now).
- **South-east:** overgrown land, a thicket of 28 young trees and 8 stones to clear, with room for a workshop and greenhouse once cleared.
- **Far south-east:** the ruins ledge, raised with stairs, a cobbled floor and nothing on it (dormant).
- **South:** the dirt trail to the wilds.

A check in the tests confirms that every walkable tile (1,586 of them) can be reached from the house.

## How it's built

- **`scripts/farm_layout.gd`:** the tile map, plus helpers (`cell`, `blocked`, `tillable`, `water_at`, `spots`) and anchors: house, bin, well, exits, arrival points and raid entry points.
- **`tools/paint_farm_layout.py`:** redraws the map from shapes (rectangles, ellipses, cell lists) and prints the rows to paste in. You can also edit the map by hand.
- **`tools/make_farm_terrain.py`:** makes each season's terrain tiles from the ground atlases:
  - `terrain_dirt/cobble/water.png`: 16 edge shapes × 4 variations (512 × 128).
  - `terrain_cliff.png`: cliff top, cliff face, stairs, bridge across, bridge along.
  - `terrain_falls.png`: 4 waterfall frames.
- **`scripts/farm_terrain.gd`:** builds the TileMapLayers, the collision, the pathfinding grid and the waterfall animation, swaps the art each season, and places the forest-edge trees.
  - **Dual grid:** water, dirt and cobble sit on a layer shifted half a tile. Each tile picks one of 16 shapes from the four map tiles around it, so any layout gets correct edges and corners without hand-placing them.
  - **Layer order:** water, then dirt, then cobble, then cliffs, stairs and bridges. Stairs count as path and bridges count as water, so the ground runs on underneath them.

## What changed in the game

- **Tilling:** allowed on any open grass, not just the old homestead rectangle. Each refusal says why: path, water, wild ground, or something solid. The old boundary stakes are gone.
- **Building:** a barn or stable can't be laid across a path ("Keep the paths clear.").
- **Fishing:** the pond and the stream are read from the layout. The stream gives river fish.
- **Raids:**
  - Thieves come in from four entry points: the town road, the south trail, the west bank and the east meadow.
  - They follow A* routes down stairs and around cliffs, water, trees, rocks and buildings, and still break through fences.
  - They take longer to reach the fields than before, since they no longer walk straight through everything.
- **Trees and rocks:** 55 tree spots and 21 rock spots, all from the layout. The old farm had over 60 and 26. Regrowth works as before.
- **Travel:**
  - The north edge leads to town; you arrive at the top of the north stairs.
  - The south edge leads to the wilds; you arrive at the foot of the trail.
  - The first-day hint now says the shops are "up the north road".
- **Old saves:**
  - Saves now record which farm layout they were made on.
  - Loading a save from the old farm drops tilled soil, fences and trees that don't fit the new layout. Rocks too.
  - If you were outdoors on the farm, you start at the front door.
  - Barns and stables built on the old farm are kept where they were. One could end up overlapping a cliff or the stream; moving them is planned for Stage B.

## Changed files

**New**
- `scripts/farm_layout.gd`, `scripts/farm_terrain.gd`
- `tools/make_farm_terrain.py`, `tools/paint_farm_layout.py`
- `art/source/farm_concept.png`
- `assets/sprites/terrain_*.png` and `assets/sprites/seasons/<season>/terrain_*.png` (25 files)
- `docs/farm_stage_a.md`, `docs/stage_a/*.png`

**Changed**
- `scripts/main.gd`: world building, props, exits, fishing, raid spawns, the raid pathfinding update.
- `scripts/farm.gd`: tilling rules from the layout; the stakes are removed.
- `scripts/enemy.gd`: farm thieves follow terrain routes.
- `scripts/woodland.gd`, `scripts/quarry.gd`: spots come from the layout.
- `scripts/construction.gd`: no building on paths.
- `scripts/save_system.gd`: layout version, old-save clean-up.
- `tests/smoke_test.gd`: positions moved to the new map, plus new checks.
- `tools/screenshot.gd`: positions moved to the new map.
- `README.md`, `docs/technical_overview.md`, `docs/farm_map.png`, `docs/tilling.png`.

## Test results

**511 checks, all passing**, run twice. That's 15 more than before. The new ones check:
- the layout's size, and that every open tile can be reached;
- that the terrain is on tile map layers, with two waterfalls;
- that you can't walk off a cliff or wade the stream, but can take the stairs and cross the footbridge;
- that the pond and stream are fishable, with the right kind of fish;
- that raiders have a route from the town road to the fields and go around trees and the house;
- tilling on grass, but not on paths, cobblestones, the pond, cliffs or wild ground;
- that no barn can be laid across the road;
- that old-farm saves drop soil, fences and trees that don't fit, and put you at the door;
- that saves record the layout version.

Every older check was kept; only their positions moved to the new map.

Verified by screenshot (`docs/stage_a/`):

| Shot | Shows |
| --- | --- |
| `map_spring/summer/fall/winter.png` | The whole farm in each season |
| `fish.png` | Fishing off the dock |
| `raid.png` | Thieves arriving at the fields |
| `build.png` | A barn and stable going up in the east meadow |
| `fields_fall.png` | Tilled plots in fall |

Nobody has played it with a keyboard or controller yet.

## Missing artwork, in priority order

Placeholders are generated by `tools/make_farm_terrain.py` until these arrive. Drawn at 32 × 32 game pixels per tile, transparent background where noted, one sheet per item, no labels. Each item needs all four seasons (spring, summer, fall, winter) unless it says otherwise.

| # | Name (file) | Purpose | Size | Frames / pieces | Connects to | Priority |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `terrain_dirt` | Dirt path with real edges into grass | 512 × 128 | 16 edge shapes × 4 variations (dual-grid order: top-left 1, top-right 2, bottom-left 4, bottom-right 8) | grass | High |
| 2 | `terrain_water` | Pond and stream with shoreline | 512 × 128 | 16 × 4, as above; optionally 4 animation frames | grass, bridges, falls | High |
| 3 | `terrain_cliff` | Cliff top lip, cliff face, inner and outer corners, ends | 32 × 32 each | top, face, 2 outer corners, 2 inner corners, left and right ends (8 per season) | grass above and below, stairs, falls | High |
| 4 | `terrain_stairs` | Stairs cut into a cliff | 32 × 32 | left edge, middle, right edge × top and bottom rows (6) | cliff, path | High |
| 5 | `terrain_cobble` | Cobblestone road and lane, with edges | 512 × 128 | 16 × 4 | grass, dirt | Medium |
| 6 | `terrain_falls` | Waterfall two tiles wide, two tall | 64 × 64 | 4 animation frames, plus a splash at the foot | stream, cliff | Medium |
| 7 | `terrain_bridge` | Footbridge across the stream, and the dock | 32 × 32 | bridge left, middle and right; dock end and middle; posts (transparent) | water, path | Medium |
| 8 | `farm_arch` | Stone archway over the north road | about 160 × 128, transparent | 1 | cobble, forest | Medium |
| 9 | `forest_edge` | Dense tree-line tiles for the border (instead of single trees) | 32 × 32 | edges, corners, fill (about 13) | grass | Medium |
| 10 | `orchard_tree` | Fruit trees for the terrace (Stage B) | about 64 × 80, transparent | growth stages, fruiting, bare | — | Stage B |
| 11 | `ruins_*` | Ancient ruin pieces: broken pillars, wall stubs, an altar | various, transparent | dormant and awakened | cobble ledge | Stage D |
| 12 | `mill`, `workshop`, `greenhouse` | Future buildings for the west bank and the south-east | building scale (about 128–192 wide), transparent | built, plus construction and wrecked states | grass | Stage D |
| 13 | `fence_*` / `gate_*` per season | Existing fences already have seasonal art; check that they still match the new ground | — | — | — | Low |

Also still outstanding from `docs/asset_list.md`: crop growth stages without their soil patch. Planted tiles still carry the old soil art.

## Known limits

- **Generated edges:** the edge tiles are made from the plain atlas tiles. Edges read clearly but are plainer than the concept: no pebbles on the path edges, simple shorelines. Real edge art (items 1–5) will replace them without code changes.
- **Cliff corners:** cliffs use one top piece and one face piece, so their corners are square.
- **Grass:** it's still one repeating texture under everything, with no variation tiles (flowers, tufts).
- **Forest border:** it's made of individual tree sprites, which is fine but busy at the edges.
- **Navigation:** it's a grid (A*), not a NavigationRegion, because nothing else needs navmeshes. Animals stay in their barn and stable interiors as before, so they don't need outdoor navigation yet.
- **Placed buildings in old saves:** barns and stables from old saves aren't moved.

## Stage B (waiting for approval)

These are the next items from the brief: making the farm work as a farm.
- the orchard terrace with fruit trees;
- reserved, pre-marked lots for the barn, stable and pastures (and moving old-save buildings onto them);
- a garden by the house;
- dock and stream fishing spots marked;
- clearing the overgrown south-east to unlock more plots.

# Super Disco Farm

A cozy top-down farming game with a twist: hooded thieves raid your fields some
nights, and you have to grab your sword and defend your crops.

Built with **Godot 4.3** (GL Compatibility renderer).

![Day](docs/screenshot_day.png)
![Night raid](docs/screenshot_night.png)

| Home | Seed Shop | Barn | Forge |
| --- | --- | --- | --- |
| ![Home](docs/interior_house.png) | ![Seed Shop](docs/interior_shop.png) | ![Barn](docs/interior_barn.png) | ![Forge](docs/interior_smithy.png) |

## Running

Open the folder in Godot 4.3+ and press **F5**, or from a terminal:

```sh
godot --path .
```

The game opens on the title screen.

## Title screen, saving and loading

![Title screen](docs/title.png)

- **Title screen:** **Continue** loads your most recent save, **New game** starts a fresh farm in one of three save slots, **Load game** picks a save, **Delete save** removes one, and **Quit** closes the game. Continue, Load and Delete are greyed out until there's a save.
- **Saving:** the game saves itself into your slot every time you **sleep in your bed**. You can also save any time from the **pause menu** (Esc or P), into any slot; saving over a different slot asks first. You can't save while thieves or bandits are about.
- **Pause menu:** Esc or P pauses the game: Resume, Save game, Load game, Delete a save, or Quit to title (anything unsaved is lost).
- **Deleting:** pick a slot from Delete save (title screen) or Delete a save (pause menu). It always asks first, with "No, keep it" selected. Deleting the slot you're playing removes the file but not your game: it's saved there again the next time you sleep or save.
- **What's saved:** everything: the date and time, where you are (and the horse you're riding), money, tools, seeds, your basket, wood and stone, weapons and shields, animals, tilled soil and crops, fences and walls, buildings (damage, wrecks and half-finished work included), trees and rocks, friendship, heart events and story progress, and any raid set for tonight.
- **Where:** save files are in Godot's user data folder, under `saves/slot_1.save` to `slot_3.save` (on Windows `%APPDATA%\Godot\app_userdata\Super Disco Farm`, on Linux `~/.local/share/godot/app_userdata/Super Disco Farm`, on macOS `~/Library/Application Support/Godot/app_userdata/Super Disco Farm`). They can't contain code, so a save file from someone else is safe to load.

![Saving from the pause menu](docs/save_menu.png)

## The farm

![The whole farm](docs/farm_map.png)

The farm is 60 x 40 tiles (four screens), on three levels joined by stairs. The camera follows you outdoors. It follows the farm concept (`art/source/farm_concept.png`); see [the Stage A report](docs/farm_stage_a.md) for how it's built. New ground art (ENV-001) is trialled in a separate test area first. The spring grass library is approved ([baseline](docs/env_baseline_spring.md)); cobblestone and farming soil come next ([Batch 3 requirements](docs/env_batch3_requirements.md)). Natural rocks (ENV-002) are in their own validation scene, `scenes/rock_test.tscn` (approved: [record](docs/env002_r1_approved.md)). Destructible rocks and minerals (ENV-002 R2), mined with the mallet, are in their own test scene, `scenes/env002_test.tscn`, awaiting review ([report](docs/env002_r2_destructible.md)). The farm's rocks use the approved R3-A3 destruction stages ([integration report](docs/env002_r3a3_farm_integration.md); validation in `scenes/r3a_test.tscn`, [report](docs/env002_r3a3_destruction.md)). It follows R3-A2 ([report](docs/env002_r3a2_destruction.md)) and R3-A ([report](docs/env002_r3a_destruction.md)). History: [development log](docs/development_log.md).

- **North:** the cobbled **road to town** comes in under the forest at the top, down a flight of stairs off the ridge.
- **Your house** (north-west) sits on a cobbled lane, with the shipping bin, mailbox and flower pots out front and room to the east for its extensions. The **well** is by the main road.
- **West:** a **stream** falls off the northern cliffs, runs down the west side (a footbridge crosses it to the wild west bank) and falls again into the **pond**.
- **The fields** fill the middle: till any open grass.
- **North-east:** the **orchard terrace**, up its own stairs.
- **East:** open meadow along a dirt path, the place for the **barn**, **stable** and pastures.
- **Down the main stairs** (south): the **pond** with its dock (south-west), the **overgrown south-east**, thick with young trees and stones to clear, and the **ruins** on a ledge in the far corner (nothing there yet).
- **South:** the dirt trail runs on into **the wilds**.

## The town

![The town](docs/town_map.png)

Follow the cobbled road north off the farm and the screen changes to the town. Walk off the town's west road to go home. A horse you're riding comes with you.

The town is built straight from the concept painting (`art/source/town_concept.png`): the painting is the ground, and a walk map says where you can go. It's laid out on several levels joined by stairs and bridges:

- **The square** in the middle: the fountain, the **Inn**, **Tessa's Seed Shop**, the **Chapel**, **Ronan's Forge**, and two **market stalls**.
- **Up the west stairs:** the old **shrine** at the top of the cliff.
- **Up the east stairs:** the **Castle Tower**, the **Hilltop Farmhouse** and its barn, and round past the well to the **Windmill**. A track behind the chapel leads over the **wooden bridge** below the waterfall.
- **Down the big stairs:** over the stone bridge to the **docks** and the fish shop.
- **Down the small steps** off the lane: the meadow and the **park** with its blossom trees.
- **Over by the east waterfall:** the **East Farmhouse**.

![The stairs up to the castle, the forge on the left and the East Farmhouse on the right](docs/town_castle_stairs.png)

Places:

- **The Inn:** rest in one of the beds (E) for 30G to restore your health. Handy before or during a fight.
- **The Chapel**, **the Windmill**, **the Castle Tower**, **the two cottages** and **the two farmhouses** can all be visited. Lila lives in the West Cottage; the East Cottage and both farmhouses are empty, ready for new townsfolk. The farmhouses use the farmhouse room for now.
- **Market stalls** open two days a week each, 8:00 to 16:00, with a seller behind the counter. Press E at the stall to buy. When shut, the stall tells you which days it opens.

| Stall | Open | Sells |
| --- | --- | --- |
| Builder's Stall (blue) | Tuesdays and Fridays | 10 wood for 60G, 10 stone for 80G |
| Market Stall (orange) | Wednesdays and Saturdays | Hearty stew (full health) for 40G, 5 fodder for 40G |

Day 1 is a Monday. The fish shop is scenery for now.

- **Hidden paths:** three paths are tucked out of sight. Each ends at a treasure chest that pays out once: behind the big oak west of Lila's cottage, behind the pines by the small steps, and in the nook past the wooden bridge. The two tree paths run under the trees' leaves, which hide you as you walk through.
- **Town raids** are scripted events, never random. Each one in `TOWN_RAIDS` (`scripts/game_state.gd`) has a day (0 = only when the story sets it off), how many bandits come, which buildings they go for first, and its own warning and arrival lines. Story beats set them off with the `town_raid` effect, and other code can call `main.trigger_town_raid(event)`. Each happens once, and the farm isn't raided the same night. The two placeholder events (bandit scouts, and a gang after the inn and windmill) are both set off by the sample story.
- **During a raid:** you're warned at 16:00. At 19:00 the bandits come in from the town's edges (the west road, the docks, the park, the hilltop and the east farm), find their way along the paths to their target (or the nearest standing building) and hack at its door until it's wrecked, then move on to the next. Meeting a bandit (or hitting one) starts a turn-based battle against it and any bandits close by (see Battles). Beat them to drive them out of town. Any still in town at the end of the night wreck one more building each on their way out. The shop, forge and castle are never attacked.
- **Rebuilding:** a wrecked building is darkened and can't be entered. Hammer it with the Build tool (6): the first blow pays half its wood, then keep hammering until it's back up. The town thanks you with gold.

| Building | Rebuild wood | Hammer blows | Reward | Takes hits |
| --- | --- | --- | --- | --- |
| Cottage (x2) | 15 | 8 | 80G | 10 |
| Farmhouse (x2) | 20 | 9 | 100G | 12 |
| Inn | 25 | 12 | 150G | 16 |
| Windmill | 25 | 12 | 150G | 16 |
| Chapel | 30 | 14 | 180G | 20 |

**Changing the town:** `tools/build_town.py` holds the layout in the concept painting's own pixels: walkable areas, blocked spots (buildings, props, water), building outlines and doors, stalls, chests, tree canopies and raid entry points. Run it to rebuild the map, the walk map (`assets/maps/`), the building cut-outs and `scripts/town_layout.gd`:

```sh
python3 tools/build_town.py
```

When separate tiles and building art arrive, pieces can be swapped in one at a time.

![Bandits at the inn, a wrecked cottage](docs/town_raid.png)

## Townsfolk

![Chatting with Lila](docs/talk_lila.png)

Four people live in town, each with a portrait and walking sprites from the character sheet:

| Who | Lives | Day |
| --- | --- | --- |
| **Lila** | West Cottage | Garden 8:00, the square 10:00, outside the shop 13:00, the docks 15:00, the inn 18:00, home 21:00 |
| **Ardan** | The Chapel | Chapel steps 9:00, the square 11:00, chapel 13:00, the shrine 17:00, the inn 19:00, chapel 21:00 |
| **Tessa** | Seed Shop | Behind the counter 6:00 to 18:00, the inn 18:00, back at the shop 21:00 |
| **Ronan** | The Forge | At the anvil 6:00 to 18:00, the inn 18:00, back at the forge 21:00 |

They find their way along the town's streets, stairs and bridges between places, and go in and out of buildings through their doors.

- **Talking:** press E next to someone (or at the counter/anvil for Tessa and Ronan). Their portrait, name and friendship hearts come up with what they have to say, which depends on the season, recent raids, how well you know them, and the day. The clock stops while you talk.
- **Shopping:** the seed shop and the forge only open while Tessa and Ronan are at work (6:00 to 18:00). Talk to them at the counter and pick **Buy seeds** or **Weapons, shields and tools**.
- **Friendship:** up to 10 hearts (100 points each). Chatting the first time each day gives +10. Driving off a town raid gives everyone +30.
- **Gifts:** once a day per person, pick **Give a gift** and choose something from your basket (crops, eggs, milk). Loved gifts give +80, liked +45, others +20, disliked ones -20.

| Who | Loves | Likes | Dislikes |
| --- | --- | --- | --- |
| Lila | Strawberry | Tomato, cabbage, eggs | Potato |
| Ardan | Rich milk | Milk, cabbage, potato | Corn |
| Tessa | Corn | Carrot, turnip, strawberry | Milk |
| Ronan | Potato | Eggs, corn, milk | Strawberry |

- **Raids:** when bandits come into town, everyone outdoors hurries home. If someone's home is wrecked, they stay at the inn until you rebuild it.
- **Heart events:** at 2, 5 and 8 hearts, each person has a short scene with you. It plays when you meet them in the right place at the right time, at most one scene a day, in order. Each ends with a choice that changes how much friendship you gain, and some give a gift.

| Who | 2 hearts | 5 hearts | 8 hearts |
| --- | --- | --- | --- |
| Lila | Her sulking moonleaf (town, 8:00-13:00) | Why she came to town (inn, evening) | Sunset at the windmill, gives 6 strawberry seeds (town, 15:00-18:00) |
| Ardan | Why do you fight? (chapel, afternoon) | The battle at the windmill, restores your health (town, 17:00-19:00) | His old Knight's Shield (chapel, daytime) |
| Tessa | The jammed seed sorter (shop, open hours) | Her dad's goggles, gives 5 corn seeds (inn, evening) | A seed kit: 3 of every seed (shop, open hours) |
| Ronan | How to grip a sword (forge, open hours) | The story of his scar (inn, evening) | A Steel Sword made for you (forge, open hours) |

  Leaving a scene early (Esc) means it plays again another day. If you already own the weapon or shield, you get gold instead.

![A heart event](docs/heart_event.png)
- **Editing:** schedules, places, likes, heart events and every line of dialogue are plain data in `scripts/townsfolk_data.gd`. The dialogue is placeholder writing for now, ready to be replaced as the story takes shape.

## Story

The main story is a list of **story beats** in `scripts/story_data.gd`. Each beat is a short scene in the dialogue box that plays once, the first time all its conditions are met. Beats are checked when you go into or out of a building, travel between the farm and town, wake up, and every ten in-game minutes outdoors. A story beat that's ready plays before any heart event.

- **Conditions** (all optional): earlier beats played (`after`), place (`where`), time window (`from`/`to`), `day_min`, days since another beat (`days_after`), `season`, `hearts` with someone, total gold earned from shipping (`shipped_min`), a town raid beaten or over (`raid_over`), story `flags` / `not_flags`, and someone who must be there (`present`). Beats wait while bandits are in town unless they say `during_raid`.
- **Scene:** lines from any townsperson, from you, from Shade, or from a narrator (no portrait), then an optional choice. Each answer has its own reply and effects.
- **Effects:** set the **goal** shown under the top bar, set story flags, start a town raid tonight, change friendship, and rewards (gold, healing, seeds, a weapon or a shield).
- **Leaving early:** pressing Esc partway through a scene doesn't count it; it plays again next time.

![A story beat](docs/story.png)

The sample story is placeholder writing:

| Beat | When | What happens |
| --- | --- | --- |
| welcome | first time in town | Ardan greets you. Goal: ship some crops |
| first_shipment | at home, after your first shipment pays out | A note from Ardan. Goal: visit him at the chapel |
| ardan_warning | chapel, 6:00-16:00, Ardan there | He warns of bandits: the **scouts raid** comes that night |
| scouts_after | in town, once the scouts raid is over | A letter signed by **Shade**. Goal: get stronger |
| gang_coming | chapel, 5+ days later, Ardan there | The **gang raid** comes that night, after the inn and windmill |
| gang_after | in town, once the gang is beaten, Ardan nearby | Ardan knew Shade, long ago. 300G. "To be continued..." |

## How to play

The game plays with a keyboard or a controller (Xbox-style names; any
controller Godot recognises works).

| Keyboard | Controller | Action |
| --- | --- | --- |
| WASD / Arrows | Left stick / D-pad | Move |
| Space / J | X | Use the selected tool on the tile you face |
| E / K | A | Interact: harvest a ripe crop, use the shipping bin, enter a building, sleep in bed, buy seeds at the counter, rest in the hay or at the inn, pet a cat |
| 1–9 / Tab | LB / RB | Pick a tool: Hoe, Watering Can, Seeds, Weapon, Axe, Build, Mallet, Scythe, Fishing Rod (LB / RB step back and forward) |
| Q | Right stick left / right (or the inventory) | Change seed type; with the Build tool, pick what to build (fence, gate, stone wall, barn, stable, house) |
| R | Right stick up / down (or the inventory) | Switch between the weapons you own |
| Shift / L (hold) | LT (hold) | Raise your shield |
| C (hold) | RT (hold) or click the left stick | Run |
| V | B | Dodge roll: a quick dash nothing can hit you during |
| F | Y | Get on a horse next to you, or get off |
| I | Back / Select | Inventory |
| Esc / P | Start | Pause menu: inventory, save, load, quit to title |

In menus: move with WASD / arrows / d-pad / stick, pick with E / Enter / A,
and go back with Esc / B. In the seed shop and the animal catalog, R / Y buys
more at once (5 seeds, 10 fodder).

**On-screen hints follow what you're using:** press a key and they name keys
(Space, E, Shift...); press a controller button and they name buttons (X, A,
LT...). That covers the controls line under the hotbar, the shield slot,
every menu's hint, and messages like "Press X!" when a fish bites. On a
controller the hotbar hides its 1-9 numbers, since LB / RB step through it.

**PlayStation and Switch:** the button names match the controller you use,
recognised by its name (Xbox names for anything else). The pause menu's
**Controller buttons** option fixes them to Xbox, PlayStation or Switch
instead of Automatic, and the game remembers the choice. Buttons go by where
they sit on the pad, except that on a Switch controller confirm and back
trade places, as in Nintendo's own games: **A** (right) confirms and
interacts, **B** (bottom) goes back and rolls.

| Position | Xbox | PlayStation | Switch | Does |
| --- | --- | --- | --- | --- |
| Bottom | A | Cross | B | Interact / pick (Switch: roll / back) |
| Right | B | Circle | A | Roll / back (Switch: interact / pick) |
| Left | X | Square | Y | Use tool |
| Top | Y | Triangle | X | Ride / buy more |
| Shoulders | LB / RB | L1 / R1 | L / R | Tools / pages |
| Triggers | LT / RT | L2 / R2 | ZL / ZR | Block / run |
| Menu buttons | Start / Back | Options / Share | (+) / (-) | Pause / inventory |

![Controller hints for Xbox, PlayStation and Switch](docs/controller_hints.png)

### Inventory

![The inventory's Tools page](docs/inventory.png)

Press **I** (Back / Select on a controller), or pick **Inventory** on the
pause menu. The game is paused while it's open. Its pages, switched with
**Q / R** or **LB / RB**:

| Page | Shows | Picking a slot |
| --- | --- | --- |
| Tools | Every tool and its upgrade level | Puts it in hand |
| Weapons | Every weapon (ones you don't own are faded, with their price) | Equips it and takes it in hand |
| Shields | Every shield | Equips it, or puts it away |
| Seeds | Every seed type, with how many you have and whether it's in season | Gets those seeds ready to plant |
| Items | Your basket (crops, eggs, milk, fish), wood and stone | Tells you what it's for |

The box below the slots describes the one you're on.

**With a mouse:** point at a slot to see it, click it to pick it, click a
page's name (or turn the wheel) to change page, right-click to go back to
the pause menu, and use the **Back** and **Close** buttons at the top. On a controller you
can also pick seeds and weapons here instead of with the right stick.

- **Farming:** till soil with the hoe, plant seeds, and water them every day with the watering can (watered soil turns darker). Watered crops grow overnight.
- **Growing your plot:** you can till any open grass on the farm, so the plot grows as you dig. The hoe won't work on paths, cobblestones, stairs, water, cliffs or the wild ground of the ridge, the orchard terrace, the west bank and the ruins, or under anything solid (buildings, trees, rocks, fences, the well); clear a tree or rock first to make room. Nothing sprouts back on tilled soil. To shrink or reshape a plot, hit empty tilled soil with the **mallet** (7) to flatten it back to grass (harvest or lose the crop first).
- **Clearing unwanted crops:** pick the **Scythe** (8) and swing at a growing crop to cut it down. The crop is lost but the soil stays tilled, ready to replant. A ripe crop is harvested into your basket instead, just like pressing E.

![Plots dug in the fields](docs/tilling.png)
- **Selling:** harvest ripe crops (they sparkle), drop them in the shipping bin, and get paid the next morning.
- **Buildings:** walk into a door (or press E at it) to go inside, and walk out through the doorway to leave.
  - **Home:** you wake up here. Sleep in your bed to end the day (this also saves the game).
  - **Seed Shop** (in town): Tessa sells seeds at the counter. Q switches the seed type.
  - **Barn** (once you build it): chickens live here. Rest in the hay once a day to restore your health, handy mid-raid.
  - **Stable** (once you build it): horses live here.
  - **Ronan's Forge** (in town): step up to the anvil to buy and equip weapons and shields, or upgrade your farm tools (A/D switches tabs).
- **Days:** a day runs 6:00 to 24:00 (about 2 real minutes) and the clock pauses while you are inside a building. Staying up past midnight makes you collapse.
- **Raids:** from day 2, thieves may come at 19:00. You get a warning at 16:00. They steal crops, and when there are none left they come for you. Knock a thief's health bar to zero to drive them off and earn a bounty. Thieves get one more point of health every 4 days. You can't sleep while thieves are on the farm or bandits are in town, but they can't follow you indoors. Get knocked out and you lose 20% of your gold.

Seeds are sold by Tessa at the Seed Shop counter (E buys 1, R buys 5). She only
sells seeds that are in season. Q switches between the seed types you have.

| Crop | Seed | Sells for | Days to grow | Seasons |
| --- | --- | --- | --- | --- |
| Turnip | 20G | 60G | 3 | Spring, Fall |
| Carrot | 30G | 85G | 4 | Fall |
| Potato | 35G | 110G | 5 | Spring |
| Strawberry | 50G | 150G | 6 | Spring, Summer |
| Tomato | 55G | 175G | 7 | Summer |
| Corn | 60G | 220G | 8 | Summer, Fall |
| Cabbage | 80G | 270G | 9 | Spring, Fall |

![Seed shop](docs/seed_shop.png)

## Seasons

![Spring, summer, fall and winter](docs/seasons.png)

The year runs **spring, summer, fall, winter**, 28 days each (day 113 starts Year 2). The top bar shows the season and day, e.g. "Summer 3".

- **Planting:** each crop can only be planted in its seasons (see the table above). The game tells you when a seed is out of season.
- **Season change:** on the first morning of a new season, crops that can't grow in it wither. The soil stays tilled, ready for the new season's seeds. Crops that grow in both seasons (corn from summer into fall, for example) carry on.
- **Winter:** nothing grows, and the seed shop has nothing to sell. A good time for chopping wood, breaking rocks, building, and looking after animals.
- **Seasonal art:** each season has its own art, cut from `art/source/seasons_sheet.png` by `tools/slice_seasons.py`:
  - **Ground:** green grass in spring and summer, fallen leaves in fall, snow in winter.
  - **Trees:** pink blossom in spring, green in summer, orange in fall, snow-covered in winter; the pines get snow in winter.
  - **Bushes and flowering bushes**, **rocks** and **stumps**.
  - **Fences, gates and stone walls**: weathered wood and mossy stone, autumn wood, and snow-capped in winter.
  - **The farm's ground:** the paths, cobblestones, pond, stream, waterfalls, cliffs, stairs and bridges all have each season's look (made by `tools/make_farm_terrain.py`).

  The cut-outs live in `assets/sprites/seasons/<season>/`, scaled to the size the game already used for each sprite. Anything without seasonal art (the flower patches, the pines outside winter, summer's smaller rocks) keeps the stand-in tint from `shaders/season.gdshader`. To change a piece, edit its box in `tools/slice_seasons.py` and run it.

## Around the farm and town

![Mailbox, pots, tools, hay and a cat outside the house](docs/props.png)

Objects and tools from the seasons sheet that the game didn't already have dress up the world (cut by `tools/slice_seasons.py`, placed in `_build_props()` in `scripts/main.gd`):

- **By the house:** a mailbox at the road, flower pots by the door, a shovel and rake against the wall, a window planter.
- **By the well and barrel:** buckets, a lantern, clay pots, a vase and a sack of grain.
- **Out on the farm:** hay bales where the barn will go, a cart by the road in from town, a pickaxe by the orchard, and mushrooms along the forest edge (gone in winter).
- **Butterflies** flutter over the flowers in spring and summer.
- **Cats:** one lives on the farm and three roam the town streets. Press **E** next to one to pet it.

The bigger objects (mailbox, pots, buckets, hay, cart) block walking; the small ones don't.

## Wood, fences and gates

![Fences and gates](docs/fences.png)

- **Chopping:** pick the Axe (5) and face a tree. Four blows fell it for **4 wood** and leave a stump; two more dig the stump out for **1 wood**. Wood shows in the top bar.
- **Regrowth:** each night, an empty tree spot has a 35% chance to sprout a sapling, which grows into a full tree after 2 days. Chopping a sapling clears it and gives no wood.
- **Building:** pick Build (6), press Q to choose a piece, and press Space to build it on the tile you face. A green preview means it fits; red means it doesn't (and Space tells you why). You can build anywhere on the farm except on crops, buildings, trees, rocks, or on top of someone. Building on empty tilled soil packs it down: when the piece or building is taken down or destroyed, grass is left behind, not tilled soil.

| Piece | Cost | Toughness | |
| --- | --- | --- | --- |
| Fence | 2 wood | 4 blows | Blocks everyone |
| Gate | 4 wood | 6 blows | Opens for you, stays shut for thieves |
| Stone wall | 3 stone | 12 blows | Blocks everyone; three times as tough as a fence |

- **Joining up:** neighbouring pieces link into a continuous fence, side to side and up and down.
- **Thieves:** a thief that walks into a fence or gate stops and hacks at it, one blow about every second, until it breaks. Damaged pieces show a health bar. A broken piece is gone and its wood is lost.
- **Taking down:** hit your own fence or gate with the axe, or a stone wall with the mallet, to remove it and get everything it cost back.

### Stone

![Stone walls and rocks](docs/stone_walls.png)

- **Breaking rocks:** pick the Mallet (7) and face a rock. Rocks break in three stages: a big boulder (3 blows, 2 stone), a medium rock (2 blows, 2 stone) and rubble (1 blow, 1 stone): **5 stone** per boulder. Stone shows in the top bar.
- **New rocks:** each night an empty rock spot has a 15% chance of a new boulder surfacing.
- **Stone walls:** with the Build tool, press Q until "Stone Wall" and build it like a fence. Walls join up with each other and with fences.
- The mallet is the hammer from the farm sheet, and the rocks and walls are from the farm sheet too.

## Buildings

![Buildings](docs/buildings.png)

Pick Build (6) and press Q until you reach the building you want.

- **Barn and stable:** stand where you want it and press Space. The building's footprint is laid out in front of you (green preview: it fits; red: it doesn't). Placing it pays the wood and leaves a **construction site**. Hammer the site with Space (Build tool) until it's finished; the progress bar shows how far along it is. Its door works once it's finished.
- **Farmhouse:** with "house" selected, face your house and press Space to start the next expansion. Scaffolding goes up to the right of the house; hammer it to finish. The house stays usable meanwhile.
- **Ruins:** raiders can wreck a barn or stable (darkened, no way in). Hammer it with the Build tool: the first blow pays half its wood, then hammer it back up. (Raiders on the farm don't attack buildings yet; bandits in town do, see The town.)

| Building | Wood | Hammer blows | |
| --- | --- | --- | --- |
| Barn | 40 | 20 | Rest in the hay; livestock later. One per farm for now. |
| Stable | 30 | 15 | Stalls for horses later. One per farm for now. |
| Farmhouse (house level 2) | 30 | 15 | Adds a wing; max health 12 |
| Manor (house level 3) | 60 | 25 | Bigger wing; max health 14 |

The house wing uses the blue cottage from the town sheet as placeholder art.
The Build tool's hammer is the same farm-sheet hammer as the mallet. All numbers are
in `STRUCTURES` and `HOUSE_LEVELS` in `scripts/game_state.gd`.

![Ruined barn and house expansion](docs/buildings_ruin.png)

## Fishing

![Waiting for a bite, a bite, and reeling in a golden koi](docs/fishing.png)

Pick the **Fishing Rod** (9), face water and press **Space** to cast. The
bobber floats where the line lands, and after a few seconds a fish bites:
the bobber dips, the rod bends and a **!** pops up over your head. Press
**Space** quickly to hook it. Too slow and it gets away; press too soon and
you reel in an empty line. Walking off, rolling, getting hit or switching
tools puts the rod down. The fish goes in your basket, to sell from the
shipping bin like crops (or give as a gift).

You can fish in the **farm pond** (from its dock or the bank), the **farm stream**
(river fish), the **river** under the town's
waterfall (from the wooden bridge) and the **sea** off the town docks. What
bites depends on where, the season and the time of day:

| Fish | Where | Season | When | Sells for |
| --- | --- | --- | --- | --- |
| Bluegill | Pond | Spring, Summer | All day | 40G |
| Carp | Pond, River | All year | All day | 35G |
| Perch | Pond | Fall, Winter | All day | 60G |
| Catfish | Pond, River | Summer, Fall | From 17:00 | 120G |
| Trout | River | Spring, Fall, Winter | Until 18:00 | 80G |
| Salmon | River | Fall | All day | 150G |
| Sardine | Sea | All year | All day | 30G |
| Sea Bass | Sea | Spring, Summer, Fall | All day | 90G |
| Squid | Sea | Winter | From 17:00 | 110G |
| Golden Koi | Pond, River | All year, rare | All day | 500G |

Pricier fish give you less time to hook them once they bite. The fish list
is `FISH` in `scripts/game_state.gd`; the town's fishing water is `FISHING`
in `tools/build_town.py`. The fish sprites are placeholders drawn by
`tools/make_fish_sprites.py` until there's fish art; the rod icon is cut from
the farmer's own casting frame.

## Livestock

![Barn and livestock catalog](docs/livestock.png)

Animals are bought, not given. Each barn and stable has a **catalog board**:
press E at it to buy animals and fodder, or sell a grown chicken.

| | Price | Lives in | Gives (when fed) | Best mood gives | Sells for |
| --- | --- | --- | --- | --- | --- |
| Chicken | 150G | Barn | Egg (30G) | Large Egg (50G) | 90G whole |
| Cow | 600G | Barn | Milk (110G) | Rich Milk (170G) | not for sale |
| Horse | 1200G | Stable | for riding (see below) | | not for sale |
| Fodder | 10G | storage | feeds one animal for a day | | |

The barn holds 8 animals (chickens and cows together, plus eggs in the nest), the stable 2 horses.

- **Feeding:** press E at the trough to give every hungry animal in that building one fodder. Fed animals make their product overnight.
- **Tending:** press E next to an animal to collect its egg or milk (a bubble shows it's ready; a gold rim means the better kind) and pet it. Ship goods from the bin like crops. An animal holds one product until you collect it.
- **Hatching:** press E at the barn's nest box to put an egg from your basket in it. It hatches into a chick after 3 nights. A chick grows into a chicken after 4 days on which it was fed.

### Riding

![Riding](docs/riding.png)

- **Getting on:** in the stable, stand next to a horse and press F. Ride out through the door.
- **On horseback** you move twice as fast. You can't use tools or raise your shield; E still works (harvesting, doors, the bin).
- **Getting off:** press F. Outside, the horse stays and grazes where you got off; walk up to it and press F to ride again. In the stable it goes back to its stall.
- **Doors:** riding up to the stable takes the horse inside with you. Any other building: you tie the horse up by the door.
- **Care:** a ride counts as brushing the horse for the day (mood). A miserable horse won't let you ride it.
- **Night:** every horse goes back to the stable overnight.
- Riding uses the rider-on-horse frames from the farmer's character sheet, galloping while you move. They're side-on, so the horse turns with your last left or right movement. Which horse you ride doesn't change the art: the sheet has one brown horse.

### Moods

Every animal has a mood from Miserable to Overjoyed, shown as five hearts under
it when you're close (and in the message when you tend it). Each night:

| | Mood |
| --- | --- |
| Fed | +2 |
| Petted that day (E) | +8 |
| Not petted | -3 |
| Went hungry | -20 |
| Thieves raided the farm | -10 |

- **Miserable** animals (a rain cloud hangs over them) give nothing, even when fed, and mope about slowly.
- **Overjoyed** animals give the better product: large eggs and rich milk.
- New animals start Content. Feeding and petting every day takes one from Content to Overjoyed in about 3 days.

![Stable](docs/livestock_stable.png)

## Tool upgrades

![The Tools tab at Ronan's Forge](docs/forge_tools.png)

Ronan upgrades your farm tools on the forge's **Tools** tab: basic, then **Iron**, then **Gold**. Each upgrade costs gold and stone and is ready at once. The hotbar shows the upgraded tool's icon and name.

| Tool | Basic | Iron | Gold | Iron cost | Gold cost |
| --- | --- | --- | --- | --- | --- |
| Hoe | 1 tile | 3 tiles across | 3 x 3 tiles | 300G + 10 stone | 900G + 25 stone |
| Watering Can | 1 tile | 3 tiles across | 3 x 3 tiles | 300G + 10 stone | 900G + 25 stone |
| Axe | Tree in 4 blows | 2 blows | 1 blow | 400G + 15 stone | 1100G + 30 stone |
| Mallet | Boulder in 6 blows | 4 blows | 3 blows | 400G + 15 stone | 1100G + 30 stone |
| Scythe | 1 tile | 3 tiles across | 3 x 3 tiles | 250G + 8 stone | 800G + 20 stone |

- **Area:** "3 tiles across" is the tile you face and its neighbours either side; "3 x 3" adds the two rows beyond it.
- **The hoe** skips anything it can't till (roads, fences, rocks) and tills the rest.
- **The scythe** gathers every ripe crop in its area, but only ever cuts down a young crop on the tile straight ahead, so a wide swing can't wipe out a row by accident.
- **Axe and mallet** upgrades hit harder, so stumps and rocks also take fewer blows; they also still take down fences and walls in one swing.
- **In his hands:** he swings the upgraded tool, with its head in iron blue or gold (the build hammer stays as it is). `tools/tool_frames.py` makes these copies of the tool frames by recolouring just the tool's metal; `tools/slice_player.py` runs it after cutting the frames.

  ![Each tool at basic, iron and gold, mid-swing](docs/tool_swings.png)

- **Icons:** the iron and gold watering cans, the iron axe and mallet, and both scythes are from the seasons sheet; the others are the basic icon recoloured (`tools/slice_seasons.py`).

## Battles

Out in the wilds and during town raids, fights are turn-based, JRPG style.
Touching a foe (or a bandit in town) switches to the battle screen; the world
is paused until it's over. Raids on the farm are still fought live, as before.

![A battle in the wilds](docs/battle_wilds.png)

- **Each round** you pick a command, then everyone, foes included, acts in order of speed:
  - **Attack** one foe (W/S or A/D to choose which).
  - **Skill:** costs SP. Your weapon gives you one skill, and you always have **First Aid** (heals almost half your HP).
  - **Item:** eat food from your basket: crops, eggs and milk heal HP, and milk, strawberries and tomatoes also give SP. The farm feeds the adventure.
  - **Defend:** halve the damage you take this round (and block more often with a shield).
  - **Run:** works more often the faster you are than the foes. Story battles can forbid it.
- **First strike:** hit a foe with your weapon (or an arrow) before it touches you and you get a free round. If it catches you from behind, it gets one.
- **Winning** pays experience and gold. Experience raises your **level**, which raises your HP, SP, attack, defence and speed.
- **Gear counts:** your weapon adds attack and your shield adds defence and a chance to block (see the tables below).
- **HP and SP** carry over between battles. Sleeping, the inn and the market's stew restore them.
- **Losing is game over:** with you gone, there's no one left to stand up for the town. Load your last save or go back to the title.
- **Controls:** W/S (d-pad) choose, E / Enter (A) picks, Esc (B) goes back. The mouse works too: point and click, right-click goes back.
- **Your level** shows on the pause screen.

| Weapon | Battle attack | Skill | SP | What it does |
| --- | --- | --- | --- | --- |
| Rusty Sword | +3 | Sweeping Slash | 4 | Hits every foe (0.8x) |
| Dagger | +4 | Twin Strike | 3 | Two quick stabs (0.7x each) |
| Steel Sword | +7 | Sweeping Slash | 4 | |
| Spear | +8 | Pierce | 4 | 1.5x, ignores defence |
| Bow | +6 | Arrow Rain | 4 | Hits every foe (0.7x) |
| Battle Axe | +10 | Cleave | 5 | 1.9x on one foe |
| Greatsword | +13 | Sweeping Slash | 4 | |

| Shield | Battle defence | Block chance |
| --- | --- | --- |
| Blue Buckler | +2 | 8% |
| Kite Shield | +4 | 12% |
| Knight's Shield | +6 | 16% |
| Warden's Shield | +8 | 20% |

**The wilds:** follow the dirt trail off the bottom of the farm (south, down the main stairs).
Six groups of foes roam there: Thornlings, Mudlings and Dusk Crows. Beaten
groups stay away until the next day. Walk back north to return to the farm.
It's a stand-in area for trying the battles out; the story can gate it, and
replace it, later.

![The wilds](docs/wilds.png)

**Town raids:** bandit scouts and bandits fight you in the town square. Each
raid's `foe` (in `TOWN_RAIDS`) says which kind of bandit its raiders are.

![Bandits in battle](docs/battle_town.png)

**Party and comrades:** for now you fight alone, but the battle screen is
built for a party of up to three. Comrades are defined in `COMRADES` in
`scripts/battle_data.gd` (stats per level, skills, portrait), and a story
beat adds one with the effect `"join": "<id>"`. There's a commented example.

**Tuning:** foes, skills, food, gear bonuses and the experience curve are all
plain data in `scripts/battle_data.gd`. The foe sprites are placeholders drawn
by `tools/make_foe_sprites.py`; the bandits use Shade's sprite. The backdrop is
a blurred picture of where the battle started.

## Weapons

Bought at Ronan's Forge. Swords and axes swing in an arc in front of you, the
spear thrusts straight ahead, and the bow fires arrows.

| Weapon | Price | Damage | Speed | Notes |
| --- | --- | --- | --- | --- |
| Rusty Sword | starter | 1 | Fast | |
| Dagger | 150G | 1 | Very fast | Short reach |
| Steel Sword | 400G | 2 | Fast | |
| Spear | 500G | 2 | Medium | Long, narrow reach |
| Bow | 600G | 1 | Medium | Arrows fly ~320px |
| Battle Axe | 700G | 3 | Slow | Big knockback |
| Greatsword | 1200G | 4 | Slow | Wide, long sweep |

Stats live in `WEAPONS` in `scripts/game_state.gd`.

![Forge](docs/forge_menu.png)

## Shields

Also from the forge. Hold **Shift** (or **L**) to raise your shield: hits from
the front are blocked completely and the thief gets shoved back. While it's up
you move at half speed, keep facing the same way, and can't attack. Better
shields guard a wider angle and can block on their own even when lowered.
Choosing your equipped shield in the menu puts it away.

| Shield | Price | Guards | Auto-block when lowered | Shove |
| --- | --- | --- | --- | --- |
| Blue Buckler | 250G | 120° | – | Light |
| Kite Shield | 500G | 160° | 15% | Medium |
| Knight's Shield | 900G | 200° | 25% | Strong |
| Warden's Shield | 1400G | 260° | 35% | Very strong |

Stats live in `SHIELDS` in `scripts/game_state.gd`.

![Shields](docs/forge_shields.png)

## The farmer

![The farmer's animations](docs/character.png)

The farmer is animated from his character sheet (`art/source/player_sheet.png`).
`tools/slice_player.py` cuts all 243 frames on it into `assets/sprites/player/`,
lines each one up by his feet, evens out his size from row to row, and writes
`scripts/player_frames.gd`. The game plays:

- **Standing, walking and running** facing down, sideways and up. Hold **C** to
  run (60% faster). These use the new-style four-direction walk sheet
  (`art/source/player_walk_4dir.png`, cut as `walk4_0..31`: down, up, left and
  right rows of eight). The game uses the right-facing row mirrored for left,
  and never mirrors the down and up rows. Running plays the walk faster.
  (`art/source/player_front_walk.png`, the first front walk, is still cut as
  `front_walk_*`: the other front sheets are scaled to match it.)
- **Front-view actions:** facing down, the hoe swing, the sword slash and
  holding up the shield also use front-view sheets in the newer style
  (`art/source/player_front_hoe.png`, `player_front_sword.png`,
  `player_front_shield.png`, cut as `front_hoe_*`, `front_sword_*`,
  `front_shield_*`). The sword sheet has the sword drawn in, so only the rusty
  and steel swords use it; other weapons keep the side-on swing facing down.
  The shield sheet draws the Blue Buckler, and `tools/tool_frames.py` repaints
  it in the other shields' colours; it also makes the iron and gold hoe.
  `art/source/player_front_plan.png` is the planned full front-view set, and
  `art/source/player_plan_*.png` are the planned full sets in every direction
  and the equipment chart. They're references for making more sheets, not cut:
  their figures are too small and sit on labelled panels.
- **Dodge roll (V):** a quick dash; nothing can hit you while you roll. You can
  roll again after 0.7 seconds.
- **Tools:** hoeing, watering, chopping with the axe, the scythe, and the
  hammer swing for the mallet and for building.
- **Weapons:** he swings the weapon you have equipped, held in his hand: the
  rusty sword, dagger, steel sword, battle axe and greatsword slash through an
  arc with a light swoosh trail, and the spear thrusts forward. Swing again
  quickly for a back-slash, and a third time for a **spin attack** that hits
  everything around you. The bow draws and shoots using the sheet's own bow
  frames.
- **Shields:** from the side he braces behind your equipped shield, held out
  in his forward hand; from the front it's on his arm, and from behind it's
  on his back.
- **Reactions:** flinching when hit; kneeling to plant seeds; reaching out to
  harvest and to use the shipping bin; opening hidden chests; sitting down to
  rest at the inn or in the hay; cheering when the bandits are driven off.
- **On horseback:** the sheet's rider-on-horse frames, galloping while you
  move, and the jump down when you get off.

The sheet's other frames (jumping, falling, climbing, magic, fishing, the net,
the sickle, pushing and pulling, emotes, waving, pointing and more) are cut and
ready in `assets/sprites/player/` for when the game has a use for them.

**Limits of the sheet:**
- Actions (tools, weapons, reactions) are only drawn from the side, so facing
  up or down he does them side-on, turned to the way you last moved sideways.
  The exceptions are the front-view hoe, sword slash and shield above.
- The sheet's own sword attacks have a sword drawn in, so weapon swings use
  his empty-handed poses (reaching back, pointing, reaching forward) with your
  weapon drawn in his hand and turned through the swing. The hand positions in
  those frames are in `HANDS` in `tools/slice_player.py`, and each weapon's
  grip and swing arcs are `GRIPS` and `SWING_ARCS` in `scripts/player.gd`.
- There are no shield frames: blocking uses his braced pose from the "Push"
  frames with the shield placed in his hand.

To change which frames an animation uses, edit `ANIMS` in
`tools/slice_player.py` and run it (needs Pillow, NumPy and SciPy):

```sh
python3 tools/slice_player.py
```

`tools/player_shot.tscn` renders him in every animation, as in the picture above.

## Project layout

```
scenes/main.tscn        entry scene
scripts/main.gd         world layout, clock, day/night, raids, buildings
scripts/game_state.gd   autoload "Game": calendar, gold, inventory, crop data
scripts/farm.gd         field grid: till / water / plant / harvest
scripts/player.gd       farmer movement, tools, sword
scripts/enemy.gd        hooded thief AI (farm raids live; town raids start battles)
scripts/battle.gd       the turn-based battle screen
scripts/battle_data.gd  party members, foes, skills, battle food and gear bonuses (edit me)
scripts/game_over.gd    the game over screen, after losing a battle
scripts/wilds.gd        the wilds: the first adventure area, and where its foes roam
scripts/foe.gd          a foe walking about in the wilds
scripts/interior.gd     building interiors: room art, walls, furniture, interaction spots
scripts/player_frames.gd  generated by tools/slice_player.py: the farmer's frames and animations
scripts/inventory_screen.gd  the inventory pages on the pause screen
scripts/weapon_menu.gd  Ronan's forge menu (buy / equip weapons and shields, upgrade tools)
scripts/townsfolk.gd    townsfolk: schedules, walking routes, raids, picking lines
scripts/townsfolk_data.gd  townsfolk places, schedules, likes and dialogue (edit me)
scripts/story_data.gd      the main story's beats: conditions, scenes, effects (edit me)
scripts/story.gd           picks which story beat is ready to play
scripts/save_system.gd     save slots: writing, reading and rebuilding the world from a save
scripts/title.gd           the title screen (scenes/title.tscn, the game's start scene)
scripts/pause_menu.gd      the in-game menu (Esc / P)
scripts/menu_list.gd       the boxed option list both menus use
scripts/npc.gd          one townsperson (walking, doors, sprites)
scripts/town.gd         the painted town: ground, walls from the walk map, pathfinding, stalls, chests
scripts/town_layout.gd  generated by tools/build_town.py: where everything in town is
scripts/dialogue_box.gd chat box: portrait, hearts, line, choices
scripts/arrow.gd        bow projectile
scripts/fences.gd       placed fences and gates: building, preview, removal, linking
scripts/fence.gd        one fence or gate piece (gate opens for the farmer)
scripts/woodland.gd     choppable trees: spots, chopping reach, nightly regrowth
scripts/tree.gd         one tree: sapling, tree, stump
scripts/quarry.gd       breakable rocks: spots, mallet reach, new boulders overnight
scripts/rock.gd         one rock: big, medium, small
scripts/construction.gd building placement, footprint preview, house expansions
scripts/animal.gd       a farm animal wandering in the barn or stable
scripts/livestock_menu.gd  livestock catalog (buy animals and fodder, sell chickens)
scripts/structure.gd    one building: construction site, built, ruined; the farmhouse levels
scripts/hud.gd          on-screen status
assets/sprites/         sprites cut from the source sheets
art/source/             original art sheets (farm_sheet_* have real transparency)
tools/slice_sprites.py  regenerates assets/sprites from art/source
tools/slice_player.py   cuts the farmer's frames from art/source/player_sheet.png
tools/make_fish_sprites.py  placeholder fish sprites and the rod icon
tools/make_foe_sprites.py   placeholder battle sprites for the wild foes
tools/tool_frames.py  iron and gold copies of the farmer's tool frames
tools/slice_seasons.py  cuts the four-season art from art/source/seasons_sheet.png
tools/screenshot.tscn   renders a staged screenshot (needs a display)
tools/title_shot.tscn   renders the title screen (needs a display)
tests/smoke_test.tscn   headless logic test
```

## Art pipeline

Sprites are cut out of the sheets in `art/source/` by `tools/slice_sprites.py`.
The ground (grass, dirt roads and tilled soil, dry and watered, in each season)
comes from the four ground atlases in `art/source/ground/`, cut by
`tools/slice_ground.py`. Change a tile by changing its number in `PICKS`
(`python3 tools/slice_ground.py --boxes` writes numbered maps of the atlases).
Crop growth stages, seed packets, produce and farm tools come from
`farm_sheet_c.png` (see `CROP_STAGES`, `CROP_ICONS`, `FARM_SPRITES` and
`FARM_TILES` in the script); the other two farm sheets are there for fences,
rocks, stumps and animals later. The script needs Pillow, NumPy and SciPy.

To add a sprite, add its bounding box on the
sheet and target height to `SPRITES` in that script (rooms go in `INTERIORS`;
their furniture collision boxes live in `_build_interiors()` in `scripts/main.gd`,
in the room image's pixel coordinates), then run:

```sh
python3 tools/slice_sprites.py
```

## Tests

```sh
godot --headless --path . res://tests/smoke_test.tscn
```

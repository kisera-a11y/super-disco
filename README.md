# Super Disco Farm

A cozy top-down farming game with a twist: hooded thieves raid your fields some
nights, and you have to grab your sword and defend your crops.

Built with **Godot 4.3** (GL Compatibility renderer).

![Day](docs/screenshot_day.png)
![Night raid](docs/screenshot_night.png)

## Running

Open the folder in Godot 4.3+ and press **F5**, or from a terminal:

```sh
godot --path .
```

## How to play

| Key | Action |
| --- | --- |
| WASD / Arrows | Move |
| Space / J | Use the selected tool on the tile you face |
| E / K | Interact: harvest a ripe crop, sleep at the house door, use the shipping bin, buy seeds at the shop |
| 1–4 / Tab | Pick a tool: Hoe, Watering Can, Seeds, Sword |
| Q | Change seed type (Turnip, Potato, Corn) |

- **Farming:** till soil inside the fenced field, plant seeds, and water them every day. Watered crops grow one stage overnight.
- **Selling:** harvest ripe crops (they sparkle), drop them in the shipping bin, and get paid the next morning.
- **Days:** a day runs 6:00 to 24:00 (about 2 real minutes). Sleep at your door to end the day early; staying up past midnight makes you collapse.
- **Raids:** from day 2, thieves may come at 19:00. You get a warning at 16:00. They steal crops, and when there are none left they come for you. Three sword hits drive one off and earn a bounty. You can't sleep while they're on the farm. Get knocked out and you lose 20% of your gold.

| Crop | Seed | Sells for | Days to grow |
| --- | --- | --- | --- |
| Turnip | 20G | 60G | 3 |
| Potato | 35G | 110G | 5 |
| Corn | 60G | 220G | 8 |

## Project layout

```
scenes/main.tscn        entry scene
scripts/main.gd         world layout, clock, day/night, raids, buildings
scripts/game_state.gd   autoload "Game": calendar, gold, inventory, crop data
scripts/farm.gd         field grid: till / water / plant / harvest
scripts/player.gd       farmer movement, tools, sword
scripts/enemy.gd        hooded thief AI
scripts/hud.gd          on-screen status
assets/sprites/         sprites cut from the source sheets
art/source/             original art sheets
tools/slice_sprites.py  regenerates assets/sprites from art/source
tools/screenshot.tscn   renders a staged screenshot (needs a display)
tests/smoke_test.tscn   headless logic test
```

## Art pipeline

Sprites are cut out of the sheets in `art/source/` by `tools/slice_sprites.py`
(it needs Pillow, NumPy and SciPy). To add a sprite, add its bounding box on the
sheet and target height to `SPRITES` in that script, then run:

```sh
python3 tools/slice_sprites.py
```

## Tests

```sh
godot --headless --path . res://tests/smoke_test.tscn
```

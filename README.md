# Oakridge (working title)

A 16-bit-era-inspired top-down action-adventure RPG, built with
[Phaser 3](https://phaser.io/) and [Vite](https://vitejs.dev/).

This is early-stage, in-progress development. See "Current stage" below for
what's actually implemented.

## Running it

```sh
npm install
npm run dev
```

Then open the printed local URL (typically http://localhost:5173/).

## Controls

- Move: Arrow keys or WASD
- Attack: Space or J
- Interact / talk / advance dialogue: E or Enter

## Project structure

```
src/
  config/       Tunable constants (speeds, HP, colors, depths, ...)
  scenes/       Phaser scenes (Title, NameEntry, House, Oakridge, ...)
  entities/     Player, NPC, Enemy classes
  systems/      SaveManager, DialogueBox, HUD -- reusable, scene-agnostic
  data/maps/    Declarative map data (tile grid + object list) per location
```

All world art right now is placeholder shapes generated at runtime in
`BootScene` (see `_make*` methods there) -- no image assets to manage yet.
Swapping in real pixel art later means changing texture generation (or
loading images instead) in one place; nothing else references how a
texture with a given key is actually drawn.

## Current stage: first playable prototype

Implemented:
- Title screen, New Game / Continue, multi-slot save picker
- Player name entry, save data in `localStorage`
- Top-down 4-directional movement with collision
- A small Oakridge village map and the protagonist's house interior,
  connected by a working door transition
- Interaction system (signs, NPCs, doors) with a typewriter-style dialogue box
- A few placeholder NPCs
- Real-time sword attack, one placeholder enemy, HP/damage on both sides,
  a heart-based HUD

Not yet implemented (by design -- later stages): the actual opening story
beats, Carl's disappearance investigation, leaving Oakridge, dungeons,
puzzles, aging/time-skips, and real art/music. Dialogue and names you see
now are placeholders to prove out the systems, not final story content.

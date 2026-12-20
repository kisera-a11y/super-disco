import { buildGrid } from "./mapUtils.js";

// PLACEHOLDER LAYOUT: tile positions and building footprints are a rough
// first pass to get a walkable, collidable village on screen. Names,
// dialogue, and exact geography are all easy to move once real story/art
// direction is decided -- nothing downstream depends on these numbers.

export const WIDTH = 26;
export const HEIGHT = 20;

const grid = buildGrid(WIDTH, HEIGHT, ".");
grid.fillBorder("#");

// Forest entrance: gap in the north tree line, path corridor leading down
// into the village square.
grid.fillRect(12, 0, 13, 5, "=");

// Old road: gap in the west tree line, short corridor into the village.
grid.fillRect(0, 9, 5, 10, "=");

// River, with a bridge crossing so the farms stay reachable.
grid.fillRect(1, 14, 24, 15, "~");
grid.fillRect(12, 14, 13, 15, "b");

// Farmland plot south of the river, fenced on three sides.
grid.fillRect(2, 16, 10, 16, ":");
grid.fillRect(2, 17, 2, 18, ":");
grid.fillRect(10, 17, 10, 18, ":");
grid.fillRect(3, 17, 9, 18, "f");

// Village square.
grid.fillRect(10, 6, 15, 9, "=");

export const terrain = grid.toStrings();

export const legend = {
  ".": { texture: "tile-grass", blocking: false },
  "#": { texture: "tile-tree", blocking: true },
  "~": { texture: "tile-water", blocking: true },
  "=": { texture: "tile-path", blocking: false },
  b: { texture: "tile-bridge", blocking: false },
  ":": { texture: "tile-fence", blocking: true },
  f: { texture: "tile-farmland", blocking: false },
};

const t = (tx, ty) => ({ x: tx * 16 + 8, y: ty * 16 + 8 });

// Real building art (see public/art/buildings/exterior) renders at a
// uniform scale rather than stretched to a fixed footprint -- it's much
// taller than it is wide (roof rises above the collidable base, same as
// classic top-down RPGs). BUILDING_SCALE and every door/NPC/decor tile
// below were hand-fit around these sprites' actual scaled dimensions so
// nothing overlaps; see the asset-integration work for how the numbers
// were derived. Treat exact building placement as a placeholder arrangement
// -- easy to move once real village geography is decided.
const BUILDING_SCALE = 0.24;

export const objects = [
  {
    type: "building",
    texture: "building-blue_cottage",
    scale: BUILDING_SCALE,
    label: "Your House",
    x: 2 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(3, 5),
    target: "House",
    spawnKey: "door",
  },

  {
    type: "building",
    texture: "building-red_cottage",
    scale: BUILDING_SCALE,
    label: "Carl's House",
    x: 7 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(8, 5),
    text: ["You knock on Carl's door.", "No one answers."],
  },

  {
    type: "building",
    texture: "building-shop",
    scale: BUILDING_SCALE,
    label: "Shop",
    x: 16 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(17, 5),
    text: ["The shop is closed for now."],
  },

  {
    type: "building",
    texture: "building-church",
    scale: BUILDING_SCALE,
    label: "Healer's House",
    x: 21 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(21, 6),
    text: ["The healer's door is shut."],
  },

  {
    type: "building",
    texture: "building-inn",
    scale: BUILDING_SCALE,
    label: "Tavern",
    x: 16 * 16,
    y: 9 * 16,
  },
  {
    type: "door",
    ...t(17, 13),
    text: ["It's quiet inside the tavern at this hour."],
  },

  // New flavor buildings (not in the original brief, added to put the
  // leftover building art to use) -- locked, text-only doors like Shop/
  // Healer's/Tavern above. No story significance yet.
  {
    type: "building",
    texture: "building-forge",
    scale: BUILDING_SCALE,
    label: "Blacksmith",
    x: 11 * 16,
    y: 9 * 16,
  },
  {
    type: "door",
    ...t(12, 13),
    text: ["The forge sits cold for now.", "(Not open yet.)"],
  },

  {
    type: "building",
    texture: "building-windmill",
    scale: BUILDING_SCALE,
    label: "Windmill",
    x: 6 * 16,
    y: 7 * 16,
  },
  {
    type: "door",
    ...t(7, 12),
    text: ["The windmill creaks quietly in the breeze."],
  },

  {
    type: "building",
    texture: "building-stable_red",
    scale: BUILDING_SCALE,
    label: "Stable",
    x: 21 * 16,
    y: 9 * 16,
  },
  {
    type: "door",
    ...t(22, 13),
    text: ["The stable is empty at the moment."],
  },

  {
    type: "sign",
    ...t(12, 7),
    text: ["A notice pinned to the board:", "\"Spring planting begins next week.\""],
  },
  {
    type: "sign",
    ...t(5, 11),
    text: ["A straw practice dummy, worn from years of training swings."],
  },
  {
    type: "sign",
    ...t(12, 1),
    text: ["The path leads toward the old forest road.", "(Not open yet.)"],
  },
  {
    type: "sign",
    ...t(1, 9),
    text: ["The old road leading out of Oakridge.", "(Not open yet.)"],
  },

  {
    type: "npc",
    ...t(13, 8),
    texture: "npc-friendly",
    name: "Villager",
    dialogue: ["Lovely day in Oakridge, isn't it?", "Still, it's too quiet without Carl around."],
  },
  {
    type: "npc",
    ...t(9, 7),
    texture: "npc-alt",
    name: "Neighbor",
    dialogue: ["Carl's place has been quiet since he went missing.", "I hope he's alright."],
  },
  {
    type: "npc",
    ...t(17, 6),
    texture: "npc-elder",
    name: "Shopkeeper",
    dialogue: ["Welcome to Oakridge.", "(The shop itself isn't open for business yet.)"],
  },

  {
    type: "enemySpawn",
    ...t(13, 3),
  },

  // World decor, cut from the same reference sheet (public/art/nature,
  // public/art/props). Scattered as flavor/obstacles, not tied to any
  // story beat.
  { type: "decor", texture: "nature-tree_pine_dark", scale: 0.28, blocking: true, ...t(1, 6) },
  { type: "decor", texture: "nature-tree_yellow_autumn", scale: 0.28, blocking: true, ...t(10, 2) },
  { type: "decor", texture: "nature-tree_pink_blossom", scale: 0.28, blocking: true, ...t(24, 3) },
  { type: "decor", texture: "nature-bush_round_small", scale: 0.3, blocking: true, ...t(9, 6) },
  { type: "decor", texture: "prop-well", scale: 0.5, blocking: true, ...t(11, 7) },
  { type: "decor", texture: "prop-lamppost", scale: 0.6, blocking: true, ...t(10, 6) },
  { type: "decor", texture: "prop-lamppost", scale: 0.6, blocking: true, ...t(14, 6) },
  { type: "decor", texture: "prop-crate", scale: 0.5, blocking: true, ...t(15, 4) },
  { type: "decor", texture: "prop-barrel", scale: 0.5, blocking: true, ...t(19, 4) },
];

export const spawns = {
  fromHouse: t(3, 6),
};

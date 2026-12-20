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

// Real building art (see public/art/buildings/exterior) is scaled per
// building so every building shares the same ~70px HEIGHT rather than the
// same raw scale factor -- the source art ranges from roughly-square
// cottages to a tall church spire and a wide forge, and normalizing height
// instead of a flat multiplier keeps the row read as one consistent set
// instead of a few buildings towering over the rest. Width (and so the
// footprint/collision box) follows from each sprite's own aspect ratio.
// Every door/NPC/decor tile below was hand-fit around these exact scaled
// footprints so nothing overlaps -- treat exact placement as a placeholder
// arrangement, easy to move once real village geography is decided.
export const objects = [
  {
    type: "building",
    texture: "building-blue_cottage",
    scale: 0.3448,
    label: "Your House",
    x: 2 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(3, 6),
    target: "House",
    spawnKey: "door",
  },

  {
    type: "building",
    texture: "building-red_cottage",
    scale: 0.3382,
    label: "Carl's House",
    x: 8 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(9, 6),
    text: ["You knock on Carl's door.", "No one answers."],
  },

  {
    type: "building",
    texture: "building-shop",
    scale: 0.3302,
    label: "Shop",
    x: 16 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(17, 6),
    text: ["The shop is closed for now."],
  },

  {
    type: "building",
    texture: "building-church",
    scale: 0.2555,
    label: "Healer's House",
    x: 22 * 16,
    y: 1 * 16,
  },
  {
    type: "door",
    ...t(23, 6),
    text: ["The healer's door is shut."],
  },

  // New flavor buildings (not in the original brief, added to put the
  // leftover building art to use) -- locked, text-only doors like Shop/
  // Healer's above. No story significance yet.
  {
    type: "building",
    texture: "building-forge",
    scale: 0.2767,
    label: "Blacksmith",
    x: 5 * 16,
    y: 7 * 16,
  },
  {
    type: "door",
    ...t(6, 12),
    text: ["The forge sits cold for now.", "(Not open yet.)"],
  },

  {
    type: "building",
    texture: "building-inn",
    scale: 0.2857,
    label: "Tavern",
    x: 15 * 16,
    y: 7 * 16,
  },
  {
    type: "door",
    ...t(16, 12),
    text: ["It's quiet inside the tavern at this hour."],
  },

  {
    type: "building",
    texture: "building-stable_red",
    scale: 0.3286,
    label: "Stable",
    x: 18 * 16,
    y: 7 * 16,
  },
  {
    type: "door",
    ...t(19, 12),
    text: ["The stable is empty at the moment."],
  },

  {
    type: "building",
    texture: "building-windmill",
    scale: 0.2583,
    label: "Windmill",
    x: 22 * 16,
    y: 7 * 16,
  },
  {
    type: "door",
    ...t(23, 12),
    text: ["The windmill creaks quietly in the breeze."],
  },

  {
    type: "sign",
    ...t(12, 7),
    text: ["A notice pinned to the board:", "\"Spring planting begins next week.\""],
  },
  {
    type: "sign",
    ...t(10, 12),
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
    ...t(18, 6),
    texture: "npc-elder",
    name: "Shopkeeper",
    dialogue: ["Welcome to Oakridge.", "(The shop itself isn't open for business yet.)"],
  },

  {
    type: "enemySpawn",
    ...t(13, 3),
  },

  // World decor, cut from the same reference sheet (public/art/nature,
  // public/art/props). Denser and more tile-grid-regular than the first
  // pass, scattered to fill the open yards between buildings rather than
  // just a few isolated accents -- flavor/obstacles, not tied to any story
  // beat.
  { type: "decor", texture: "nature-tree_pine_dark", scale: 0.28, blocking: true, ...t(1, 2) },
  { type: "decor", texture: "nature-tree_pine_dark", scale: 0.28, blocking: true, ...t(1, 7) },
  { type: "decor", texture: "nature-tree_pine_dark", scale: 0.28, blocking: true, ...t(1, 12) },
  { type: "decor", texture: "nature-bush_round_small", scale: 0.3, blocking: true, ...t(6, 2) },
  { type: "decor", texture: "nature-tree_yellow_autumn", scale: 0.28, blocking: true, ...t(11, 2) },
  { type: "decor", texture: "nature-tree_pink_blossom", scale: 0.28, blocking: true, ...t(14, 2) },
  { type: "decor", texture: "nature-bush_round_small", scale: 0.3, blocking: true, ...t(14, 4) },
  { type: "decor", texture: "nature-tree_pink_blossom", scale: 0.28, blocking: true, ...t(21, 3) },
  { type: "decor", texture: "nature-bush_round_small", scale: 0.3, blocking: true, ...t(9, 8) },
  { type: "decor", texture: "nature-bush_round_small", scale: 0.3, blocking: true, ...t(9, 9) },
  { type: "decor", texture: "nature-bush_round_small", scale: 0.3, blocking: true, ...t(9, 12) },
  { type: "decor", texture: "nature-tree_yellow_autumn", scale: 0.28, blocking: true, ...t(13, 10) },
  { type: "decor", texture: "nature-tree_pine_dark", scale: 0.28, blocking: true, ...t(24, 13) },
  { type: "decor", texture: "prop-well", scale: 0.5, blocking: true, ...t(11, 7) },
  { type: "decor", texture: "prop-lamppost", scale: 0.6, blocking: true, ...t(10, 6) },
  { type: "decor", texture: "prop-lamppost", scale: 0.6, blocking: true, ...t(14, 6) },
  { type: "decor", texture: "prop-crate", scale: 0.5, blocking: true, ...t(15, 4) },
  { type: "decor", texture: "prop-barrel", scale: 0.5, blocking: true, ...t(20, 4) },
];

export const spawns = {
  fromHouse: t(3, 7),
};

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

export const objects = [
  {
    type: "building",
    label: "Your House",
    x: 3 * 16,
    y: 3 * 16,
    w: 4 * 16,
    h: 2 * 16,
  },
  {
    type: "door",
    ...t(4, 5),
    target: "House",
    spawnKey: "door",
  },

  {
    type: "building",
    label: "Carl's House",
    x: 8 * 16,
    y: 3 * 16,
    w: 4 * 16,
    h: 2 * 16,
  },
  {
    type: "door",
    ...t(9, 5),
    text: ["You knock on Carl's door.", "No one answers."],
  },

  {
    type: "building",
    label: "Shop",
    x: 16 * 16,
    y: 3 * 16,
    w: 4 * 16,
    h: 2 * 16,
  },
  {
    type: "door",
    ...t(17, 5),
    text: ["The shop is closed for now."],
  },

  {
    type: "building",
    label: "Healer's House",
    x: 19 * 16,
    y: 7 * 16,
    w: 4 * 16,
    h: 2 * 16,
  },
  {
    type: "door",
    ...t(20, 9),
    text: ["The healer's door is shut."],
  },

  {
    type: "building",
    label: "Tavern",
    x: 14 * 16,
    y: 10 * 16,
    w: 4 * 16,
    h: 2 * 16,
  },
  {
    type: "door",
    ...t(15, 12),
    text: ["It's quiet inside the tavern at this hour."],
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
];

export const spawns = {
  fromHouse: t(4, 6),
};

import { buildGrid } from "./mapUtils.js";

// PLACEHOLDER LAYOUT for the protagonist's house interior. Small, single
// room -- enough to prove out interior scenes, object interaction, and the
// exit-back-to-Oakridge transition.

export const WIDTH = 12;
export const HEIGHT = 9;

const grid = buildGrid(WIDTH, HEIGHT, ".");
grid.fillBorder("#");
grid.set(6, 8, "."); // door gap in the south wall

export const terrain = grid.toStrings();

export const legend = {
  ".": { texture: "tile-floor-wood", blocking: false },
  "#": { texture: "tile-wall-interior", blocking: true },
};

const t = (tx, ty) => ({ x: tx * 16 + 8, y: ty * 16 + 8 });

export const objects = [
  { type: "decor", texture: "obj-bed", x: 1 * 16 + 16, y: 2 * 16 + 8 },
  { type: "decor", texture: "obj-table", x: 8 * 16 + 4, y: 5 * 16 + 8 },
  { type: "decor", texture: "obj-window", x: 8 * 16 + 8, y: 8 },

  {
    type: "sign",
    ...t(1, 2),
    text: ["Your bed. It's still unmade from this morning."],
  },
  {
    type: "sign",
    ...t(8, 5),
    text: ["A small writing desk.", "A half-finished letter to no one in particular sits on top."],
  },

  {
    type: "door",
    ...t(6, 8),
    target: "Oakridge",
    spawnKey: "fromHouse",
  },
];

export const spawns = {
  bedroom: t(3, 3),
  door: t(6, 6),
};

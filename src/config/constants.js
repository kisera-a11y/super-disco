// Core game constants. Keep tuning values here so scenes/entities stay declarative.

export const TILE_SIZE = 16;

// Internal render resolution, styled after 4:3 16-bit era consoles.
// Phaser scales this up to fill the window (see main.js Scale config).
export const GAME_WIDTH = 256;
export const GAME_HEIGHT = 224;

export const DEPTHS = {
  GROUND: 0,
  GROUND_DECOR: 5,
  OBJECTS: 10,
  ENEMY: 15,
  PLAYER: 20,
  EFFECTS: 25,
  DIALOGUE: 100,
  HUD: 110,
};

// Placeholder palette. Swap these (and the shapes in BootScene) for real
// pixel art later -- nothing outside BootScene depends on how a texture
// with a given key is actually drawn.
export const COLORS = {
  grass: 0x4a934a,
  grassDark: 0x3f7f3f,
  path: 0xc2a878,
  water: 0x3a6fd8,
  waterDark: 0x2f5bb0,
  tree: 0x1f4d2b,
  treeTrunk: 0x6b4226,
  fence: 0xb08d57,
  farmland: 0x8a6642,
  farmlandRow: 0x6f4f30,
  floorWood: 0xa9784f,
  floorWoodDark: 0x93643d,
  wallInterior: 0x5b3a29,
  building: 0x8b5a3c,
  buildingRoof: 0xa3432f,
  buildingDoor: 0x4a2f1c,
  player: 0x5cc9f5,
  npcFriendly: 0xe8c15a,
  npcAlt: 0xd97a9c,
  npcElder: 0x9b8fd1,
  enemy: 0xc0392b,
  slash: 0xf5f0a3,
  signWood: 0x8b5a3c,
  bed: 0xb04a4a,
  table: 0x7a4a2a,
  window: 0xbfe3f2,
};

export const SAVE_STORAGE_KEY = "oakridge_saves_v1";
export const SAVE_SLOT_COUNT = 3;

export const PLAYER_START_AGE = 16;
export const PLAYER_MAX_HP = 6;
export const PLAYER_SPEED = 70;
export const PLAYER_INVULN_MS = 800;

export const SWORD_DAMAGE = 1;
export const SWORD_ACTIVE_MS = 140;
export const SWORD_COOLDOWN_MS = 260;
export const SWORD_REACH = 12;

export const ENEMY_MAX_HP = 3;
export const ENEMY_SPEED = 24;
export const ENEMY_CONTACT_DAMAGE = 1;
export const ENEMY_AGGRO_RADIUS = 64;

export const FACING = {
  DOWN: "down",
  UP: "up",
  LEFT: "left",
  RIGHT: "right",
};

// Dialogue/HUD character portraits. Cropped from a concept art reference
// sheet (see public/art/reference) -- bust art only for now, no in-world
// walking sprites yet (the source has no transparency to cut them out
// cleanly). Texture key -> file path under public/, loaded in BootScene.
export const PORTRAITS = {
  protagonist: "/art/portraits/protagonist.png",
  lila: "/art/portraits/lila.png",
  "mentor-ardan": "/art/portraits/mentor-ardan.png",
  tessa: "/art/portraits/tessa.png",
  ronan: "/art/portraits/ronan.png",
  shade: "/art/portraits/shade.png",
};

// Building exteriors, cut from a town-asset reference sheet (see
// public/art/reference). Texture key -> `building-<name>`, loaded in
// BootScene. Interiors for the same buildings are also on disk
// (public/art/buildings/interior) but not wired into a scene yet -- only
// the protagonist's house has a real interior scene so far.
export const BUILDINGS = {
  blue_cottage: "/art/buildings/exterior/blue_cottage.png",
  red_cottage: "/art/buildings/exterior/red_cottage.png",
  shop: "/art/buildings/exterior/shop.png",
  church: "/art/buildings/exterior/church.png",
  inn: "/art/buildings/exterior/inn.png",
  forge: "/art/buildings/exterior/forge.png",
  windmill: "/art/buildings/exterior/windmill.png",
  stable_red: "/art/buildings/exterior/stable_red.png",
};

// Scattered world decor cut from the same reference sheet. Texture key ->
// `nature-<name>` / `prop-<name>`, loaded in BootScene.
export const NATURE = {
  tree_pine_dark: "/art/nature/tree_pine_dark.png",
  tree_pink_blossom: "/art/nature/tree_pink_blossom.png",
  tree_yellow_autumn: "/art/nature/tree_yellow_autumn.png",
  bush_round_small: "/art/nature/bush_round_small.png",
};

export const PROPS = {
  crate: "/art/props/crate.png",
  barrel: "/art/props/barrel.png",
  lamppost: "/art/props/lamppost.png",
  well: "/art/props/well.png",
  fence_wood: "/art/props/fence_wood.png",
};

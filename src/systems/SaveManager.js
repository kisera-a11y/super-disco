import { SAVE_STORAGE_KEY, SAVE_SLOT_COUNT, PLAYER_START_AGE } from "../config/constants.js";

// Thin wrapper around localStorage. Save data shape is intentionally small
// right now -- it will grow (inventory, quest flags, world state) as later
// stages add systems, but every field here is already load-bearing.
function readAllSaves() {
  try {
    const raw = localStorage.getItem(SAVE_STORAGE_KEY);
    if (!raw) return {};
    return JSON.parse(raw);
  } catch (err) {
    console.warn("Save data was corrupt, resetting.", err);
    return {};
  }
}

function writeAllSaves(saves) {
  localStorage.setItem(SAVE_STORAGE_KEY, JSON.stringify(saves));
}

export const SaveManager = {
  getSlotCount() {
    return SAVE_SLOT_COUNT;
  },

  getAllSlots() {
    const saves = readAllSaves();
    const slots = [];
    for (let i = 0; i < SAVE_SLOT_COUNT; i++) {
      slots.push(saves[i] ?? null);
    }
    return slots;
  },

  getSave(slot) {
    const saves = readAllSaves();
    return saves[slot] ?? null;
  },

  createSave(slot, playerName) {
    const saves = readAllSaves();
    const data = {
      slot,
      playerName,
      playerAge: PLAYER_START_AGE,
      location: "House",
      spawnPoint: "bedroom",
      createdAt: Date.now(),
      updatedAt: Date.now(),
      flags: {},
    };
    saves[slot] = data;
    writeAllSaves(saves);
    return data;
  },

  updateSave(slot, partialData) {
    const saves = readAllSaves();
    const existing = saves[slot];
    if (!existing) {
      throw new Error(`No save exists in slot ${slot} to update.`);
    }
    saves[slot] = {
      ...existing,
      ...partialData,
      updatedAt: Date.now(),
    };
    writeAllSaves(saves);
    return saves[slot];
  },

  deleteSave(slot) {
    const saves = readAllSaves();
    delete saves[slot];
    writeAllSaves(saves);
  },
};

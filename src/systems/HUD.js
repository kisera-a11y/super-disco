import { DEPTHS } from "../config/constants.js";

const HEART_FULL = "♥";
const HEART_EMPTY = "♡";

/**
 * Simple heart-based HP readout in the top-left corner.
 * One heart = 2 HP (full/half/empty), Zelda-style.
 */
export class HUD {
  constructor(scene, maxHp) {
    this.scene = scene;
    this.maxHp = maxHp;
    this.heartCount = Math.ceil(maxHp / 2);

    this.backdrop = scene.add
      .rectangle(0, 0, 90, 32, 0x0a0a10, 0.55)
      .setOrigin(0, 0)
      .setScrollFactor(0)
      .setDepth(DEPTHS.HUD - 1);

    this.text = scene.add
      .text(6, 6, "", {
        fontFamily: "Courier New, monospace",
        fontSize: "14px",
        color: "#ff5a5a",
      })
      .setScrollFactor(0)
      .setDepth(DEPTHS.HUD);

    this.nameText = scene.add
      .text(6, 20, "", {
        fontFamily: "Courier New, monospace",
        fontSize: "8px",
        color: "#f5f5f5",
      })
      .setScrollFactor(0)
      .setDepth(DEPTHS.HUD);
  }

  setPlayerName(name) {
    this.nameText.setText(name ?? "");
  }

  setHp(hp) {
    let display = "";
    let remaining = hp;
    for (let i = 0; i < this.heartCount; i++) {
      if (remaining >= 2) {
        display += HEART_FULL;
      } else if (remaining === 1) {
        display += HEART_FULL; // no half-heart glyph in this placeholder set
      } else {
        display += HEART_EMPTY;
      }
      remaining -= 2;
    }
    this.text.setText(display);
  }
}

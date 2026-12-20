import { DEPTHS } from "../config/constants.js";

const HEART_FULL = "♥";
const HEART_EMPTY = "♡";
const PORTRAIT_SIZE = 28;

/**
 * Top-left HUD: a small portrait thumbnail, heart-based HP readout (one
 * heart = 2 HP, Zelda-style), and the player's chosen name.
 */
export class HUD {
  constructor(scene, maxHp) {
    this.scene = scene;
    this.maxHp = maxHp;
    this.heartCount = Math.ceil(maxHp / 2);

    const hasPortrait = scene.textures.exists("portrait-protagonist");
    const textX = hasPortrait ? 6 + PORTRAIT_SIZE + 6 : 6;

    this.backdrop = scene.add
      .rectangle(0, 0, textX + 84, 32, 0x0a0a10, 0.55)
      .setOrigin(0, 0)
      .setScrollFactor(0)
      .setDepth(DEPTHS.HUD - 1);

    if (hasPortrait) {
      const portrait = scene.add
        .image(6, 4, "portrait-protagonist")
        .setOrigin(0, 0)
        .setScrollFactor(0)
        .setDepth(DEPTHS.HUD);
      const scale = PORTRAIT_SIZE / Math.max(portrait.width, portrait.height);
      portrait.setScale(scale);
    }

    this.text = scene.add
      .text(textX, 4, "", {
        fontFamily: "Courier New, monospace",
        fontSize: "14px",
        color: "#ff5a5a",
      })
      .setScrollFactor(0)
      .setDepth(DEPTHS.HUD);

    this.nameText = scene.add
      .text(textX, 20, "", {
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

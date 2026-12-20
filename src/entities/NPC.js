import Phaser from "phaser";
import { DEPTHS } from "../config/constants.js";

/**
 * A stationary, talkable villager. Dialogue is just an array of lines for
 * now -- branching conversation, quest flags, etc. can layer on top of
 * `dialogue` later without changing how scenes spawn NPCs.
 */
export class NPC extends Phaser.Physics.Arcade.Sprite {
  constructor(scene, x, y, { texture = "npc-friendly", name, dialogue, portrait }) {
    super(scene, x, y, texture);
    scene.add.existing(this);
    scene.physics.add.existing(this);

    this.name = name ?? "Villager";
    this.dialogue = dialogue ?? ["..."];
    this.portrait = portrait ?? null;

    this.setDepth(DEPTHS.OBJECTS);
    this.body.setImmovable(true);
    this.body.setCircle(6, 1, 2);
  }

  getDialogueLines() {
    return this.dialogue;
  }
}

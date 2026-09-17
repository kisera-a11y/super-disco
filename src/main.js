import Phaser from "phaser";
import { GAME_WIDTH, GAME_HEIGHT } from "./config/constants.js";
import { BootScene } from "./scenes/BootScene.js";
import { TitleScene } from "./scenes/TitleScene.js";
import { NameEntryScene } from "./scenes/NameEntryScene.js";
import { HouseScene } from "./scenes/HouseScene.js";
import { OakridgeScene } from "./scenes/OakridgeScene.js";

const game = new Phaser.Game({
  type: Phaser.AUTO,
  parent: "game-container",
  pixelArt: true,
  width: GAME_WIDTH,
  height: GAME_HEIGHT,
  backgroundColor: "#14141c",
  scale: {
    mode: Phaser.Scale.FIT,
    autoCenter: Phaser.Scale.CENTER_BOTH,
  },
  physics: {
    default: "arcade",
    arcade: {
      debug: false,
    },
  },
  scene: [BootScene, TitleScene, NameEntryScene, HouseScene, OakridgeScene],
});

// Handy for debugging from the browser console during development.
window.__game = game;

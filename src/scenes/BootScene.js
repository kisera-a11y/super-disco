import Phaser from "phaser";
import { TILE_SIZE, COLORS, PORTRAITS, BUILDINGS, NATURE, PROPS } from "../config/constants.js";

/**
 * Generates every placeholder world texture from vector shapes -- no image
 * assets needed for those yet. Every texture key there is the seam where
 * real pixel art gets swapped in later: replace the
 * `this.textures.generate...` call with `this.load.image(key, path)` in
 * preload() and nothing else in the game needs to change.
 *
 * Portraits, building exteriors, and nature/prop decor are real art assets:
 * loaded as actual images here, keyed as `portrait-<name>`, `building-<name>`,
 * `nature-<name>`, `prop-<name>` (see constants.js for the path tables).
 * Ground tiles (grass/path/water/etc) stay procedural for now.
 */
export class BootScene extends Phaser.Scene {
  constructor() {
    super("Boot");
  }

  preload() {
    for (const [name, path] of Object.entries(PORTRAITS)) {
      this.load.image(`portrait-${name}`, path);
    }
    for (const [name, path] of Object.entries(BUILDINGS)) {
      this.load.image(`building-${name}`, path);
    }
    for (const [name, path] of Object.entries(NATURE)) {
      this.load.image(`nature-${name}`, path);
    }
    for (const [name, path] of Object.entries(PROPS)) {
      this.load.image(`prop-${name}`, path);
    }
  }

  create() {
    this._makeTerrainTiles();
    this._makeBuildingBits();
    this._makeInteriorTiles();
    this._makeCharacterSprites();
    this._makeEffectSprites();
    this._makeUiBits();

    this.scene.start("Title");
  }

  _tileTexture(key, drawFn) {
    const g = this.add.graphics();
    drawFn(g);
    g.generateTexture(key, TILE_SIZE, TILE_SIZE);
    g.destroy();
  }

  _makeTerrainTiles() {
    this._tileTexture("tile-grass", (g) => {
      g.fillStyle(COLORS.grass, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(COLORS.grassDark, 0.5);
      g.fillRect(2, 3, 2, 2);
      g.fillRect(10, 9, 2, 2);
      g.fillRect(6, 12, 2, 2);
    });

    this._tileTexture("tile-path", (g) => {
      g.fillStyle(COLORS.path, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(0x000000, 0.06);
      g.fillRect(0, 0, TILE_SIZE, 1);
      g.fillRect(0, 0, 1, TILE_SIZE);
    });

    this._tileTexture("tile-water", (g) => {
      g.fillStyle(COLORS.water, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(COLORS.waterDark, 0.6);
      g.fillRect(0, 6, TILE_SIZE, 2);
      g.fillRect(0, 12, TILE_SIZE, 1);
    });

    this._tileTexture("tile-bridge", (g) => {
      g.fillStyle(COLORS.treeTrunk, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(0x000000, 0.25);
      for (let x = 0; x < TILE_SIZE; x += 4) {
        g.fillRect(x, 0, 1, TILE_SIZE);
      }
    });

    this._tileTexture("tile-tree", (g) => {
      g.fillStyle(COLORS.grass, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(COLORS.treeTrunk, 1);
      g.fillRect(6, 11, 4, 5);
      g.fillStyle(COLORS.tree, 1);
      g.fillCircle(8, 7, 8);
    });

    this._tileTexture("tile-fence", (g) => {
      g.fillStyle(COLORS.grass, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(COLORS.fence, 1);
      g.fillRect(2, 2, 3, 12);
      g.fillRect(11, 2, 3, 12);
      g.fillRect(0, 6, TILE_SIZE, 3);
    });

    this._tileTexture("tile-farmland", (g) => {
      g.fillStyle(COLORS.farmland, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(COLORS.farmlandRow, 1);
      g.fillRect(0, 3, TILE_SIZE, 2);
      g.fillRect(0, 9, TILE_SIZE, 2);
    });
  }

  _makeBuildingBits() {
    const g = this.add.graphics();
    g.fillStyle(COLORS.building, 1);
    g.fillRect(0, 0, 32, 32);
    g.fillStyle(COLORS.buildingRoof, 1);
    g.fillRect(0, 0, 32, 8);
    g.lineStyle(1, 0x000000, 0.25);
    g.strokeRect(0, 0, 32, 32);
    g.generateTexture("building-block", 32, 32);
    g.destroy();

    this._tileTexture("building-door", (g2) => {
      g2.fillStyle(COLORS.buildingDoor, 1);
      g2.fillRect(3, 0, TILE_SIZE - 6, TILE_SIZE);
      g2.fillStyle(0xf5d76e, 1);
      g2.fillCircle(TILE_SIZE - 6, TILE_SIZE / 2, 1);
    });

    const sign = this.add.graphics();
    sign.fillStyle(COLORS.signWood, 1);
    sign.fillRect(4, 0, 8, 8);
    sign.fillRect(6, 8, 4, 6);
    sign.generateTexture("sign-post", 16, 16);
    sign.destroy();
  }

  _makeInteriorTiles() {
    this._tileTexture("tile-floor-wood", (g) => {
      g.fillStyle(COLORS.floorWood, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(COLORS.floorWoodDark, 0.5);
      g.fillRect(0, 5, TILE_SIZE, 1);
      g.fillRect(0, 11, TILE_SIZE, 1);
    });

    this._tileTexture("tile-wall-interior", (g) => {
      g.fillStyle(COLORS.wallInterior, 1);
      g.fillRect(0, 0, TILE_SIZE, TILE_SIZE);
      g.fillStyle(0x000000, 0.15);
      g.fillRect(0, TILE_SIZE - 2, TILE_SIZE, 2);
    });

    const bed = this.add.graphics();
    bed.fillStyle(0x7a4a2a, 1);
    bed.fillRect(0, 0, 32, 16);
    bed.fillStyle(COLORS.bed, 1);
    bed.fillRect(2, 6, 28, 10);
    bed.fillStyle(0xf5f0e6, 1);
    bed.fillRect(2, 0, 10, 8);
    bed.generateTexture("obj-bed", 32, 16);
    bed.destroy();

    const table = this.add.graphics();
    table.fillStyle(COLORS.table, 1);
    table.fillRect(0, 0, 24, 16);
    table.fillStyle(0x000000, 0.15);
    table.fillRect(0, 0, 24, 3);
    table.generateTexture("obj-table", 24, 16);
    table.destroy();

    const window_ = this.add.graphics();
    window_.fillStyle(0x4a2f1c, 1);
    window_.fillRect(0, 0, 16, 16);
    window_.fillStyle(COLORS.window, 1);
    window_.fillRect(2, 2, 12, 12);
    window_.lineStyle(1, 0x4a2f1c, 1);
    window_.lineBetween(8, 2, 8, 14);
    window_.lineBetween(2, 8, 14, 8);
    window_.generateTexture("obj-window", 16, 16);
    window_.destroy();
  }

  _makeCharacterSprites() {
    // Body + a small triangular "nose" baked pointing up; entities rotate
    // the sprite to face the current movement direction.
    const player = this.add.graphics();
    player.fillStyle(COLORS.player, 1);
    player.fillCircle(7, 7, 7);
    player.fillStyle(0x1c3d4a, 1);
    player.fillTriangle(7, 0, 3, 6, 11, 6);
    player.generateTexture("player", 14, 14);
    player.destroy();

    const makeNpc = (key, color) => {
      const g = this.add.graphics();
      g.fillStyle(color, 1);
      g.fillCircle(7, 7, 7);
      g.fillStyle(0x000000, 0.35);
      g.fillTriangle(7, 0, 3, 6, 11, 6);
      g.generateTexture(key, 14, 14);
      g.destroy();
    };
    makeNpc("npc-friendly", COLORS.npcFriendly);
    makeNpc("npc-alt", COLORS.npcAlt);
    makeNpc("npc-elder", COLORS.npcElder);

    const enemy = this.add.graphics();
    enemy.fillStyle(COLORS.enemy, 1);
    enemy.fillEllipse(7, 8, 13, 11);
    enemy.fillStyle(0x000000, 0.5);
    enemy.fillCircle(4, 6, 1);
    enemy.fillCircle(10, 6, 1);
    enemy.generateTexture("enemy-slime", 14, 14);
    enemy.destroy();
  }

  _makeEffectSprites() {
    const slash = this.add.graphics();
    slash.fillStyle(COLORS.slash, 0.85);
    slash.slice(10, 10, 10, Phaser.Math.DegToRad(-60), Phaser.Math.DegToRad(60), false);
    slash.fillPath();
    slash.generateTexture("sword-slash", 20, 20);
    slash.destroy();
  }

  _makeUiBits() {
    const cursor = this.add.graphics();
    cursor.fillStyle(0xf5f5f5, 1);
    cursor.fillTriangle(0, 0, 10, 5, 0, 10);
    cursor.generateTexture("ui-cursor", 10, 10);
    cursor.destroy();
  }
}

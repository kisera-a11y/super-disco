import Phaser from "phaser";
import { TILE_SIZE, DEPTHS, SWORD_DAMAGE } from "../config/constants.js";
import { Player } from "../entities/Player.js";
import { NPC } from "../entities/NPC.js";
import { Enemy } from "../entities/Enemy.js";
import { DialogueBox } from "../systems/DialogueBox.js";
import { HUD } from "../systems/HUD.js";
import { SaveManager } from "../systems/SaveManager.js";

const INTERACT_RADIUS = 20;

/**
 * Shared plumbing for any walkable, top-down map: renders a tile grid from
 * map-data modules (see src/data/maps), spawns declared objects (buildings,
 * doors, signs, NPCs, enemies), and wires up movement collision, the
 * dialogue box, HUD, interaction key, and sword-vs-enemy hits.
 *
 * Concrete scenes (OakridgeScene, HouseScene) just point this at a map
 * module and a spawn table -- see those files for the thin subclass shape.
 */
export class BaseGameScene extends Phaser.Scene {
  constructor(key, { mapModule, hasEnemies = false, defaultSpawnKey }) {
    super(key);
    this.mapModule = mapModule;
    this.hasEnemies = hasEnemies;
    this.defaultSpawnKey = defaultSpawnKey;
  }

  init(data) {
    this.sceneData = data ?? {};
  }

  create() {
    const { WIDTH, HEIGHT, terrain, legend, objects, spawns } = this.mapModule;
    const worldW = WIDTH * TILE_SIZE;
    const worldH = HEIGHT * TILE_SIZE;

    this.physics.world.setBounds(0, 0, worldW, worldH);
    this.cameras.main.setBounds(0, 0, worldW, worldH);
    this.cameras.main.setRoundPixels(true);

    this.solidGroup = this.physics.add.staticGroup();
    this.npcGroup = this.physics.add.group();
    this.interactables = [];
    this.enemyGroup = this.hasEnemies ? this.physics.add.group() : null;
    this.attackHitboxGroup = this.hasEnemies ? this.physics.add.group() : null;
    this._transitioning = false;

    this._buildTerrain(terrain, legend);
    this._buildObjects(objects);

    const saveSlot = this.registry.get("saveSlot");
    const save = SaveManager.getSave(saveSlot);
    const spawnKey = this.sceneData.spawnKey ?? this.defaultSpawnKey;
    const spawn = spawns[spawnKey] ?? Object.values(spawns)[0];
    this.spawnPoint = spawn;

    this.player = new Player(this, spawn.x, spawn.y, {
      name: save?.playerName,
      hp: this.registry.get("playerHp"),
    });
    this.physics.add.collider(this.player, this.solidGroup);
    this.physics.add.collider(this.player, this.npcGroup);
    this.cameras.main.startFollow(this.player, true, 0.15, 0.15);

    this.dialogueBox = new DialogueBox(this);
    this.hud = new HUD(this, this.player.maxHp);
    this.hud.setPlayerName(save?.playerName);
    this.hud.setHp(this.player.hp);

    this.player.onDamaged = (hp) => {
      this.registry.set("playerHp", hp);
      this.hud.setHp(hp);
    };
    this.player.onDeath = () => this._onPlayerDeath();

    if (this.hasEnemies) {
      this.physics.add.collider(this.enemyGroup, this.solidGroup);
      this.physics.add.collider(this.player, this.enemyGroup, undefined, (player, enemy) =>
        !enemy.isDead,
      );
      this.physics.add.overlap(this.player, this.enemyGroup, (player, enemy) => {
        if (!enemy.isDead) player.damage(enemy.contactDamage);
      });
      this.physics.add.overlap(this.attackHitboxGroup, this.enemyGroup, (slash, enemy) => {
        if (enemy.isDead || slash.hitEnemies.has(enemy)) return;
        slash.hitEnemies.add(enemy);
        enemy.takeDamage(SWORD_DAMAGE);
      });
      this.player.onAttackStart = (slash) => this.attackHitboxGroup.add(slash);
    }

    this.interactKey = this.input.keyboard.addKey(Phaser.Input.Keyboard.KeyCodes.E);
    this.enterKey = this.input.keyboard.addKey(Phaser.Input.Keyboard.KeyCodes.ENTER);

    this.cameras.main.fadeIn(200);

    this.onCreate?.();
  }

  _buildTerrain(terrain, legend) {
    for (let y = 0; y < terrain.length; y++) {
      const row = terrain[y];
      for (let x = 0; x < row.length; x++) {
        const def = legend[row[x]];
        if (!def) continue;

        const img = this.add
          .image(x * TILE_SIZE, y * TILE_SIZE, def.texture)
          .setOrigin(0, 0)
          .setDepth(DEPTHS.GROUND);

        if (def.blocking) {
          this.physics.add.existing(img, true);
          this.solidGroup.add(img);
        }
      }
    }
  }

  _buildObjects(objects) {
    for (const obj of objects) {
      switch (obj.type) {
        case "building":
          this._addBuilding(obj);
          break;
        case "door":
          this._addDoor(obj);
          break;
        case "sign":
          this._addSign(obj);
          break;
        case "npc":
          this._addNpc(obj);
          break;
        case "decor":
          this._addDecor(obj);
          break;
        case "enemySpawn":
          if (this.hasEnemies) this._addEnemy(obj);
          break;
        default:
          console.warn(`Unknown map object type: ${obj.type}`);
      }
    }
  }

  _addBuilding(obj) {
    // Two shapes supported: a real-art building (`obj.texture` + optional
    // `obj.scale`, natural aspect ratio, collision = its full scaled
    // bounding box) or the old flat-color placeholder (`obj.w`/`obj.h`,
    // stretched to an exact footprint). Real art renders taller than its
    // footprint (roofs rise above the collidable base, same as classic
    // top-down RPGs), so door/NPC placement around it has to clear the
    // whole sprite, not just a notional "footprint" rectangle.
    const img = this.add
      .image(obj.x, obj.y, obj.texture ?? "building-block")
      .setOrigin(0, 0)
      .setDepth(DEPTHS.OBJECTS);

    if (obj.texture) {
      img.setScale(obj.scale ?? 1);
    } else {
      img.setDisplaySize(obj.w, obj.h);
    }

    this.physics.add.existing(img, true);
    img.body.setSize(img.displayWidth, img.displayHeight, false);
    this.solidGroup.add(img);

    if (obj.label) {
      this.add
        .text(obj.x + img.displayWidth / 2, obj.y - 4, obj.label, {
          fontFamily: "Courier New, monospace",
          fontSize: "8px",
          color: "#ffffff",
        })
        .setOrigin(0.5, 1)
        .setDepth(DEPTHS.OBJECTS);
    }
  }

  _addDecor(obj) {
    const img = this.add.image(obj.x, obj.y, obj.texture).setDepth(DEPTHS.GROUND_DECOR);
    if (obj.scale) img.setScale(obj.scale);

    if (obj.blocking) {
      this.physics.add.existing(img, true);
      img.body.setSize(img.displayWidth, img.displayHeight, false);
      this.solidGroup.add(img);
    }
  }

  _addDoor(obj) {
    this.add.image(obj.x, obj.y, "building-door").setDepth(DEPTHS.GROUND_DECOR);

    if (obj.target) {
      const zone = this.add.zone(obj.x, obj.y, TILE_SIZE, TILE_SIZE);
      this.physics.add.existing(zone);
      zone.body.setAllowGravity(false);
      this._pendingDoorZones = this._pendingDoorZones ?? [];
      this._pendingDoorZones.push({ zone, target: obj.target, spawnKey: obj.spawnKey });
    } else if (obj.text) {
      this.interactables.push({
        x: obj.x,
        y: obj.y,
        radius: INTERACT_RADIUS,
        onInteract: () => this.dialogueBox.open(obj.text),
      });
    }
  }

  _addSign(obj) {
    this.add.image(obj.x, obj.y, "sign-post").setDepth(DEPTHS.OBJECTS);
    this.interactables.push({
      x: obj.x,
      y: obj.y,
      radius: INTERACT_RADIUS,
      onInteract: () => this.dialogueBox.open(obj.text),
    });
  }

  _addNpc(obj) {
    const npc = new NPC(this, obj.x, obj.y, {
      texture: obj.texture,
      name: obj.name,
      dialogue: obj.dialogue,
      portrait: obj.portrait,
    });
    this.npcGroup.add(npc);
    this.interactables.push({
      x: obj.x,
      y: obj.y,
      radius: INTERACT_RADIUS,
      onInteract: () =>
        this.dialogueBox.open(npc.getDialogueLines(), {
          speaker: npc.name,
          portrait: npc.portrait,
        }),
    });
  }

  _addEnemy(obj) {
    const enemy = new Enemy(this, obj.x, obj.y);
    this.enemyGroup.add(enemy);
  }

  _onPlayerDeath() {
    this.player.heal(this.player.maxHp);
    this.player.setPosition(this.spawnPoint.x, this.spawnPoint.y);
    this.dialogueBox.open(
      ["You're out of strength...", "(A proper defeat/respawn flow comes later.)"],
      { onClose: () => {} },
    );
  }

  transitionTo(sceneKey, spawnKey) {
    if (this._transitioning) return;
    this._transitioning = true;

    const saveSlot = this.registry.get("saveSlot");
    if (saveSlot !== undefined && saveSlot !== null) {
      SaveManager.updateSave(saveSlot, { location: sceneKey, spawnPoint: spawnKey });
    }

    this.cameras.main.fadeOut(200);
    this.cameras.main.once(Phaser.Cameras.Scene2D.Events.FADE_OUT_COMPLETE, () => {
      this.scene.start(sceneKey, { spawnKey });
    });
  }

  update(time, delta) {
    if (!this.player) return;

    const dialogueOpen = this.dialogueBox.isOpen();
    this.player.controlsLocked = dialogueOpen;
    this.player.update(time, delta);

    if (this.hasEnemies) {
      this.enemyGroup.children.iterate((enemy) => {
        enemy?.update(time, delta, this.player);
        return true;
      });
    }

    // Door transitions (checked manually so we can fade + guard re-entry).
    if (this._pendingDoorZones && !this._transitioning) {
      for (const { zone, target, spawnKey } of this._pendingDoorZones) {
        if (this.physics.overlap(this.player, zone)) {
          this.transitionTo(target, spawnKey);
          break;
        }
      }
    }

    const interactPressed =
      Phaser.Input.Keyboard.JustDown(this.interactKey) ||
      Phaser.Input.Keyboard.JustDown(this.enterKey);

    if (interactPressed) {
      if (dialogueOpen) {
        this.dialogueBox.advance();
      } else {
        this._tryInteract();
      }
    }
  }

  _tryInteract() {
    let closest = null;
    let closestDist = Infinity;
    for (const it of this.interactables) {
      const dist = Phaser.Math.Distance.Between(this.player.x, this.player.y, it.x, it.y);
      if (dist <= it.radius && dist < closestDist) {
        closest = it;
        closestDist = dist;
      }
    }
    if (closest) closest.onInteract();
  }
}

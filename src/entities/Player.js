import Phaser from "phaser";
import {
  DEPTHS,
  FACING,
  PLAYER_MAX_HP,
  PLAYER_SPEED,
  PLAYER_INVULN_MS,
  SWORD_ACTIVE_MS,
  SWORD_COOLDOWN_MS,
  SWORD_REACH,
  SWORD_DAMAGE,
} from "../config/constants.js";

const FACING_VECTOR = {
  [FACING.DOWN]: { x: 0, y: 1 },
  [FACING.UP]: { x: 0, y: -1 },
  [FACING.LEFT]: { x: -1, y: 0 },
  [FACING.RIGHT]: { x: 1, y: 0 },
};

const FACING_ROTATION = {
  [FACING.UP]: 0,
  [FACING.RIGHT]: Math.PI / 2,
  [FACING.DOWN]: Math.PI,
  [FACING.LEFT]: -Math.PI / 2,
};

/**
 * The protagonist. Handles movement, facing, sword attacks, and HP.
 * `onDeath` / `onDamaged` callbacks let the owning scene react (screen
 * flash, respawn logic) without this class knowing about scene layout.
 */
export class Player extends Phaser.Physics.Arcade.Sprite {
  constructor(scene, x, y, { name, hp } = {}) {
    super(scene, x, y, "player");
    scene.add.existing(this);
    scene.physics.add.existing(this);

    this.name = name ?? "Hero";
    this.maxHp = PLAYER_MAX_HP;
    this.hp = hp ?? this.maxHp;
    this.facing = FACING.DOWN;
    this.isAttacking = false;
    this.isInvulnerable = false;
    this.controlsLocked = false;

    this.setDepth(DEPTHS.PLAYER);
    this.body.setCircle(6, 1, 2);
    this.body.setCollideWorldBounds(true);

    this._attackCooldownUntil = 0;
    this._slash = null;

    this.onDamaged = null;
    this.onDeath = null;

    this.cursors = scene.input.keyboard.createCursorKeys();
    this.keys = scene.input.keyboard.addKeys({
      up: Phaser.Input.Keyboard.KeyCodes.W,
      down: Phaser.Input.Keyboard.KeyCodes.S,
      left: Phaser.Input.Keyboard.KeyCodes.A,
      right: Phaser.Input.Keyboard.KeyCodes.D,
      attack: Phaser.Input.Keyboard.KeyCodes.J,
      attackAlt: Phaser.Input.Keyboard.KeyCodes.SPACE,
    });
  }

  lockControls() {
    this.controlsLocked = true;
    this.setVelocity(0, 0);
  }

  unlockControls() {
    this.controlsLocked = false;
  }

  /** Tile the player is currently facing, one tile-size away from center. */
  getFacingWorldPoint(distance = SWORD_REACH) {
    const v = FACING_VECTOR[this.facing];
    return { x: this.x + v.x * distance, y: this.y + v.y * distance };
  }

  update(_time, _delta) {
    if (this.controlsLocked) {
      this.setVelocity(0, 0);
      return;
    }

    this._handleMovement();
    this._handleAttackInput();
  }

  _handleMovement() {
    if (this.isAttacking) {
      this.setVelocity(0, 0);
      return;
    }

    let vx = 0;
    let vy = 0;
    if (this.cursors.left.isDown || this.keys.left.isDown) vx -= 1;
    if (this.cursors.right.isDown || this.keys.right.isDown) vx += 1;
    if (this.cursors.up.isDown || this.keys.up.isDown) vy -= 1;
    if (this.cursors.down.isDown || this.keys.down.isDown) vy += 1;

    if (vx !== 0 || vy !== 0) {
      // Cardinal-priority facing: last non-zero axis wins ties towards
      // whichever axis has a nonzero value, preferring horizontal on
      // simultaneous diagonal input for a readable 4-direction sprite.
      if (vy < 0) this.facing = FACING.UP;
      else if (vy > 0) this.facing = FACING.DOWN;
      if (vx < 0) this.facing = FACING.LEFT;
      else if (vx > 0) this.facing = FACING.RIGHT;

      this.setRotation(FACING_ROTATION[this.facing]);
    }

    const vec = new Phaser.Math.Vector2(vx, vy).normalize().scale(PLAYER_SPEED);
    this.setVelocity(vec.x, vec.y);
  }

  _handleAttackInput() {
    const pressed =
      Phaser.Input.Keyboard.JustDown(this.keys.attack) ||
      Phaser.Input.Keyboard.JustDown(this.keys.attackAlt);

    if (pressed && !this.isAttacking && this.scene.time.now >= this._attackCooldownUntil) {
      this._performAttack();
    }
  }

  _performAttack() {
    this.isAttacking = true;
    this._attackCooldownUntil = this.scene.time.now + SWORD_ACTIVE_MS + SWORD_COOLDOWN_MS;

    const point = this.getFacingWorldPoint(SWORD_REACH - 2);
    const slash = this.scene.physics.add.sprite(point.x, point.y, "sword-slash");
    slash.setDepth(DEPTHS.EFFECTS);
    slash.setRotation(FACING_ROTATION[this.facing]);
    slash.body.setAllowGravity(false);
    slash.hitEnemies = new Set();
    this._slash = slash;

    if (this.onAttackStart) this.onAttackStart(slash);

    this.scene.time.delayedCall(SWORD_ACTIVE_MS, () => {
      slash.destroy();
      this._slash = null;
      this.isAttacking = false;
    });
  }

  getActiveSlash() {
    return this._slash;
  }

  damage(amount) {
    if (this.isInvulnerable || this.hp <= 0) return;

    this.hp = Math.max(0, this.hp - amount);
    this.isInvulnerable = true;

    this.setTintFill(0xffffff);
    this.scene.tweens.add({
      targets: this,
      alpha: 0.3,
      duration: 80,
      yoyo: true,
      repeat: Math.floor(PLAYER_INVULN_MS / 160),
      onComplete: () => {
        this.clearTint();
        this.setAlpha(1);
      },
    });

    if (this.onDamaged) this.onDamaged(this.hp);

    this.scene.time.delayedCall(PLAYER_INVULN_MS, () => {
      this.isInvulnerable = false;
    });

    if (this.hp <= 0 && this.onDeath) {
      this.onDeath();
    }
  }

  heal(amount) {
    this.hp = Math.min(this.maxHp, this.hp + amount);
    if (this.onDamaged) this.onDamaged(this.hp);
  }
}

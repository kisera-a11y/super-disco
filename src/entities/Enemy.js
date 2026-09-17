import Phaser from "phaser";
import {
  DEPTHS,
  ENEMY_MAX_HP,
  ENEMY_SPEED,
  ENEMY_CONTACT_DAMAGE,
  ENEMY_AGGRO_RADIUS,
} from "../config/constants.js";

/**
 * Placeholder "slime" enemy: wanders randomly, gives weak chase if the
 * player strays inside its aggro radius, dies after a few sword hits, and
 * deals contact damage on touch. Good enough to prove out the combat loop;
 * real enemy variety/AI comes in a later stage.
 */
export class Enemy extends Phaser.Physics.Arcade.Sprite {
  constructor(scene, x, y) {
    super(scene, x, y, "enemy-slime");
    scene.add.existing(this);
    scene.physics.add.existing(this);

    this.maxHp = ENEMY_MAX_HP;
    this.hp = this.maxHp;
    this.contactDamage = ENEMY_CONTACT_DAMAGE;
    this.isDead = false;

    this.setDepth(DEPTHS.ENEMY);
    this.body.setCircle(6, 1, 2);
    this.homeX = x;
    this.homeY = y;

    this._pickNewWanderTarget();
    this._wanderTimer = scene.time.addEvent({
      delay: Phaser.Math.Between(1500, 2500),
      loop: true,
      callback: () => this._pickNewWanderTarget(),
    });
  }

  _pickNewWanderTarget() {
    const angle = Phaser.Math.FloatBetween(0, Math.PI * 2);
    const dist = Phaser.Math.Between(8, 24);
    this._wanderTarget = {
      x: this.homeX + Math.cos(angle) * dist,
      y: this.homeY + Math.sin(angle) * dist,
    };
  }

  update(_time, _delta, player) {
    if (this.isDead) return;

    let targetX = this._wanderTarget.x;
    let targetY = this._wanderTarget.y;
    let speed = ENEMY_SPEED * 0.4;

    if (player) {
      const dist = Phaser.Math.Distance.Between(this.x, this.y, player.x, player.y);
      if (dist <= ENEMY_AGGRO_RADIUS) {
        targetX = player.x;
        targetY = player.y;
        speed = ENEMY_SPEED;
      }
    }

    const dx = targetX - this.x;
    const dy = targetY - this.y;
    const dist = Math.hypot(dx, dy);

    if (dist < 2) {
      this.setVelocity(0, 0);
    } else {
      this.setVelocity((dx / dist) * speed, (dy / dist) * speed);
    }
  }

  takeDamage(amount) {
    if (this.isDead) return;

    this.hp -= amount;
    this.setTintFill(0xffffff);
    this.scene.time.delayedCall(80, () => {
      if (!this.isDead) this.clearTint();
    });

    const knockAngle = Phaser.Math.Angle.Between(
      this.scene.player?.x ?? this.x,
      this.scene.player?.y ?? this.y,
      this.x,
      this.y,
    );
    this.setVelocity(Math.cos(knockAngle) * 80, Math.sin(knockAngle) * 80);

    if (this.hp <= 0) {
      this._die();
    }
  }

  _die() {
    this.isDead = true;
    this._wanderTimer.remove();
    this.body.enable = false;
    this.scene.tweens.add({
      targets: this,
      alpha: 0,
      scale: 0.5,
      duration: 200,
      onComplete: () => this.destroy(),
    });
  }
}

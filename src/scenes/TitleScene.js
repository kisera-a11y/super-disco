import Phaser from "phaser";
import { GAME_WIDTH } from "../config/constants.js";
import { SaveManager } from "../systems/SaveManager.js";

const MENU_FONT = {
  fontFamily: "Courier New, monospace",
  fontSize: "12px",
  color: "#f5f5f5",
};

/**
 * Title screen: New Game / Continue, plus a save-slot picker for both.
 * "OAKRIDGE" here is a placeholder working title, not a final decision.
 */
export class TitleScene extends Phaser.Scene {
  constructor() {
    super("Title");
  }

  create() {
    this.cameras.main.setBackgroundColor("#14141c");
    this.cameras.main.fadeIn(200);

    this.add
      .text(GAME_WIDTH / 2, 56, "OAKRIDGE", {
        fontFamily: "Courier New, monospace",
        fontSize: "28px",
        color: "#f5d76e",
      })
      .setOrigin(0.5);

    this.add
      .text(GAME_WIDTH / 2, 80, "(working title)", {
        fontFamily: "Courier New, monospace",
        fontSize: "8px",
        color: "#888899",
      })
      .setOrigin(0.5);

    this.menuContainer = this.add.container(0, 0);
    this.selectedIndex = 0;
    this.items = [];

    this.cursors = this.input.keyboard.createCursorKeys();
    this.confirmKey = this.input.keyboard.addKeys({
      enter: Phaser.Input.Keyboard.KeyCodes.ENTER,
      e: Phaser.Input.Keyboard.KeyCodes.E,
      space: Phaser.Input.Keyboard.KeyCodes.SPACE,
    });
    this.backKey = this.input.keyboard.addKey(Phaser.Input.Keyboard.KeyCodes.ESC);

    this._showMainMenu();
  }

  update() {
    if (this.items.length === 0) return;

    if (Phaser.Input.Keyboard.JustDown(this.cursors.up)) {
      this._move(-1);
    } else if (Phaser.Input.Keyboard.JustDown(this.cursors.down)) {
      this._move(1);
    }

    const confirmed =
      Phaser.Input.Keyboard.JustDown(this.confirmKey.enter) ||
      Phaser.Input.Keyboard.JustDown(this.confirmKey.e) ||
      Phaser.Input.Keyboard.JustDown(this.confirmKey.space);

    if (confirmed) {
      this._selectCurrent();
    }

    if (this.onBack && Phaser.Input.Keyboard.JustDown(this.backKey)) {
      this.onBack();
    }
  }

  _move(delta) {
    const enabled = this.items.map((it, i) => (it.disabled ? -1 : i)).filter((i) => i >= 0);
    if (enabled.length === 0) return;

    let idx = enabled.indexOf(this.selectedIndex);
    idx = (idx + delta + enabled.length) % enabled.length;
    this.selectedIndex = enabled[idx];
    this._refreshHighlight();
  }

  _selectCurrent() {
    const item = this.items[this.selectedIndex];
    if (item && !item.disabled) item.onSelect();
  }

  _refreshHighlight() {
    this.items.forEach((item, i) => {
      const active = i === this.selectedIndex;
      const color = item.disabled ? "#555566" : active ? "#f5d76e" : "#f5f5f5";
      item.textObj.setColor(color);
      item.textObj.setText((active && !item.disabled ? "> " : "  ") + item.label);
    });
  }

  /**
   * @param {{label: string, onSelect?: () => void, disabled?: boolean}[]} items
   * @param {number} startY
   */
  _renderMenu(items, startY = 110) {
    this.menuContainer.removeAll(true);
    this.items = items;
    this.selectedIndex = items.findIndex((it) => !it.disabled);
    if (this.selectedIndex < 0) this.selectedIndex = 0;

    items.forEach((item, i) => {
      const textObj = this.add.text(GAME_WIDTH / 2, startY + i * 16, item.label, MENU_FONT).setOrigin(0.5);
      textObj.setInteractive({ useHandCursor: !item.disabled });
      textObj.on("pointerover", () => {
        if (!item.disabled) {
          this.selectedIndex = i;
          this._refreshHighlight();
        }
      });
      textObj.on("pointerdown", () => {
        if (!item.disabled) item.onSelect();
      });
      item.textObj = textObj;
      this.menuContainer.add(textObj);
    });

    this._refreshHighlight();
  }

  _showMainMenu() {
    this.onBack = null;
    const hasAnySave = SaveManager.getAllSlots().some((s) => s !== null);

    this._renderMenu([
      { label: "New Game", onSelect: () => this._showSlotPicker("new") },
      {
        label: "Continue",
        disabled: !hasAnySave,
        onSelect: () => this._showSlotPicker("continue"),
      },
    ]);
  }

  _showSlotPicker(mode) {
    const slots = SaveManager.getAllSlots();

    const items = slots.map((save, slot) => {
      if (mode === "continue") {
        if (!save) return { label: `Slot ${slot + 1}: -- empty --`, disabled: true };
        return {
          label: `Slot ${slot + 1}: ${save.playerName} (age ${save.playerAge})`,
          onSelect: () => this._continueGame(slot),
        };
      }

      // mode === "new"
      if (!save) {
        return {
          label: `Slot ${slot + 1}: -- empty --`,
          onSelect: () => this.scene.start("NameEntry", { slot }),
        };
      }
      return {
        label: `Slot ${slot + 1}: ${save.playerName} (age ${save.playerAge})`,
        onSelect: () => this._confirmOverwrite(slot, save),
      };
    });

    items.push({ label: "Back", onSelect: () => this._showMainMenu() });
    this.onBack = () => this._showMainMenu();
    this._renderMenu(items);
  }

  _confirmOverwrite(slot, save) {
    this.onBack = () => this._showSlotPicker("new");
    this._renderMenu([
      { label: `Overwrite ${save.playerName}'s save?`, disabled: true },
      { label: "Yes, start a new game", onSelect: () => this.scene.start("NameEntry", { slot }) },
      { label: "No, go back", onSelect: () => this._showSlotPicker("new") },
    ]);
  }

  _continueGame(slot) {
    const save = SaveManager.getSave(slot);
    this.registry.set("saveSlot", slot);
    this.registry.set("playerHp", undefined);
    this.cameras.main.fadeOut(200);
    this.cameras.main.once(Phaser.Cameras.Scene2D.Events.FADE_OUT_COMPLETE, () => {
      this.scene.start(save.location ?? "House", { spawnKey: save.spawnPoint ?? "bedroom" });
    });
  }
}

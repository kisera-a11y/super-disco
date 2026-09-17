import Phaser from "phaser";
import { GAME_WIDTH, GAME_HEIGHT } from "../config/constants.js";
import { SaveManager } from "../systems/SaveManager.js";

const MAX_NAME_LENGTH = 12;

/**
 * Name entry uses a real HTML <input> positioned over the canvas rather
 * than an in-game virtual keyboard -- far less code, and it gets IME/mobile
 * keyboard support for free. It's created fresh each time and removed on
 * exit so it never leaks into other scenes.
 */
export class NameEntryScene extends Phaser.Scene {
  constructor() {
    super("NameEntry");
  }

  init(data) {
    this.slot = data.slot;
  }

  create() {
    this.cameras.main.setBackgroundColor("#14141c");
    this.cameras.main.fadeIn(200);

    this.add
      .text(GAME_WIDTH / 2, 60, "What is your name?", {
        fontFamily: "Courier New, monospace",
        fontSize: "14px",
        color: "#f5f5f5",
      })
      .setOrigin(0.5);

    this.errorText = this.add
      .text(GAME_WIDTH / 2, 140, "", {
        fontFamily: "Courier New, monospace",
        fontSize: "9px",
        color: "#e05a5a",
      })
      .setOrigin(0.5);

    this.hint = this.add
      .text(GAME_WIDTH / 2, GAME_HEIGHT - 24, "Press Enter to confirm", {
        fontFamily: "Courier New, monospace",
        fontSize: "9px",
        color: "#888899",
      })
      .setOrigin(0.5);

    this._createInputOverlay();

    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => this._destroyInputOverlay());
    this.events.once(Phaser.Scenes.Events.SLEEP, () => this._destroyInputOverlay());
  }

  _createInputOverlay() {
    const canvas = this.sys.game.canvas;
    const input = document.createElement("input");
    input.type = "text";
    input.maxLength = MAX_NAME_LENGTH;
    input.autocomplete = "off";
    input.spellcheck = false;
    input.style.position = "absolute";
    input.style.fontFamily = "Courier New, monospace";
    input.style.fontSize = "20px";
    input.style.textAlign = "center";
    input.style.background = "#22222e";
    input.style.color = "#f5f5f5";
    input.style.border = "2px solid #f5d76e";
    input.style.borderRadius = "2px";
    input.style.padding = "4px 8px";
    input.style.width = "220px";
    input.style.outline = "none";

    document.body.appendChild(input);
    this.inputEl = input;
    this._positionInputOverlay();

    this._resizeHandler = () => this._positionInputOverlay();
    window.addEventListener("resize", this._resizeHandler);

    input.addEventListener("keydown", (e) => {
      if (e.key === "Enter") {
        e.preventDefault();
        this._confirmName();
      }
    });

    input.focus();
  }

  _positionInputOverlay() {
    if (!this.inputEl) return;
    const canvas = this.sys.game.canvas;
    const rect = canvas.getBoundingClientRect();
    const centerX = rect.left + rect.width / 2;
    const centerY = rect.top + rect.height * (100 / GAME_HEIGHT);
    this.inputEl.style.left = `${centerX - 110}px`;
    this.inputEl.style.top = `${centerY - 16}px`;
  }

  _destroyInputOverlay() {
    if (this._resizeHandler) window.removeEventListener("resize", this._resizeHandler);
    if (this.inputEl) {
      this.inputEl.remove();
      this.inputEl = null;
    }
  }

  _confirmName() {
    const name = this.inputEl.value.trim();
    if (!name) {
      this.errorText.setText("Please enter a name.");
      return;
    }

    SaveManager.createSave(this.slot, name);
    this.registry.set("saveSlot", this.slot);
    this.registry.set("playerHp", undefined);

    this.cameras.main.fadeOut(200);
    this.cameras.main.once(Phaser.Cameras.Scene2D.Events.FADE_OUT_COMPLETE, () => {
      this.scene.start("House", { spawnKey: "bedroom" });
    });
  }
}

import { GAME_WIDTH, GAME_HEIGHT, DEPTHS } from "../config/constants.js";

const BOX_MARGIN = 8;
const BOX_HEIGHT = 56;
const TEXT_PADDING = 10;
const CHARS_PER_TICK = 2; // typewriter speed

const PORTRAIT_SIZE = 40;
const PORTRAIT_PADDING = 6;

/**
 * Bottom-of-screen text box. One instance per scene; call open(lines) with
 * an array of strings (or a single string) and advance() to progress.
 * While open, isOpen() is true so scenes can suspend player movement/attacks.
 *
 * Pass `portrait: "<key>"` (one of PORTRAITS in config/constants.js) to show
 * a small bust portrait beside the speaker's name; omit it for signs/doors
 * that have no face to show.
 */
export class DialogueBox {
  constructor(scene) {
    this.scene = scene;
    this.lines = [];
    this.lineIndex = 0;
    this.speaker = null;
    this.onClose = null;

    const boxY = GAME_HEIGHT - BOX_HEIGHT - BOX_MARGIN;
    this.boxY = boxY;
    this.textStartX = BOX_MARGIN + TEXT_PADDING;
    this.textWrapWidth = GAME_WIDTH - BOX_MARGIN * 2 - TEXT_PADDING * 2;
    this.textStartXWithPortrait = BOX_MARGIN + PORTRAIT_PADDING * 2 + PORTRAIT_SIZE;
    this.textWrapWidthWithPortrait =
      GAME_WIDTH - this.textStartXWithPortrait - BOX_MARGIN - TEXT_PADDING;

    this.container = scene.add.container(0, 0).setDepth(DEPTHS.DIALOGUE).setScrollFactor(0);
    this.container.setVisible(false);

    this.background = scene.add
      .rectangle(BOX_MARGIN, boxY, GAME_WIDTH - BOX_MARGIN * 2, BOX_HEIGHT, 0x14141c, 0.92)
      .setOrigin(0, 0)
      .setStrokeStyle(1, 0xf0f0f0, 0.8);

    this.portraitImage = scene.add
      .image(BOX_MARGIN + PORTRAIT_PADDING, boxY + PORTRAIT_PADDING, "")
      .setOrigin(0, 0)
      .setVisible(false);

    this.nameText = scene.add.text(this.textStartX, boxY - 10, "", {
      fontFamily: "Courier New, monospace",
      fontSize: "10px",
      color: "#f5d76e",
    });

    this.bodyText = scene.add.text(this.textStartX, boxY + TEXT_PADDING, "", {
      fontFamily: "Courier New, monospace",
      fontSize: "10px",
      color: "#f5f5f5",
      wordWrap: { width: this.textWrapWidth },
    });

    this.continueIndicator = scene.add
      .text(GAME_WIDTH - BOX_MARGIN - 14, boxY + BOX_HEIGHT - 16, "▼", {
        fontFamily: "Courier New, monospace",
        fontSize: "10px",
        color: "#f5f5f5",
      })
      .setVisible(false);

    this.container.add([
      this.background,
      this.portraitImage,
      this.nameText,
      this.bodyText,
      this.continueIndicator,
    ]);

    this._typeTimer = null;
    this._fullLine = "";
  }

  isOpen() {
    return this.container.visible;
  }

  isTyping() {
    return this._typeTimer !== null;
  }

  /**
   * @param {string|string[]} lines
   * @param {{ speaker?: string, portrait?: string, onClose?: () => void }} [opts]
   */
  open(lines, opts = {}) {
    this.lines = Array.isArray(lines) ? lines : [lines];
    this.lineIndex = 0;
    this.speaker = opts.speaker ?? null;
    this.onClose = opts.onClose ?? null;

    const portraitKey = opts.portrait ? `portrait-${opts.portrait}` : null;
    const hasPortrait = portraitKey && this.scene.textures.exists(portraitKey);
    this.portraitImage.setVisible(hasPortrait);

    const textX = hasPortrait ? this.textStartXWithPortrait : this.textStartX;
    const wrapWidth = hasPortrait ? this.textWrapWidthWithPortrait : this.textWrapWidth;
    this.nameText.setX(textX);
    this.bodyText.setX(textX).setWordWrapWidth(wrapWidth);

    if (hasPortrait) {
      this.portraitImage.setTexture(portraitKey);
      const scale = PORTRAIT_SIZE / Math.max(this.portraitImage.width, this.portraitImage.height);
      this.portraitImage.setScale(scale);
    }

    this.container.setVisible(true);
    this._showLine();
  }

  _showLine() {
    this.nameText.setText(this.speaker ?? "");
    this._fullLine = this.lines[this.lineIndex] ?? "";
    this.bodyText.setText("");
    this.continueIndicator.setVisible(false);

    let shown = 0;
    if (this._typeTimer) this._typeTimer.remove();
    this._typeTimer = this.scene.time.addEvent({
      delay: 18,
      loop: true,
      callback: () => {
        shown += CHARS_PER_TICK;
        this.bodyText.setText(this._fullLine.slice(0, shown));
        if (shown >= this._fullLine.length) {
          this._typeTimer.remove();
          this._typeTimer = null;
          this.continueIndicator.setVisible(true);
        }
      },
    });
  }

  /** Call on interact-key press while open. Skips the typewriter, then advances/closes. */
  advance() {
    if (this.isTyping()) {
      this._typeTimer.remove();
      this._typeTimer = null;
      this.bodyText.setText(this._fullLine);
      this.continueIndicator.setVisible(true);
      return;
    }

    this.lineIndex += 1;
    if (this.lineIndex >= this.lines.length) {
      this.close();
    } else {
      this._showLine();
    }
  }

  close() {
    this.container.setVisible(false);
    if (this._typeTimer) {
      this._typeTimer.remove();
      this._typeTimer = null;
    }
    const cb = this.onClose;
    this.onClose = null;
    if (cb) cb();
  }
}

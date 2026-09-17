/**
 * Small helper for authoring tile grids as rectangular regions instead of
 * hand-counted ASCII art (error-prone once maps get bigger than a screen).
 * Build with a base fill, layer regions on top in order, done.
 */
export function buildGrid(width, height, baseChar) {
  const rows = [];
  for (let y = 0; y < height; y++) {
    rows.push(new Array(width).fill(baseChar));
  }

  return {
    rows,
    fillRect(x0, y0, x1, y1, char) {
      for (let y = y0; y <= y1; y++) {
        for (let x = x0; x <= x1; x++) {
          if (y >= 0 && y < height && x >= 0 && x < width) {
            rows[y][x] = char;
          }
        }
      }
      return this;
    },
    fillBorder(char) {
      this.fillRect(0, 0, width - 1, 0, char);
      this.fillRect(0, height - 1, width - 1, height - 1, char);
      this.fillRect(0, 0, 0, height - 1, char);
      this.fillRect(width - 1, 0, width - 1, height - 1, char);
      return this;
    },
    set(x, y, char) {
      if (y >= 0 && y < height && x >= 0 && x < width) rows[y][x] = char;
      return this;
    },
    toStrings() {
      return rows.map((r) => r.join(""));
    },
  };
}

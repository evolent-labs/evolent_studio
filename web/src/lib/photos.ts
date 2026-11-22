import { grabGame, listenForStill } from './still';
import { nui } from './nui';
import {
  boxRect,
  subjectRect,
  correct,
  corrected,
  drawBackground,
  drawImages,
  drawShadow,
  drawTexts,
  fitScale,
  fontsFor,
  footLine,
  frameFor,
  groundAt,
  groundLine,
  keepCar,
  picturesFor,
  plain,
  reflectAt,
  reflectFade,
  reflectStart,
  onFloor,
  preview,
  type Look,
  type Point,
  type Rect,
} from './look';

export type Fix = { bright: number; contrast: number; saturation: number; warm: number };
export type Layers = { black: string; primary: string; secondary: string; fix?: Fix };
type Shots = Layers & { white?: string };
type ImageShots = { black: string; white?: string; bare?: string; form?: string; formWhite?: string };

const fixOf = (look?: Look): Fix | undefined => {
  if (!look || !corrected(look)) return undefined;
  return { bright: look.bright, contrast: look.contrast, saturation: look.saturation, warm: look.warm };
};

const KEYS = ['black', 'primary', 'secondary'] as const;

function load(src: string) {
  return new Promise<HTMLImageElement>((resolve, reject) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = () => reject(new Error('A picture could not be read.'));
    image.src = src;
  });
}

function pixels(image: HTMLImageElement, x = 0, y = 0, w = image.width, h = image.height) {
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;

  const context = canvas.getContext('2d', { willReadFrequently: true })!;
  context.drawImage(image, x, y, w, h, 0, 0, w, h);

  return { canvas, context, data: context.getImageData(0, 0, w, h) };
}

let lookOf: (model: string) => { look: Look; name: string } | null = () => null;

export function useLook(fn: typeof lookOf) {
  lookOf = fn;
}

function blank(w: number, h: number) {
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  return { canvas, context: canvas.getContext('2d', { willReadFrequently: true })! };
}

type Surface = { canvas: HTMLCanvasElement; context: CanvasRenderingContext2D };
type Mask = {
  alpha: Float32Array;
  width: number;
  height: number;
  grid: Uint8Array;
  gridW: number;
  gridH: number;
  cellOf: (i: number) => number;
  backdrop: number[];
};
type Layout = { frame: Rect; scale: number; outW: number; outH: number };
type Scene = {
  car: Rect;
  layout: Layout;
  name: string;
  model: string;
  foot?: number[][];
  width: number;
  height: number;
  limit?: number;
};

const GRID_W = 256;
const SPECK_PX = 32;
const clamp = (value: number, min: number, max: number) => Math.max(min, Math.min(max, value));

const SAMPLE_STEP = 7;
const MIN_BACKDROP_CONTRAST = 0.3;
const ALPHA_FLOOR = 0.04;
const ALPHA_CEIL = 0.96;

const lightOf = (data: Uint8ClampedArray, i: number) =>
  toLinear[data[i * 4]] + toLinear[data[i * 4 + 1]] + toLinear[data[i * 4 + 2]];

function backdropColour(data: Uint8ClampedArray, width: number, height: number, box?: number[]) {
  const car = boxRect(box, width, height) ?? { x: width * 0.03, y: height * 0.03, w: width * 0.94, h: height * 0.94 };
  const padX = width * 0.02;
  const padY = height * 0.02;
  const counts = [new Uint32Array(256), new Uint32Array(256), new Uint32Array(256)];
  let total = 0;

  for (let y = 0; y < height; y += SAMPLE_STEP) {
    for (let x = 0; x < width; x += SAMPLE_STEP) {
      const nearCar = x > car.x - padX && x < car.x + car.w + padX && y > car.y - padY && y < car.y + car.h + padY;
      if (nearCar) continue;

      const i = (y * width + x) * 4;
      for (let n = 0; n < 3; n++) counts[n][data[i + n]]++;
      total++;
    }
  }

  if (!total) throw new Error('The backdrop could not be seen around the vehicle');

  return counts.map((count) => {
    let seen = 0;
    let level = 0;
    while (level < 255 && (seen += count[level]) * 2 < total) level++;
    return toLinear[level];
  });
}

function medianLevels(data: Uint8ClampedArray, samples: number[]) {
  const counts = [new Uint32Array(256), new Uint32Array(256), new Uint32Array(256)];

  for (const i of samples) {
    for (let n = 0; n < 3; n++) counts[n][data[i * 4 + n]]++;
  }

  return counts.map((count) => {
    let seen = 0;
    let level = 0;
    while (level < 255 && (seen += count[level]) * 2 < samples.length) level++;
    return toLinear[level];
  });
}

const BACKDROP_CHANGE_SHARE = 0.8;

function backdropByChange(black: Uint8ClampedArray, white: Uint8ClampedArray, width: number, height: number) {
  const changes = new Float32Array(Math.ceil(width / SAMPLE_STEP) * Math.ceil(height / SAMPLE_STEP));
  const spots = new Int32Array(changes.length);
  let count = 0;
  let most = 0;

  for (let y = 0; y < height; y += SAMPLE_STEP) {
    for (let x = 0; x < width; x += SAMPLE_STEP) {
      const i = y * width + x;
      const change = lightOf(white, i) - lightOf(black, i);
      changes[count] = change;
      spots[count++] = i;
      if (change > most) most = change;
    }
  }

  if (most < MIN_BACKDROP_CONTRAST) throw new Error('The backdrop did not change colour, so the picture could not be cut out');

  const backdrop: number[] = [];

  for (let n = 0; n < count; n++) {
    if (changes[n] >= most * BACKDROP_CHANGE_SHARE) backdrop.push(spots[n]);
  }

  return { dark: medianLevels(black, backdrop), light: medianLevels(white, backdrop) };
}

function exposureChange(black: Uint8ClampedArray, white: Uint8ClampedArray, width: number, height: number, range: number) {
  const solid = (i: number) => 1 - (lightOf(white, i) - lightOf(black, i)) / range > 0.7;
  const ratios: number[] = [];

  for (let y = 3; y < height - 3; y += SAMPLE_STEP) {
    for (let x = 3; x < width - 3; x += SAMPLE_STEP) {
      const i = y * width + x;
      const lit = lightOf(black, i);
      if (lit < 0.15) continue;
      if (!solid(i) || !solid(i - 3) || !solid(i + 3) || !solid(i - 3 * width) || !solid(i + 3 * width)) continue;
      ratios.push(lightOf(white, i) / lit);
    }
  }

  if (ratios.length < 200) return 1;

  ratios.sort((a, b) => a - b);
  return clamp(ratios[ratios.length >> 1], 0.7, 1.4);
}

function buildMatte(
  black: Uint8ClampedArray,
  white: Uint8ClampedArray,
  width: number,
  height: number,
  box?: number[],
  known?: { dark: number[]; light: number[] },
): Mask {
  const dark = known?.dark ?? backdropColour(black, width, height, box);
  const light = known?.light ?? backdropColour(white, width, height, box);
  const darkSum = dark[0] + dark[1] + dark[2];
  const lightSum = light[0] + light[1] + light[2];

  if (lightSum - darkSum < MIN_BACKDROP_CONTRAST) {
    throw new Error('The backdrop did not change colour, so the vehicle could not be cut out');
  }

  const exposure = exposureChange(black, white, width, height, lightSum - darkSum);
  const range = lightSum - exposure * darkSum;
  const alpha = new Float32Array(width * height);
  const gridW = GRID_W;
  const gridH = Math.max(1, Math.round((gridW * height) / width));
  const grid = new Uint8Array(gridW * gridH);
  const cellOf = (i: number) => {
    const row = Math.min(gridH - 1, (((i / width) | 0) * gridH / height) | 0);
    const column = Math.min(gridW - 1, ((i % width) * gridW / width) | 0);
    return row * gridW + column;
  };

  for (let i = 0; i < alpha.length; i++) {
    const seen = 1 - (lightOf(white, i) - exposure * lightOf(black, i)) / range;
    const covered = clamp((seen - ALPHA_FLOOR) / (ALPHA_CEIL - ALPHA_FLOOR), 0, 1);

    alpha[i] = covered;
    if (covered > 0.5) grid[cellOf(i)] = 1;
  }

  return { alpha, width, height, grid, gridW, gridH, cellOf, backdrop: dark };
}

const BARE_SAME = 7;
const BARE_CHANGED = 19;
const BARE_BACKDROP = 6;
const BARE_ISLAND_SHARE = 0.03;
const SHADE_DARKEST = 30;
const SHADE_RATIO = [0.5, 1.35];
const SHADE_HUE = 0.02;
const BARE_SPECK = 2;
const BARE_HOLE = 3;

function spread(cells: Uint8Array, width: number, height: number, reach: number, grow: boolean) {
  const from = grow ? 0 : 1;
  const to = grow ? 1 : 0;
  const rows = new Uint8Array(cells.length);

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      let value = from;
      for (let d = -reach; d <= reach && value === from; d++) {
        const at = x + d;
        if (at >= 0 && at < width && cells[y * width + at] === to) value = to;
      }
      rows[y * width + x] = value;
    }
  }

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      let value = from;
      for (let d = -reach; d <= reach && value === from; d++) {
        const at = y + d;
        if (at >= 0 && at < height && rows[at * width + x] === to) value = to;
      }
      cells[y * width + x] = value;
    }
  }
}

function fillHoles(cells: Uint8Array, width: number, height: number) {
  const outside = new Uint8Array(cells.length);
  const stack: number[] = [];
  const visit = (at: number) => {
    if (!cells[at] && !outside[at]) {
      outside[at] = 1;
      stack.push(at);
    }
  };

  for (let x = 0; x < width; x++) {
    visit(x);
    visit((height - 1) * width + x);
  }
  for (let y = 0; y < height; y++) {
    visit(y * width);
    visit(y * width + width - 1);
  }

  while (stack.length) {
    const at = stack.pop()!;
    const x = at % width;
    if (x > 0) visit(at - 1);
    if (x < width - 1) visit(at + 1);
    if (at >= width) visit(at - width);
    if (at < cells.length - width) visit(at + width);
  }

  for (let i = 0; i < cells.length; i++) {
    if (!outside[i]) cells[i] = 1;
  }
}

function isShadeOnly(worn: Uint8ClampedArray, bare: Uint8ClampedArray, at: number) {
  const wornSum = worn[at] + worn[at + 1] + worn[at + 2];
  const bareSum = bare[at] + bare[at + 1] + bare[at + 2];
  if (wornSum < SHADE_DARKEST || bareSum < SHADE_DARKEST) return false;

  const ratio = wornSum / bareSum;
  if (ratio < SHADE_RATIO[0] || ratio > SHADE_RATIO[1]) return false;

  for (let n = 0; n < 3; n++) {
    if (Math.abs(worn[at + n] / wornSum - bare[at + n] / bareSum) > SHADE_HUE) return false;
  }

  return true;
}

function dropSmallIslands(cells: Uint8Array, width: number) {
  const island = new Int32Array(cells.length);
  const sizes = [0];
  const stack: number[] = [];

  for (let start = 0; start < cells.length; start++) {
    if (!cells[start] || island[start]) continue;

    const id = sizes.length;
    let size = 0;
    island[start] = id;
    stack.push(start);

    while (stack.length) {
      const at = stack.pop()!;
      const x = at % width;
      size++;

      for (const next of [x > 0 ? at - 1 : -1, x < width - 1 ? at + 1 : -1, at - width, at + width]) {
        if (next >= 0 && next < cells.length && cells[next] && !island[next]) {
          island[next] = id;
          stack.push(next);
        }
      }
    }

    sizes.push(size);
  }

  const smallest = Math.max(...sizes) * BARE_ISLAND_SHARE;

  for (let i = 0; i < cells.length; i++) {
    if (cells[i] && sizes[island[i]] < smallest) cells[i] = 0;
  }
}

function dropUnchanged(mask: Mask, worn: Uint8ClampedArray, bare: Uint8ClampedArray) {
  const { alpha, width, height } = mask;
  const share = new Float32Array(alpha.length);
  const changed = new Uint8Array(alpha.length);

  for (let i = 0; i < alpha.length; i++) {
    if (alpha[i] === 0) continue;

    const at = i * 4;
    const change = Math.max(Math.abs(worn[at] - bare[at]), Math.abs(worn[at + 1] - bare[at + 1]), Math.abs(worn[at + 2] - bare[at + 2]));
    const isBackdrop = Math.max(bare[at], bare[at + 1], bare[at + 2]) <= BARE_BACKDROP;

    if (isBackdrop) share[i] = 1;
    else if (!isShadeOnly(worn, bare, at)) share[i] = Math.min(1, Math.max(0, (change - BARE_SAME) / (BARE_CHANGED - BARE_SAME)));
    changed[i] = share[i] > 0.5 ? 1 : 0;
  }

  spread(changed, width, height, BARE_SPECK, false);
  spread(changed, width, height, BARE_SPECK + BARE_HOLE, true);
  spread(changed, width, height, BARE_HOLE, false);
  fillHoles(changed, width, height);
  dropSmallIslands(changed, width);

  const edge = new Uint8Array(changed);
  spread(edge, width, height, 1, false);

  for (let i = 0; i < alpha.length; i++) {
    if (!changed[i]) alpha[i] = 0;
    else if (!edge[i]) alpha[i] *= Math.max(0.5, share[i]);
  }
}

const RIM = 3;

function clearRim(mask: Mask) {
  const { alpha, width, height } = mask;

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      if (x < RIM || y < RIM || x >= width - RIM || y >= height - RIM) alpha[y * width + x] = 0;
      else if (y >= RIM && y < height - RIM && x === RIM) x = width - RIM - 1;
    }
  }
}

function dropStrays(mask: Mask) {
  const { alpha, width } = mask;
  const solid = new Uint8Array(alpha.length);

  for (let i = 0; i < alpha.length; i++) solid[i] = alpha[i] > 0 ? 1 : 0;

  dropSmallIslands(solid, width);

  for (let i = 0; i < alpha.length; i++) {
    if (!solid[i]) alpha[i] = 0;
  }
}

function keepInside(mask: Mask, rect: Rect) {
  const { alpha, width, height } = mask;
  const left = Math.floor(rect.x);
  const right = Math.ceil(rect.x + rect.w);
  const top = Math.floor(rect.y);
  const bottom = Math.ceil(rect.y + rect.h);

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      if (x < left || x >= right || y < top || y >= bottom) alpha[y * width + x] = 0;
    }
  }
}

function keepCarOnly(mask: Mask, box?: number[]) {
  const area = Array.isArray(box) && box.length === 4 ? box.map(Number) : [0, 0, 1, 1];
  const keep = keepCar(mask.grid, mask.gridW, mask.gridH, area);

  for (let i = 0; i < mask.alpha.length; i++) {
    if (!keep[mask.cellOf(i)]) mask.alpha[i] = 0;
  }
}

function findCarBounds(mask: Mask, what = 'vehicle'): Rect {
  const { alpha, width, height } = mask;
  let left = width;
  let top = height;
  let right = -1;
  let bottom = -1;

  for (let i = 0; i < alpha.length; i++) {
    if (alpha[i] > 0.1) {
      const x = i % width;
      const y = (i / width) | 0;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }

  if (right < 0) throw new Error(`No ${what} was found in the picture`);

  return { x: left, y: top, w: right - left + 1, h: bottom - top + 1 };
}

function iconLayout(frame: Rect, side: number): Layout {
  const room = Math.max(frame.w, side);
  const grown = { x: frame.x - (room - frame.w) / 2, y: frame.y - (room - frame.h) / 2, w: room, h: room };

  return { frame: grown, scale: side / room, outW: side, outH: side };
}

function layoutFor(car: Rect, look: Look | undefined, maxWidth: number, isItem = false): Layout {
  const frame = frameFor(car, look || ({ frame: 'fit', carSize: 94 } as Look), isItem);

  if (look?.frame === 'icon') return iconLayout(frame, maxWidth || 512);

  const own = look?.frame === 'custom';
  let scale: number;

  if (own) scale = look.frameW / frame.w;
  else if (look?.frame === 'fit' || !look) scale = fitScale(frame, maxWidth || 640);
  else scale = Math.min(1, (maxWidth || 640) / frame.w);

  const outW = own ? look.frameW : Math.max(1, Math.round(frame.w * scale));
  const outH = own ? look.frameH : Math.max(1, Math.round(frame.h * scale));

  return { frame, scale, outW, outH };
}

function union(a: Rect, b: Rect): Rect {
  const x = Math.min(a.x, b.x);
  const y = Math.min(a.y, b.y);

  return { x, y, w: Math.max(a.x + a.w, b.x + b.w) - x, h: Math.max(a.y + a.h, b.y + b.h) - y };
}

function cropAround(car: Rect, width: number, height: number): Rect {
  const pad = Math.round(Math.max(car.w, car.h) * 0.03);
  const right = Math.ceil(car.x + car.w) - 1;
  const bottom = Math.ceil(car.y + car.h) - 1;
  const x = Math.max(0, Math.floor(car.x) - pad);
  const y = Math.max(0, Math.floor(car.y) - pad);

  return { x, y, w: Math.min(width - 1, right + pad) - x + 1, h: Math.min(height - 1, bottom + pad) - y + 1 };
}

function unmatte(image: HTMLImageElement, mask: Mask, crop: Rect) {
  const piece = pixels(image, crop.x, crop.y, crop.w, crop.h);
  const data = piece.data.data;
  const behind = mask.backdrop;

  for (let y = 0; y < crop.h; y++) {
    for (let x = 0; x < crop.w; x++) {
      const i = (y * crop.w + x) * 4;
      const alpha = mask.alpha[(y + crop.y) * mask.width + x + crop.x];

      if (alpha <= 0) {
        data[i + 3] = 0;
        continue;
      }

      for (let n = 0; n < 3; n++) data[i + n] = toSrgbFast((toLinear[data[i + n]] - (1 - alpha) * behind[n]) / alpha);
      data[i + 3] = Math.round(alpha * 255);
    }
  }

  piece.context.putImageData(piece.data, 0, 0);

  return piece.canvas;
}

function scaleIntoFrame(piece: HTMLCanvasElement, crop: Rect, { frame, scale, outW, outH }: Layout): Surface {
  const out = blank(outW, outH);
  out.context.imageSmoothingQuality = 'high';
  out.context.drawImage(piece, (crop.x - frame.x) * scale, (crop.y - frame.y) * scale, crop.w * scale, crop.h * scale);
  return out;
}

function spansOf(count: number, offset: number, scale: number) {
  const cells = new Int32Array(count);
  const shares = new Float64Array(count);

  for (let n = 0; n < count; n++) {
    const start = (offset + n) * scale;
    cells[n] = Math.floor(start);
    shares[n] = Math.min(scale, cells[n] + 1 - start);
  }

  return { cells, shares };
}

function averageIntoFrame(source: Uint8ClampedArray, crop: Rect, mask: Mask | null, { frame, scale, outW, outH }: Layout): Surface {
  const sums = new Float32Array(outW * outH * 4);
  const columns = spansOf(crop.w, crop.x - frame.x, scale);
  const rows = spansOf(crop.h, crop.y - frame.y, scale);
  const behind = mask ? mask.backdrop : [0, 0, 0];
  let r = 0;
  let g = 0;
  let b = 0;
  let alpha = 1;

  const add = (column: number, row: number, weight: number) => {
    if (weight <= 0 || column < 0 || row < 0 || column >= outW || row >= outH) return;

    const o = (row * outW + column) * 4;
    sums[o] += r * weight;
    sums[o + 1] += g * weight;
    sums[o + 2] += b * weight;
    sums[o + 3] += alpha * weight;
  };

  for (let y = 0; y < crop.h; y++) {
    const row = rows.cells[y];
    const rowShare = rows.shares[y];
    const rowRest = scale - rowShare;

    for (let x = 0; x < crop.w; x++) {
      if (mask) alpha = mask.alpha[(y + crop.y) * mask.width + x + crop.x];
      if (alpha <= 0) continue;

      const i = (y * crop.w + x) * 4;
      const gap = 1 - alpha;
      r = clamp(toLinear[source[i]] - gap * behind[0], 0, alpha);
      g = clamp(toLinear[source[i + 1]] - gap * behind[1], 0, alpha);
      b = clamp(toLinear[source[i + 2]] - gap * behind[2], 0, alpha);

      const column = columns.cells[x];
      const columnShare = columns.shares[x];
      const columnRest = scale - columnShare;

      add(column, row, columnShare * rowShare);
      add(column + 1, row, columnRest * rowShare);
      add(column, row + 1, columnShare * rowRest);
      add(column + 1, row + 1, columnRest * rowRest);
    }
  }

  const out = blank(outW, outH);
  const image = out.context.createImageData(outW, outH);
  const data = image.data;

  for (let o = 0; o < sums.length; o += 4) {
    const cover = sums[o + 3];
    if (cover <= 0) continue;

    data[o] = toSrgbFast(sums[o] / cover);
    data[o + 1] = toSrgbFast(sums[o + 1] / cover);
    data[o + 2] = toSrgbFast(sums[o + 2] / cover);
    data[o + 3] = mask ? Math.round(Math.min(1, cover) * 255) : 255;
  }

  out.context.putImageData(image, 0, 0);

  return out;
}

function cutOut(image: HTMLImageElement, mask: Mask, crop: Rect, layout: Layout): Surface {
  if (layout.scale >= 1) return scaleIntoFrame(unmatte(image, mask, crop), crop, layout);

  return averageIntoFrame(pixels(image, crop.x, crop.y, crop.w, crop.h).data.data, crop, mask, layout);
}

function scaleWhole(image: HTMLImageElement, maxWidth: number): Surface {
  const scale = Math.min(1, (maxWidth || 640) / image.width);
  const outW = Math.round(image.width * scale);
  const outH = Math.round(image.height * scale);
  const whole = { x: 0, y: 0, w: image.width, h: image.height };

  if (scale < 1) return averageIntoFrame(pixels(image).data.data, whole, null, { frame: whole, scale, outW, outH });

  const out = blank(outW, outH);
  out.context.drawImage(image, 0, 0, outW, outH);

  return out;
}

const SHARPEST = 1.6;

function softened(data: Uint8ClampedArray, width: number, height: number) {
  const across = new Float32Array(data.length);
  const soft = new Float32Array(data.length);

  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const o = (y * width + x) * 4;
      const before = (y * width + Math.max(0, x - 1)) * 4;
      const after = (y * width + Math.min(width - 1, x + 1)) * 4;
      const cover = data[o + 3] / 255;
      const coverBefore = data[before + 3] / 255;
      const coverAfter = data[after + 3] / 255;

      for (let n = 0; n < 3; n++) {
        across[o + n] = (data[before + n] * coverBefore + data[o + n] * cover * 2 + data[after + n] * coverAfter) / 4;
      }

      across[o + 3] = (coverBefore + cover * 2 + coverAfter) / 4;
    }
  }

  for (let y = 0; y < height; y++) {
    const above = Math.max(0, y - 1) * width;
    const below = Math.min(height - 1, y + 1) * width;

    for (let x = 0; x < width; x++) {
      const o = (y * width + x) * 4;
      const up = (above + x) * 4;
      const down = (below + x) * 4;

      for (let n = 0; n < 4; n++) soft[o + n] = (across[up + n] + across[o + n] * 2 + across[down + n]) / 4;
    }
  }

  return soft;
}

const SMOOTH_UP_TO = 512;

function smoothEdges(surface: Surface, look?: Look) {
  const { width, height } = surface.canvas;
  if (look?.smooth !== 'on' || Math.max(width, height) > SMOOTH_UP_TO) return;

  const image = surface.context.getImageData(0, 0, width, height);
  const data = image.data;
  const soft = softened(data, width, height);

  for (let o = 0; o < data.length; o += 4) {
    const wider = soft[o + 3];
    if (wider <= data[o + 3] / 255) continue;

    for (let n = 0; n < 3; n++) data[o + n] = soft[o + n] / wider;
    data[o + 3] = wider * 255;
  }

  surface.context.putImageData(image, 0, 0);
}

function sharpen(surface: Surface, strength: number) {
  const amount = (clamp(strength || 0, 0, 100) / 100) * SHARPEST;
  if (amount <= 0) return;

  const { width, height } = surface.canvas;
  const image = surface.context.getImageData(0, 0, width, height);
  const data = image.data;
  const soft = softened(data, width, height);

  for (let o = 0; o < data.length; o += 4) {
    const cover = soft[o + 3];
    if (!data[o + 3] || cover <= 0) continue;

    for (let n = 0; n < 3; n++) data[o + n] += amount * (data[o + n] - soft[o + n] / cover);
  }

  surface.context.putImageData(image, 0, 0);
}

function lowestPixels(car: Uint8ClampedArray, outW: number, outH: number) {
  const bottoms = new Int32Array(outW).fill(-1);

  for (let x = 0; x < outW; x++) {
    for (let y = outH - 1; y >= 0; y--) {
      if (car[(y * outW + x) * 4 + 3] > 128) {
        bottoms[x] = y;
        break;
      }
    }
  }

  return bottoms;
}

function mirrorCars(carPixels: Uint8ClampedArray[], line: Point[], placed: Rect, look: Look, outW: number, outH: number) {
  const fade = reflectFade(placed, look);
  const start = reflectStart(look);
  const away = new Float32Array(outW * outH).fill(-1);

  return carPixels.map((source) => {
    const flipped = blank(outW, outH);
    const image = flipped.context.createImageData(outW, outH);
    const sharp = image.data;
    const firstX = Math.max(0, Math.ceil(line[0].x));
    const lastX = Math.min(outW - 1, Math.floor(line[line.length - 1].x));

    for (let x = firstX; x <= lastX; x++) {
      const ground = groundAt(line, x);

      for (let y = Math.ceil(ground); y < Math.min(outH, ground + fade); y++) {
        const from = Math.round(2 * ground - y);
        if (from < 0) continue;

        const i = (y * outW + x) * 4;
        const j = (from * outW + x) * 4;
        sharp[i] = source[j];
        sharp[i + 1] = source[j + 1];
        sharp[i + 2] = source[j + 2];
        sharp[i + 3] = source[j + 3];
        away[y * outW + x] = (y - ground) / fade;
      }
    }

    flipped.context.putImageData(image, 0, 0);

    const soft = blank(outW, outH);
    soft.context.filter = `blur(${Math.max(1, placed.h * 0.05 * ((look.reflectBlur ?? 60) / 100))}px)`;
    soft.context.drawImage(flipped.canvas, 0, 0);

    const blurred = soft.context.getImageData(0, 0, outW, outH).data;
    const out = new Uint8ClampedArray(sharp.length);

    for (let pixel = 0; pixel < away.length; pixel++) {
      const distance = away[pixel];
      if (distance < 0) continue;

      const blend = (look.reflectBlur ?? 60) > 0 ? Math.min(1, distance * 1.6) : 0;
      const i = pixel * 4;
      for (let n = 0; n < 3; n++) out[i + n] = sharp[i + n] * (1 - blend) + blurred[i + n] * blend;
      out[i + 3] = (sharp[i + 3] * (1 - blend) + blurred[i + 3] * blend) * start * reflectAt(distance);
    }

    return out;
  });
}

function stackLayers(out: Uint8ClampedArray, base: Uint8ClampedArray, stack: Uint8ClampedArray[]) {
  for (let i = 0; i < out.length; i += 4) {
    let alpha = base[i + 3] / 255;
    let r = toLinear[base[i]] * alpha;
    let g = toLinear[base[i + 1]] * alpha;
    let b = toLinear[base[i + 2]] * alpha;

    for (const layer of stack) {
      const cover = layer[i + 3] / 255;
      if (!cover) continue;

      r = toLinear[layer[i]] * cover + r * (1 - cover);
      g = toLinear[layer[i + 1]] * cover + g * (1 - cover);
      b = toLinear[layer[i + 2]] * cover + b * (1 - cover);
      alpha = cover + alpha * (1 - cover);
    }

    if (alpha > 0) {
      out[i] = toSrgbFast(r / alpha);
      out[i + 1] = toSrgbFast(g / alpha);
      out[i + 2] = toSrgbFast(b / alpha);
      out[i + 3] = Math.round(alpha * 255);
    }
  }
}

function correctPixels(data: Uint8ClampedArray, fix: Fix) {
  const colour: [number, number, number] = [0, 0, 0];

  for (let i = 0; i < data.length; i += 4) {
    if (!data[i + 3]) continue;

    for (let n = 0; n < 3; n++) colour[n] = toLinear[data[i + n]];
    correct(colour, fix);

    for (let n = 0; n < 3; n++) data[i + n] = toSrgb(colour[n]);
  }
}

function encode(canvas: HTMLCanvasElement, look?: Look, limit?: number) {
  if (look?.lossless === 'on') {
    const exact = canvas.toDataURL('image/webp', 1);
    if (!limit || imageKb(exact) <= limit) return exact;
  }

  return canvas.toDataURL('image/webp', 0.95);
}

async function composeOutput(cars: Surface[], look: Look, { car, layout, name, model, foot, width, height, limit }: Scene, fix?: Fix) {
  await Promise.all([fontsFor(look), picturesFor(look)]);

  const { frame, scale, outW, outH } = layout;
  const whole = { x: 0, y: 0, w: outW, h: outH };
  const placed = {
    x: (car.x - frame.x) * scale,
    y: (car.y - frame.y) * scale,
    w: car.w * scale,
    h: car.h * scale,
  };
  const read = (layer: Surface) => layer.context.getImageData(0, 0, outW, outH).data;
  const carPixels = cars.map(read);
  const bottoms = lowestPixels(carPixels[0], outW, outH);
  const toFrame = ([x, y]: number[]) => ({ x: (x * width - frame.x) * scale, y: (y * height - frame.y) * scale });
  const floor = Array.isArray(foot) && foot.length > 2 ? foot.map(toFrame) : undefined;
  const line = floor ? footLine(floor) : groundLine(bottoms);

  const back = blank(outW, outH);
  drawBackground(back.context, whole, look);
  drawShadow(back.context, line, placed, look, { src: cars[0].canvas, at: whole }, floor);
  drawImages(back.context, whole, look, true);
  drawTexts(back.context, whole, look, true, name, model);

  const front = blank(outW, outH);
  drawImages(front.context, whole, look, false);
  drawTexts(front.context, whole, look, false, name, model);

  const mirrors = look.reflect > 0 && line.length ? mirrorCars(carPixels, line, placed, look, outW, outH) : null;
  const backPixels = read(back);
  const frontPixels = read(front);

  return cars.map((layer, n) => {
    const stack = mirrors ? [mirrors[n], carPixels[n], frontPixels] : [carPixels[n], frontPixels];
    const out = layer.context.createImageData(outW, outH);
    stackLayers(out.data, backPixels, stack);
    if (fix) correctPixels(out.data, fix);
    layer.context.putImageData(out, 0, 0);
    return encode(layer.canvas, look, limit);
  });
}

async function cut(shots: Shots, maxWidth: number, model: string, box?: number[], foot?: number[][], limit?: number): Promise<Layers> {
  if (!shots.white) throw new Error('The white backdrop shot is missing');

  const images = await Promise.all(KEYS.map((key) => load(shots[key])));
  const white = await load(shots.white);
  const width = images[0].width;
  const height = images[0].height;
  const chosen = lookOf(model);
  const look = chosen?.look;

  const mask = buildMatte(pixels(images[0]).data.data, pixels(white).data.data, width, height, box);
  keepCarOnly(mask, box);
  dropStrays(mask);

  const seen = findCarBounds(mask);
  const car = subjectRect(look, seen, boxRect(box, width, height));
  const layout = layoutFor(car, look, maxWidth);
  const crop = cropAround(union(car, seen), width, height);
  const cars = images.map((image) => cutOut(image, mask, crop, layout));

  for (const layer of cars) {
    smoothEdges(layer, look);
    sharpen(layer, look?.sharp ?? 0);
  }

  const result = {} as Layers;
  result.fix = fixOf(look);

  const webps = !look || plain(look)
    ? cars.map((layer) => encode(layer.canvas, look, limit))
    : await composeOutput(cars, look, { car, layout, name: chosen?.name || model, model, foot, width, height, limit });

  webps.forEach((webp, n) => (result[KEYS[n]] = webp));

  return result;
}

async function keep(shots: Layers, maxWidth: number, model: string): Promise<Layers> {
  const look = lookOf(model)?.look;
  const images = await Promise.all(KEYS.map((key) => load(shots[key])));

  const canvases = images.map((image) => {
    const surface = scaleWhole(image, maxWidth);
    const { canvas, context } = surface;

    sharpen(surface, look?.sharp ?? 0);

    return { canvas, context, data: context.getImageData(0, 0, canvas.width, canvas.height) };
  });

  const [black, body, second] = canvases.map((layer) => layer.data.data);

  for (let i = 0; i < black.length; i += 4) {
    let most = 0;

    for (let n = 0; n < 3; n++) {
      most = Math.max(most, Math.abs(body[i + n] - black[i + n]), Math.abs(second[i + n] - black[i + n]));
    }

    if (most < 10) {
      for (let n = 0; n < 3; n++) body[i + n] = second[i + n] = black[i + n];
    }
  }

  const out = { fix: fixOf(look) } as Layers;

  canvases.forEach((layer, n) => {
    layer.context.putImageData(layer.data, 0, 0);
    out[KEYS[n]] = layer.canvas.toDataURL('image/webp', 0.92);
  });

  return out;
}

const nameIn = (key: string) => key.slice(key.indexOf(':') + 1);

function finish(surface: Surface, fix?: Fix, look?: Look, limit?: number) {
  if (fix) {
    const data = surface.context.getImageData(0, 0, surface.canvas.width, surface.canvas.height);
    correctPixels(data.data, fix);
    surface.context.putImageData(data, 0, 0);
  }

  return encode(surface.canvas, look, limit);
}

async function onForm(piece: Mask, worn: Uint8ClampedArray, formShot: string, formWhiteShot: string, box?: number[]) {
  const { width, height } = piece;
  const [formImage, formWhite] = await Promise.all([load(formShot), load(formWhiteShot)]);
  const form = pixels(formImage);
  const formData = form.data.data;
  const whiteData = pixels(formWhite).data.data;
  const mask = buildMatte(formData, whiteData, width, height, box, backdropByChange(formData, whiteData, width, height));

  clearRim(mask);

  for (let i = 0; i < mask.alpha.length; i++) {
    const over = piece.alpha[i];
    if (over <= 0) continue;

    const at = i * 4;
    for (let n = 0; n < 3; n++) formData[at + n] = worn[at + n] * over + formData[at + n] * (1 - over);

    mask.alpha[i] = over + mask.alpha[i] * (1 - over);
    if (mask.alpha[i] > 0.5) mask.grid[mask.cellOf(i)] = 1;
  }

  form.context.putImageData(form.data, 0, 0);
  keepCarOnly(mask, box);
  dropStrays(mask);

  return { image: await load(form.canvas.toDataURL('image/png')), mask };
}

async function cutImage(
  shots: ImageShots,
  maxWidth: number,
  key: string,
  box?: number[],
  foot?: number[][],
  limit?: number,
  crop?: boolean,
  grounded = true,
) {
  if (!shots.white) throw new Error('The white backdrop shot is missing');

  const [worn, white] = await Promise.all([load(shots.black), load(shots.white)]);
  let image = worn;
  const width = image.width;
  const height = image.height;
  const chosen = lookOf(key);
  const look = chosen?.look;
  const fix = fixOf(look);

  const blackData = pixels(image).data.data;
  const whiteData = pixels(white).data.data;
  let mask = buildMatte(blackData, whiteData, width, height, box, backdropByChange(blackData, whiteData, width, height));
  clearRim(mask);
  if (shots.bare) dropUnchanged(mask, blackData, pixels(await load(shots.bare)).data.data);
  keepCarOnly(mask, box);
  dropStrays(mask);

  if (shots.form && shots.formWhite) ({ image, mask } = await onForm(mask, blackData, shots.form, shots.formWhite, box));

  const seen = findCarBounds(mask, 'subject');
  if (Math.max(seen.w, seen.h) < SPECK_PX) throw new Error('This piece shows nothing on its own');
  const boxed = boxRect(box, width, height);
  if (crop && boxed) keepInside(mask, boxed);

  const subject = subjectRect(look, crop ? findCarBounds(mask, 'subject') : seen, boxed, false, true);
  const layout = layoutFor(subject, look, maxWidth, true);
  const around = cropAround(union(subject, seen), width, height);
  const cutout = cutOut(image, mask, around, layout);

  smoothEdges(cutout, look);
  sharpen(cutout, look?.itemSharp ?? 0);

  if (!look || plain(look)) return finish(cutout, fix, look, limit);

  const scene = { car: subject, layout, name: chosen?.name || nameIn(key), model: nameIn(key), foot, width, height, limit };
  const [webp] = await composeOutput([cutout], onFloor(look, grounded), scene, fix);

  return webp;
}

async function keepImage(shots: ImageShots, maxWidth: number, key: string) {
  const image = await load(shots.black);
  const look = lookOf(key)?.look;
  const whole = scaleWhole(image, maxWidth);

  sharpen(whole, look?.itemSharp ?? 0);

  return finish(whole, fixOf(look));
}

export async function convert(image: string, format: 'webp' | 'png') {
  if (format === 'webp') return image;

  const picture = await load(image);
  const out = blank(picture.width, picture.height);
  out.context.drawImage(picture, 0, 0);

  return out.canvas.toDataURL(`image/${format}`, 0.92);
}

export const imageKb = (image: string) => Math.round(((image.length - 23) * 3) / 4 / 1024);

const toLinear = new Float32Array(256);

for (let level = 0; level < 256; level++) {
  const srgb = level / 255;
  toLinear[level] = srgb <= 0.04045 ? srgb / 12.92 : Math.pow((srgb + 0.055) / 1.055, 2.4);
}

function toSrgb(linear: number) {
  const srgb = linear <= 0.0031308 ? linear * 12.92 : 1.055 * Math.pow(linear, 1 / 2.4) - 0.055;
  return Math.max(0, Math.min(255, Math.round(srgb * 255)));
}

const SRGB = new Uint8Array(4097);

for (let step = 0; step <= 4096; step++) SRGB[step] = toSrgb(step / 4096);

const toSrgbFast = (linear: number) => SRGB[Math.max(0, Math.min(4096, Math.round(linear * 4096)))];

function rgb(hex: string) {
  const packed = parseInt(hex.replace('#', ''), 16);
  return [toLinear[(packed >> 16) & 255], toLinear[(packed >> 8) & 255], toLinear[packed & 255]];
}

type Decoded = { images: HTMLImageElement[]; data: Uint8ClampedArray[] };

const decoded = new Map<string, Decoded>();

async function layersOf(key: string, layers: Layers) {
  const known = decoded.get(key);
  if (known) return known;

  const images = await Promise.all(KEYS.map((name) => load(layers[name])));
  const found = { images, data: images.map((image) => pixels(image).data.data) };

  if (decoded.size > 40) decoded.clear();
  decoded.set(key, found);

  return found;
}

export async function paint(
  key: string,
  layers: Layers,
  primary: string,
  secondary: string,
  format: 'webp' | 'png' = 'webp',
) {
  const found = await layersOf(key, layers);
  const base = pixels(found.images[0]);
  const out = base.data.data;
  const [black, body, second] = found.data;
  const first = rgb(primary);
  const other = rgb(secondary);
  const fix = layers.fix && corrected(layers.fix) ? layers.fix : null;
  const colour: [number, number, number] = [0, 0, 0];

  for (let i = 0; i < out.length; i += 4) {
    let most = 0;

    for (let n = 0; n < 3; n++) {
      most = Math.max(most, Math.abs(body[i + n] - black[i + n]), Math.abs(second[i + n] - black[i + n]));
    }

    for (let n = 0; n < 3; n++) {
      const dark = toLinear[black[i + n]];
      if (most < 6) colour[n] = dark;
      else colour[n] = dark + first[n] * (toLinear[body[i + n]] - dark) + other[n] * (toLinear[second[i + n]] - dark);
    }

    if (fix) correct(colour, fix);
    else if (most < 6) continue;

    out[i] = toSrgb(colour[0]);
    out[i + 1] = toSrgb(colour[1]);
    out[i + 2] = toSrgb(colour[2]);
  }

  base.context.putImageData(base.data, 0, 0);

  return {
    image: base.canvas.toDataURL(`image/${format}`, 0.92),
    width: base.canvas.width,
    height: base.canvas.height,
  };
}

export function layerKb(layers: Layers) {
  return Math.max(...KEYS.map((name) => Math.round(((layers[name].length - 23) * 3) / 4 / 1024)));
}

const fetched = new Map<string, Promise<Layers | null>>();

export function layersFor(model: string, version?: number) {
  const key = `${model}:${version ?? 0}`;
  let job = fetched.get(key);

  if (!job) {
    job = nui<{ layers?: Layers }>('layers', { model, version }, 60000).then((reply) => reply?.layers || null);
    fetched.set(key, job);
    job.then((found) => found || fetched.delete(key), () => fetched.delete(key));
  }

  return job;
}

const fetchedImages = new Map<string, Promise<string | null>>();

export function imageFor(kind: string, name: string, version?: number) {
  const key = `${kind}:${name}:${version ?? 0}`;
  let job = fetchedImages.get(key);

  if (!job) {
    job = nui<{ image?: string }>('image', { kind, name, version }, 60000).then((reply) => reply?.image || null);
    fetchedImages.set(key, job);
    job.then((found) => found || fetchedImages.delete(key));
  }

  return job;
}

export function listenForJobs() {
  listenForStill();

  addEventListener('message', (event) => {
    const request = event.data;
    if (!request || typeof request !== 'object' || typeof request.id !== 'number') return;

    const model = String(request.model || '');
    let job;

    if (request.action === 'cut') {
      const cutting = request.scene
        ? keep(request.shots, request.width, model)
        : cut(request.shots, request.width, model, request.box, request.foot, request.limit);
      job = cutting.then((layers) => ({ layers }));
    } else if (request.action === 'cutImage') {
      const cutting = request.scene
        ? keepImage(request.shots, request.width, model)
        : cutImage(request.shots, request.width, model, request.box, request.foot, request.limit, request.crop === true, request.grounded !== false);
      job = cutting.then((image) => ({ image }));
    } else if (request.action === 'grab') {
      job = grabGame().then((image) => ({ image }));
    } else if (request.action === 'seen') {
      job = Promise.resolve({ seen: preview.seen });
    } else if (request.action === 'paint') {
      job = paint(request.key, request.layers, request.primary, request.secondary).then(({ image }) => ({ image }));
    }

    if (!job) return;

    job
      .then((result) => nui('done', { ...result, id: request.id, ok: true }))
      .catch((error: Error) => nui('done', { id: request.id, ok: false, error: error.message }));
  });
}

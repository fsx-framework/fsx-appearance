// SPDX-License-Identifier: Apache-2.0
// Takes a picture of a piece of clothing out of the game's own frame: the
// client script stands the piece before a wall, once green and once pink.
// What is the same in both frames is the piece, whatever its colour.
// FiveM hands the frame to a WebGL texture whose wrapping is set in exactly
// this order, with texParameterf.

const VERTEX = 'attribute vec2 p; varying vec2 t; void main() { gl_Position = vec4(p, 0.0, 1.0); t = p * 0.5 + 0.5; }';
const FRAGMENT = 'varying highp vec2 t; uniform sampler2D s; void main() { gl_FragColor = texture2D(s, t); }';

function stage(width, height) {
  const canvas = document.createElement('canvas');
  Object.assign(canvas, { width, height });
  const gl = canvas.getContext('webgl', { antialias: false, depth: false, stencil: false, alpha: false, preserveDrawingBuffer: true });
  if (!gl) return null;
  const program = gl.createProgram();
  for (const [type, text] of [[gl.VERTEX_SHADER, VERTEX], [gl.FRAGMENT_SHADER, FRAGMENT]]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, text);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  gl.useProgram(program);
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(4));
  for (const [name, value] of [
    [gl.TEXTURE_MAG_FILTER, gl.NEAREST], [gl.TEXTURE_MIN_FILTER, gl.NEAREST], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE],
    [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.MIRRORED_REPEAT], [gl.TEXTURE_WRAP_T, gl.REPEAT], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE],
  ]) gl.texParameterf(gl.TEXTURE_2D, name, value);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
  const at = gl.getAttribLocation(program, 'p');
  gl.enableVertexAttribArray(at);
  gl.vertexAttribPointer(at, 2, gl.FLOAT, false, 0, 0);
  gl.viewport(0, 0, width, height);
  return { canvas, draw: () => gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4) };
}

const WALL = 330; // how much the wall differs between the frames, at least

/** How much two pixels at `i` differ the way the wall does. */
const turned = (green, pink, i) => pink[i] - green[i] + green[i + 1] - pink[i + 1] + pink[i + 2] - green[i + 2];

/** The colour of the wall in both frames, from every 13th pixel, or null when
 * they show none. */
function wallOf(green, pink) {
  const sum = [0, 0, 0, 0, 0, 0];
  let n = 0;
  for (let i = 0; i < green.length; i += 52) {
    if (turned(green, pink, i) > WALL) {
      for (let c = 0; c < 3; c += 1) {
        sum[c] += green[i + c];
        sum[c + 3] += pink[i + c];
      }
      n += 1;
    }
  }
  return n ? sum.map((v) => v / n) : null;
}

/** The piece without the wall, out of the same frame before the green and the
 * pink wall. Changes `green` (RGBA); false when there is no wall. */
export function cutOut(green, pink) {
  const wall = wallOf(green, pink);
  if (!wall) return false;
  const whole = turned(wall.slice(0, 3), wall.slice(3), 0);
  for (let i = 0; i < green.length; i += 4) {
    const through = turned(green, pink, i) / whole;
    if (through > 0.94) green.fill(0, i, i + 4);
    else if (through > 0.06) {
      // The edge, or cloth one can see through: without the wall behind it.
      const solid = 1 - through;
      for (let c = 0; c < 3; c += 1) green[i + c] = (green[i + c] + pink[i + c] - through * (wall[c] + wall[c + 3])) / (2 * solid);
      green[i + 3] = 255 * solid;
    }
  }
  return true;
}

/** The box of what is there as [left, top, right, bottom], or null. */
export function boxOf(pixels, side) {
  const box = [side, side, -1, -1];
  for (let i = 3; i < pixels.length; i += 4) {
    if (pixels[i] > 128) {
      const [x, y] = [((i - 3) / 4) % side, Math.floor(i / 4 / side)];
      box[0] = Math.min(box[0], x);
      box[1] = Math.min(box[1], y);
      box[2] = Math.max(box[2], x);
      box[3] = Math.max(box[3], y);
    }
  }
  return box[2] - box[0] < 6 || box[3] - box[1] < 6 ? null : box;
}

let made = null;
let cut = null;

const frames = (n) => new Promise((resolve) => {
  const next = (left) => (left ? requestAnimationFrame(() => next(left - 1)) : resolve());
  next(n);
});

/** Whether two frames show the same: a few pixels always differ. */
export function alike(a, b) {
  if (!a || a.length !== b.length) return false;
  let off = 0;
  // Every 7th pixel is enough.
  for (let i = 0; i < a.length; i += 28) {
    if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 60) off += 1;
  }
  return off < a.length / 28 / 400;
}

/** Whether the rim of a frame shows the pink wall rather than the green. */
export function isPink(pixels, side) {
  let pink = 0;
  for (let n = 0; n < side; n += 5) {
    for (const at of [n, (side - 1) * side + n, n * side, n * side + side - 1]) {
      const [r, g, b] = [pixels[at * 4], pixels[at * 4 + 1], pixels[at * 4 + 2]];
      pink += Math.sign(Math.trunc((Math.min(r, b) - g) / 100)) - Math.sign(Math.trunc((g - Math.max(r, b)) / 100));
    }
  }
  return pink > 0;
}

/** The middle of the game's frame before one of the walls, once it stands
 * still. */
async function still(side, pink) {
  let last = null;
  for (let i = 0; i < 16; i += 1) {
    // The frame is that of the game after the next one of the page.
    await frames(2);
    made.draw();
    const ctx = cut.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(made.canvas, (innerWidth - side) / 2, (innerHeight - side) / 2, side, side, 0, 0, side, side);
    const image = ctx.getImageData(0, 0, side, side);
    if (isPink(image.data, side) === pink) {
      if (alike(last?.data, image.data)) return image;
      last = image;
    }
  }
  return last;
}

let behind = false; // whether the wall is pink now

/** The piece before both walls, cut out. `setWall(pink)` changes the wall. */
async function shoot(side, setWall) {
  const first = await still(side, behind);
  behind = !behind;
  await setWall(behind);
  const second = await still(side, behind);
  if (!first || !second) return null;
  const [green, pink] = behind ? [first, second] : [second, first];
  return cutOut(green.data, pink.data) ? green : null;
}

/** Take away what is outside `keep`: [left, top, right, bottom] in pixels. */
export function clearAround(pixels, side, [left, top, right, bottom]) {
  const whole = new Uint32Array(pixels.buffer);
  const within = (v) => Math.min(side, Math.max(0, v));
  for (let y = 0; y < side; y += 1) {
    const row = y * side;
    if (y < top || y >= bottom) whole.fill(0, row, row + side);
    else {
      whole.fill(0, row, row + within(left));
      whole.fill(0, row + within(right), row + side);
    }
  }
}

/** First and last place of a count per row or column, without the outer
 * hundredth on each side: single pixels far away are noise. */
function ends(counts, total) {
  const drop = Math.floor(total / 100);
  let [from, to] = [0, counts.length - 1];
  for (let n = counts[from]; n <= drop && from < to; n += counts[from]) from += 1;
  for (let n = counts[to]; n <= drop && to > from; n += counts[to]) to -= 1;
  return [from, to];
}

/** How much of a mask there is, the box around it as [left, top, right,
 * bottom], and its longer side. */
function extent(mask, side) {
  let count = 0;
  const [columns, rows] = [new Uint32Array(side), new Uint32Array(side)];
  for (let n = 0; n < mask.length; n += 1) {
    if (mask[n]) {
      count += 1;
      columns[n % side] += 1;
      rows[Math.floor(n / side)] += 1;
    }
  }
  if (!count) return { count, size: 0, box: null };
  const [[left, right], [top, bottom]] = [ends(columns, count), ends(rows, count)];
  return { count, size: Math.max(right - left, bottom - top) + 1, box: [left, top, right, bottom] };
}

/** Where two cut out pictures differ clearly, as `extent` has it. `solid` is
 * the same without the pixels that have one beside them that does not. */
export function difference(a, b, side) {
  const mask = new Uint8Array(side * side);
  for (let i = 0; i < a.length; i += 4) {
    if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) + Math.abs(a[i + 3] - b[i + 3]) > 90) mask[i / 4] = 1;
  }
  const inner = mask.map((on, n) => on & mask[n - 1] & mask[n + 1] & mask[n - side] & mask[n + side]);
  return { ...extent(mask, side), solid: extent(inner, side) };
}

/** Whether a difference is nothing to wear: noise along the edges, or the
 * speck or small filled square that the game has for "nothing". */
export function isEmpty({ count, size, solid }, side) {
  const noise = (side * side) / 6000;
  if (count < noise || (count < noise * 3 && count < size * size * 0.02 && solid.count * 10 < count)) return true;
  if (size < side / 30) return true;
  // The square is nearly all there is, whatever flickers around it.
  return solid.size < side / 12 && solid.count > solid.size ** 2 * 0.85 && count < (solid.size + 2) ** 2 * 1.4;
}

/** The square to show of a small piece: around `box`, inside the frame. */
export function closeUp(box, side) {
  const long = Math.max(box[2] - box[0], box[3] - box[1]) + 1;
  const edge = Math.round(Math.max(long * 1.4, side / 6));
  const start = (from, to) => Math.max(0, Math.min(side - edge, Math.round((from + to + 1 - edge) / 2)));
  const [x, y] = [start(box[0], box[2]), start(box[1], box[3])];
  return [x, y, x + edge - 1, y + edge - 1];
}

/** The crops of the ears that wear something: squares of one size around each
 * piece, or with two of them halves, wide enough for both. */
export function earBoxes(boxes, side) {
  const wide = Math.max(...boxes.map((b) => b[2] - b[0] + 1));
  const high = Math.max(...boxes.map((b) => b[3])) - Math.min(...boxes.map((b) => b[1])) + 1;
  const h = Math.min(side, Math.round(Math.max(high * 1.3, wide * 1.3 * boxes.length, side / 4.5)));
  const w = Math.round(h / boxes.length);
  const start = (from, to, edge) => Math.max(0, Math.min(side - edge, Math.round((from + to + 1 - edge) / 2)));
  // Both at the same height.
  const y = start(Math.min(...boxes.map((b) => b[1])), Math.max(...boxes.map((b) => b[3])), h);
  return boxes.map((b) => [start(b[0], b[2], w), y, w, h]);
}

// Where things hang on the ears, as shares of the frame, from both sides. The
// rest of the head moves a little.
const EARS = [null, [0.34, 0.27, 0.62, 0.76], [0.38, 0.27, 0.66, 0.76]];
const without = {}; // the bare ped, from each view
let held = null; // the first ear

function painter(size) {
  const out = document.createElement('canvas');
  Object.assign(out, { width: size, height: size });
  const paint = out.getContext('2d');
  paint.imageSmoothingQuality = 'high';
  return [paint, () => out.toDataURL('image/webp', 0.85).split(',')[1] ?? ''];
}

/** The picture of what is in one ear or in both, after the second ear. */
function bothEars(image, change, ear, size, side) {
  let now = null;
  // Light on the skin changes thin lines only.
  if (change.count >= 40 && change.solid.count >= 4) {
    const canvas = Object.assign(document.createElement('canvas'), { width: side, height: side });
    canvas.getContext('2d').putImageData(image, 0, 0);
    now = { canvas, box: change.solid.box };
  }
  if (ear === 1) {
    held = now;
    return { picture: '' };
  }
  const worn = [held, now].filter(Boolean);
  held = null;
  if (!worn.length) return { picture: '' };
  const [paint, encode] = painter(size);
  const gap = worn.length > 1 ? 4 : 0;
  earBoxes(worn.map((e) => e.box), side).forEach(([x, y, w, h], at) => {
    const across = size / worn.length;
    const cutOff = (gap / 2) * (w / across);
    paint.drawImage(worn[at].canvas, x + at * cutOff, y, w - cutOff, h, at * (across + gap / 2), 0, across - gap / 2, size);
  });
  return { picture: encode() };
}

/** `{ picture }`: a square of `size` pixels as base64 webp, '' when the frame
 * shows no piece, none when it could not be taken. `few` says that little is
 * different from the bare ped. A `face` moves a little even so.
 * `setWall(pink)` changes the wall behind it. `keep` is what belongs to it, as
 * shares of the screen. `ear` 1 and 2 are the two views of one piece; the
 * second gives the picture. With `bare` the frame is kept to compare with. */
export async function grab({ size = 128, keep = [0, 0, 1, 1], ear = 0, bare = false, face = false }, setWall) {
  made ??= stage(innerWidth, innerHeight);
  if (!made) return {};
  const side = Math.min(innerWidth, innerHeight);
  cut ??= Object.assign(document.createElement('canvas'), { width: side, height: side });
  if (bare) {
    behind = false;
    await setWall(false);
  }
  const image = await shoot(side, setWall);
  if (!image) return {};
  const across = (v) => Math.round(v * innerWidth - (innerWidth - side) / 2);
  const down = (v) => Math.round(v * innerHeight - (innerHeight - side) / 2);
  const seen = ear ? image.data.slice() : image.data;
  clearAround(seen, side, ear ? EARS[ear].map((v) => Math.round(v * side)) : [across(keep[0]), down(keep[1]), across(keep[2]), down(keep[3])]);
  if (bare) {
    without[ear] = seen.slice();
    return { picture: '' };
  }
  const change = without[ear] && difference(without[ear], seen, side);
  if (ear) return change ? bothEars(image, change, ear, size, side) : {};
  const few = Boolean(face && change && change.count < (side * side) / 200);
  if (change && (isEmpty(change, side) || (face && change.count < (side * side) / 1500))) return { picture: '', few };
  let box = boxOf(image.data, side);
  if (!box) return { picture: '' };
  // What is seen from near can be very small.
  if (change && change.size < side / 6) box = closeUp(change.box, side);
  const [w, h] = [box[2] - box[0] + 1, box[3] - box[1] + 1];
  // The game has pieces that are nothing but a speck.
  if (Math.max(w, h) < side / 90) return { picture: '' };
  cut.getContext('2d', { willReadFrequently: true }).putImageData(image, 0, 0);
  const scale = (size * 0.94) / Math.max(w, h);
  const [paint, encode] = painter(size);
  paint.drawImage(cut, box[0], box[1], w, h, (size - w * scale) / 2, (size - h * scale) / 2, w * scale, h * scale);
  return { picture: encode(), few };
}

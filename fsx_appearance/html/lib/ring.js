// SPDX-License-Identifier: Apache-2.0
// The geometry of the clothing wheel: its parts as paths, and which one the
// mouse is on. The first part stands at the top, the rest follow clockwise.
// Pure.

// inner to outer is a piece, from edge on it is darker. The round buttons
// stand at `button`, and the wheel ends at `rim`. `gap`: between two pieces.
export const RING = Object.freeze({ inner: 118, edge: 225, outer: 232, button: 252, rim: 270, gap: 3.4 });

const TURN = 360;
const at = (radius, degrees) => {
  const a = ((degrees - 90) * Math.PI) / 180;
  return [radius * Math.cos(a), radius * Math.sin(a)];
};
const text = (v) => v.toFixed(2);

/** A part of a ring from `from` to `to`, in degrees, with half of `gap` left
 * free on both sides: the same width all the way out. */
export function arc(inner, outer, from, to, gap = 0) {
  const big = to - from > 180 ? 1 : 0;
  const [far, near] = [outer, inner].map((radius) => (Math.asin(gap / 2 / radius) * 180) / Math.PI);
  const [a, b, c, d] = [at(outer, from + far), at(outer, to - far), at(inner, to - near), at(inner, from + near)].map((p) => p.map(text).join(' '));
  return `M${a}A${outer} ${outer} 0 ${big} 1 ${b}L${c}A${inner} ${inner} 0 ${big} 0 ${d}Z`;
}

/** The parts of a wheel with `count` pieces: { piece, edge, x, y, bx, by },
 * the last four for the middle of the piece and of its round button. */
export function parts(count, ring = RING) {
  const step = TURN / count;
  return Array.from({ length: count }, (_, i) => {
    const [from, to] = [(i - 0.5) * step, (i + 0.5) * step];
    const [x, y] = at((ring.inner + ring.edge) / 2, i * step);
    const [bx, by] = at(ring.button, i * step);
    return { piece: arc(ring.inner, ring.outer, from, to, ring.gap), edge: arc(ring.edge, ring.outer, from, to, ring.gap), x, y, bx, by };
  });
}

/** Where the mouse is, from the middle of the wheel: { on, index }. `on` is
 * middle, piece, rim or out. */
export function hit(dx, dy, count, ring = RING) {
  const far = Math.hypot(dx, dy);
  if (far < ring.inner) return { on: 'middle', index: -1 };
  if (far > ring.rim) return { on: 'out', index: -1 };
  const degrees = ((Math.atan2(dy, dx) * 180) / Math.PI + 90 + TURN) % TURN;
  return { on: far > ring.outer ? 'rim' : 'piece', index: Math.round(degrees / (TURN / count)) % count };
}

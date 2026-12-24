// SPDX-License-Identifier: Apache-2.0
// The rows of the tabs and of the settings: slider, switch, picks, steps,
// colours and the square for two features. Each calls `change(value)`.

import { rangeFill } from 'fsx-lib/lib/meter.js';
import { hold, release } from '../lib/hold.js';
import { icon } from './icons.js';
import { button, part } from './state.js';

export function slider({ label, value, min, max, step = 1, unit = '', shown = String, change }) {
  const row = part('label', 'set');
  const [out, input] = [part('output'), part('input', 'fsx-range')];
  Object.assign(input, { type: 'range', min, max, step });
  input.value = value;
  const show = () => {
    out.textContent = `${shown(input.value)}${unit}`;
    input.style.setProperty('--fill', String(rangeFill(Number(input.value), min, max)));
  };
  input.addEventListener('input', () => {
    show();
    change(Number(input.value));
  });
  show();
  row.append(part('span', '', label), out, input);
  return row;
}

export function toggle({ label, value, change }) {
  const [row, input] = [part('label', 'set'), part('input', 'switch')];
  input.type = 'checkbox';
  input.checked = value === true;
  input.addEventListener('change', () => change(input.checked));
  row.append(part('span', '', label), input);
  return row;
}

/** Buttons of which one is pressed. `options`: `{ value, label, colour }`. */
export function picks({ label, value, options, change }) {
  const [row, list] = [part('div', 'set set-wide'), part('div', 'picks')];
  list.setAttribute('role', 'group');
  list.setAttribute('aria-label', label);
  const buttons = options.map((o) => {
    const node = button(o.colour ? 'pick swatch' : 'pick', o.label, () => {
      for (const b of buttons) b.setAttribute('aria-pressed', String(b === node));
      change(o.value);
    });
    if (o.colour) {
      node.style.background = o.colour;
      node.setAttribute('aria-label', o.colour);
    }
    node.setAttribute('aria-pressed', String(o.value === value));
    return node;
  });
  list.append(...buttons);
  if (label) row.append(part('span', '', label));
  row.append(list);
  return row;
}

/** An arrow that repeats while it is held. */
function arrow(name, label, act) {
  const node = button('', undefined, (event) => { if (event.detail === 0) act(); }); // the keyboard
  node.addEventListener('pointerdown', (event) => { if (event.button === 0) hold(act); });
  node.addEventListener('pointerleave', release);
  node.setAttribute('aria-label', label);
  node.append(icon(name));
  return node;
}

/** One value after the other: `move(by)` returns the new text to show. */
export function steps({ label, text, move }) {
  const [row, box, out] = [part('div', 'set'), part('div', 'step'), part('output', '', text)];
  const go = (by) => () => { out.textContent = move(by); };
  box.append(arrow('left', `${label} -`, go(-1)), out, arrow('right', `${label} +`, go(1)));
  row.append(part('span', '', label), box);
  return row;
}

/** Many small colours: `colours` in order, `value` the number of one. */
export function shades({ label, value, colours, change }) {
  const [row, grid] = [part('div', 'set set-wide'), part('div', 'shades')];
  const buttons = colours.map((colour, i) => {
    const node = button('', undefined, () => {
      for (const b of buttons) b.setAttribute('aria-pressed', String(b === node));
      change(i);
    });
    node.style.background = colour;
    node.setAttribute('aria-label', `${label} ${i + 1}`);
    node.setAttribute('aria-pressed', String(i === value));
    return node;
  });
  grid.append(...buttons);
  row.append(part('span', '', label), grid);
  return row;
}

/** A square for two values from -100 to 100. `values` is [across, down];
 * `change([x, y])`. The arrow keys move it, a double click centres it. */
export function pad({ label, ends, values, change }) {
  const box = part('div', 'pad');
  const field = part('div', 'pad-field');
  const dot = part('i', 'pad-dot');
  let at = [...values];
  const out = part('output', '');
  field.tabIndex = 0;
  field.setAttribute('role', 'slider');
  field.setAttribute('aria-label', label);
  const draw = () => {
    dot.style.transform = `translate(${(at[0] / 200) * field.clientWidth}px, ${(at[1] / 200) * field.clientHeight}px)`;
    out.textContent = at[0] || at[1] ? `${at[0]} · ${at[1]}` : '';
    field.setAttribute('aria-valuetext', `${at[0]}, ${at[1]}`);
  };
  const move = (x, y) => {
    const to = [x, y].map((v) => Math.max(-100, Math.min(100, Math.round(v))));
    if (to[0] === at[0] && to[1] === at[1]) return;
    at = to;
    draw();
    change(at);
  };
  const follow = (event) => {
    const r = field.getBoundingClientRect();
    move(((event.clientX - r.left) / r.width) * 200 - 100, ((event.clientY - r.top) / r.height) * 200 - 100);
  };
  field.addEventListener('pointerdown', (event) => {
    field.setPointerCapture(event.pointerId);
    follow(event);
  });
  field.addEventListener('pointermove', (event) => { if (field.hasPointerCapture(event.pointerId)) follow(event); });
  field.addEventListener('dblclick', () => move(0, 0));
  field.addEventListener('keydown', (event) => {
    const by = { ArrowLeft: [-5, 0], ArrowRight: [5, 0], ArrowUp: [0, -5], ArrowDown: [0, 5] }[event.key];
    if (!by) return;
    event.preventDefault();
    event.stopPropagation();
    move(at[0] + by[0], at[1] + by[1]);
  });
  const names = part('span', 'pad-name', label);
  names.append(out);
  field.append(...ends.map((text, i) => part('small', `pad-end pad-${'lrtb'[i]}`, text)), dot);
  box.append(names, field);
  requestAnimationFrame(draw);
  return box;
}

/** A heading between rows. */
export const heading = (text) => part('h3', '', text);

/** A small button with an icon, and what it does as its label. */
export function iconButton(name, label, act, className = 'mini') {
  const node = button(className, undefined, act);
  node.append(icon(name));
  node.setAttribute('aria-label', label);
  node.title = label;
  return node;
}

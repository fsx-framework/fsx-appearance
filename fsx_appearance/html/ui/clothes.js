// SPDX-License-Identifier: Apache-2.0
// The clothes tab: the pieces, a grid of one of them, and its colours.

import { post } from 'fsx-lib/lib/nui.js';
import { awayOf, drawablesOf, findIn, hasPictures, numbersOf, PIECES, pictureOf, slotOf, VIEW } from '../lib/look.js';
import { T } from '../lib/texts.js';
import { iconButton } from './controls.js';
import { makeGrid, priceTag } from './grid.js';
import { icon } from './icons.js';
import { copyCode, pasteCode } from './person.js';
import { button, change, part, S, sound, view } from './state.js';

const C = { piece: 'top', data: { count: 0, hidden: [], sets: [] }, set: null, grid: null, tones: null, chips: null, field: null, asked: 0 };

const slot = (name) => slotOf(name, S.info.ids);

/** What the character has on as `name`: [drawable, texture]. */
function worn(name) {
  const [group, id] = slot(name) ?? [];
  return S.look[group]?.[id] ?? [group === 'props' ? -1 : 0, 0];
}

/** The number that stands for nothing, or null. */
function noneOf(name) {
  if (slot(name)?.[0] === 'props') return -1;
  return S.info.bare?.[name] ?? null;
}

function wear(name, drawable, texture = 0) {
  const [group, id] = slot(name);
  return change({ ...S.look, [group]: { ...S.look[group], [id]: [drawable, texture] } }, { fit: name === 'top' });
}

const list = (v) => (Array.isArray(v) ? v : []);

/** The colour a piece starts with: not all have a texture for 0. */
const startOf = (data, drawable) => data.first?.[drawable] ?? 0;

/** The colours of the piece that is on. `picked`: it was chosen now. */
async function drawTones(picked = false) {
  const [drawable, texture] = worn(C.piece);
  const mine = (C.asked += 1);
  const reply = drawable < 0 ? { textures: [] } : await post('textures', { piece: C.piece, drawable });
  if (mine !== C.asked || !C.tones) return;
  const all = list(reply.textures);
  C.tones.hidden = all.length < 2;
  C.tones.replaceChildren(...all.map((t, i) => {
    const node = button('tone', String(S.settings.game ? t : i + 1), () => {
      sound('tick');
      wear(C.piece, drawable, t);
      for (const other of C.tones.children) other.setAttribute('aria-pressed', String(other === node));
    });
    node.setAttribute('aria-pressed', String(t === texture));
    return node;
  }));
  // A piece can be limited to some colours: start with one that is allowed.
  // What the character has on already stays.
  if (picked && all.length && !all.includes(texture)) wear(C.piece, drawable, all[0]).then(drawTones);
}

/** The tile of what is on. What shows nothing has none, that is "none". */
function chosen() {
  const [drawable] = worn(C.piece);
  return awayOf([], S.info.pictures, ...slot(C.piece)).includes(drawable) ? noneOf(C.piece) ?? drawable : drawable;
}

function fill() {
  const none = noneOf(C.piece);
  const text = C.field.value.replace(/\D/g, '');
  const hidden = awayOf(C.data.hidden, S.info.pictures, ...slot(C.piece));
  const all = drawablesOf({ count: C.data.count, hidden }).filter((n) => n !== none);
  const numbers = numbersOf(all, S.settings.game);
  const shown = findIn(numbers, C.set, text);
  C.grid.show(none !== null && !text && !C.set ? [none, ...shown] : shown, chosen(), numbers);
}

function pickDrawable(n) {
  sound('tick');
  wear(C.piece, n, startOf(C.data, n));
  C.grid.choose(n);
  drawTones(true);
}

function drawSets() {
  const sets = list(C.data.sets);
  C.sets.hidden = sets.length === 0;
  C.sets.replaceChildren(...(sets.length ? [{ label: T('look.all'), drawables: null }, ...sets] : []).map((s) => {
    const node = button('pick', s.label, () => {
      C.set = s.drawables;
      for (const other of C.sets.children) other.setAttribute('aria-pressed', String(other === node));
      fill();
    });
    node.setAttribute('aria-pressed', String(C.set === s.drawables));
    return node;
  }));
}

async function openPiece(name, look = true) {
  C.piece = name;
  C.set = null;
  C.field.value = '';
  for (const node of C.chips.children) node.setAttribute('aria-selected', String(node.dataset.piece === name));
  if (look) view(VIEW[name], name === 'bag');
  const pictures = S.info.pictures;
  const grid = makeGrid({
    columns: hasPictures(pictures, ...slot(name)) ? 4 : 5,
    sign: name, none: noneOf(name), pick: pickDrawable,
    picture: (n) => pictureOf(pictures, ...slot(name), n),
    tag: (n) => priceTag(C.data.tags, n),
  });
  C.grid.node.replaceWith(grid.node);
  C.grid = grid;
  const reply = await post('piece', { piece: name });
  if (C.piece !== name || !reply.ok) return;
  C.data = reply;
  drawSets();
  fill();
  drawTones();
}

/** Something else of the look changed the clothes. */
export function refreshClothes() {
  if (!C.grid || S.tab !== 'clothes') return;
  C.grid.choose(chosen());
  drawTones();
}

/** A random outfit of what the player may wear. */
export async function randomClothes() {
  sound('swap');
  let look = S.look;
  for (const [name, chance] of [['top', 1], ['undershirt', 1], ['legs', 1], ['shoes', 1], ['hat', 0.35], ['glasses', 0.35]]) {
    const at = slot(name);
    const reply = await post('piece', { piece: name });
    if (!reply.ok || !at) continue;
    const all = drawablesOf({ count: reply.count, hidden: awayOf(reply.hidden, S.info.pictures, ...at) });
    const n = all.length && Math.random() < chance ? all[Math.floor(Math.random() * all.length)] : noneOf(name) ?? 0;
    const shades = n < 0 ? {} : await post('textures', { piece: name, drawable: n });
    const tones = list(shades.textures);
    look = { ...look, [at[0]]: { ...look[at[0]], [at[1]]: [n, tones.length ? tones[Math.floor(Math.random() * tones.length)] : 0] } };
  }
  await change(look, { fit: true });
  refreshClothes();
}

export const clothesTools = () => [
  iconButton('dice', T('look.random'), randomClothes),
  iconButton('copy', T('code.copyclothes'), () => copyCode('clothes', S.look)),
  iconButton('paste', T('code.paste'), () => pasteCode(refreshClothes)),
];

export function clothesTab() {
  const box = part('div', 'wardrobe');
  C.chips = part('div', 'pieces');
  C.chips.setAttribute('role', 'tablist');
  const names = PIECES.filter((name) => slot(name) && (S.info.counts?.[name] ?? 0) > (S.body ? 0 : 1));
  C.chips.append(...names.map((name) => {
    const node = button('piece', undefined, () => {
      sound('tick');
      openPiece(name);
    });
    node.append(icon(name), part('span', '', T(`piece.${name}`)));
    node.dataset.piece = name;
    node.setAttribute('role', 'tab');
    return node;
  }));
  C.sets = part('div', 'picks');
  C.sets.hidden = true;
  C.field = part('input', 'search');
  Object.assign(C.field, { type: 'text', inputMode: 'numeric', maxLength: 5, placeholder: T('look.number'), spellcheck: false });
  C.field.addEventListener('input', fill);
  C.grid = makeGrid({ sign: 'top', pick: pickDrawable });
  C.tones = part('div', 'tones scroll');
  C.tones.hidden = true;
  const bar = part('div', 'bar');
  bar.append(C.field, C.sets);
  box.append(C.chips, bar, C.grid.node, C.tones);
  if (names.length) openPiece(names.includes(C.piece) ? C.piece : names[0]);
  return box;
}

/** The arrow keys: the next piece, or its next colour. */
export function clothesKey(event) {
  const across = { ArrowLeft: -1, ArrowRight: 1 }[event.key];
  if (across) {
    const n = C.grid.step(across);
    if (n !== null) pickDrawable(n);
    return true;
  }
  const down = { ArrowUp: -1, ArrowDown: 1 }[event.key];
  if (!down) return false;
  const all = [...C.tones.children];
  if (C.tones.hidden || !all.length) return true;
  const at = all.findIndex((node) => node.getAttribute('aria-pressed') === 'true');
  all[(at + down + all.length) % all.length].click();
  return true;
}

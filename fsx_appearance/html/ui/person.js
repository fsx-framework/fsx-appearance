// SPDX-License-Identifier: Apache-2.0
// The tabs of the body: other bodies, parents, face, hair, make-up, skin.

import { post } from 'fsx-lib/lib/nui.js';
import { whenReleased } from '../lib/hold.js';
import { complete, codeOf, codeProblem, decode, EVERYONE, EYES, get, headOf, LINES, next, overlaysOf, PADS, PARENTS, put, surprise, withCode } from '../lib/look.js';
import { patient } from '../lib/patient.js';
import { problemOf, T } from '../lib/texts.js';
import { heading, iconButton, pad, picks, shades, slider, steps, toggle } from './controls.js';
import { makeGrid, priceTag } from './grid.js';
import { awayOf, drawablesOf, hasPictures, numbersOf, pictureOf } from '../lib/look.js';
import { ask, button, change, part, S, say, sound, takeBody, view } from './state.js';

const set = (path, value) => change(put(S.look, path, value));
const value = (path) => get(S.look, path);

/** A list of rows that scrolls. */
export function rows(...nodes) {
  const box = part('div', 'rows scroll');
  box.append(...nodes.flat().filter(Boolean));
  return box;
}

const range = (label, path, min, max, shown) => slider({ label, value: value(path) ?? 0, min, max, shown, change: (v) => set(path, v) });

/** Arrows through the numbers `min` to `max`; -1 is none. */
function numbers(label, path, min, max, after, name = (v) => (v < 0 ? T('look.none') : `${v + 1} / ${max + 1}`)) {
  return steps({
    label, text: name(value(path) ?? min),
    move: (by) => {
      const to = next(value(path) ?? min, by, min, max);
      set(path, to);
      if (after) after();
      return name(to);
    },
  });
}

// ------------------------------------------------------------ other bodies

async function become(model, refresh) {
  if (model === S.look.model) return;
  const reply = await post('body', { model });
  if (!reply.ok || !reply.look) return say(problemOf('NO_MODEL'), true);
  S.worn = {};
  takeBody(reply);
  sound('swap');
  refresh();
}

export function bodyTab(refresh) {
  const peds = Array.isArray(S.info.peds) ? S.info.peds : S.peds;
  const two = part('div', 'bodies');
  for (const [model, text] of [['mp_f_freemode_01', 'look.female'], ['mp_m_freemode_01', 'look.male']]) {
    if (Array.isArray(S.bodies) && !S.bodies.includes(model)) continue;
    const node = button('body-card', T(text), () => become(model, refresh));
    node.setAttribute('aria-pressed', String(S.look.model === model));
    two.append(node);
  }
  if (!peds.length) return rows(two);
  const list = part('div', 'names');
  const field = part('input', 'search');
  Object.assign(field, { type: 'text', placeholder: T('look.search'), spellcheck: false });
  const fill = () => {
    const text = field.value.trim().toLowerCase();
    const found = peds.filter((name) => name.includes(text)).slice(0, 150);
    list.replaceChildren(...found.map((name) => {
      const node = button('name', name, () => become(name, refresh));
      node.setAttribute('aria-pressed', String(name === S.look.model));
      return node;
    }));
  };
  field.addEventListener('input', fill);
  fill();
  return rows(two, heading(T('look.peds')), field, list);
}

// ------------------------------------------------------------ parents

/** The faces of one parent in a row to scroll. */
function faces(kind, path) {
  const box = part('div', 'family');
  const name = part('b');
  const line = part('div', 'faces');
  const draw = () => {
    const now = value(path);
    name.textContent = PARENTS[kind].find((p) => p.value === now)?.label ?? '';
    for (const node of line.children) node.setAttribute('aria-pressed', String(Number(node.dataset.value) === now));
  };
  line.append(...PARENTS[kind].map((p) => {
    const node = button('portrait', undefined, () => {
      sound('tick');
      set(path, p.value);
      draw();
    });
    const img = part('img');
    img.alt = '';
    img.loading = 'lazy';
    patient(img, `https://nui-img/char_creator_portraits/${p.picture}`, () => img.replaceWith(part('i', '', p.label[0])));
    node.append(img);
    node.dataset.value = String(p.value);
    node.setAttribute('aria-label', p.label);
    node.title = p.label;
    return node;
  }));
  let owed = 0; // of the wheel, until it makes a whole face
  line.addEventListener('wheel', (event) => {
    owed += event.deltaY / 50;
    const by = Math.trunc(owed);
    owed -= by;
    line.scrollLeft += by * (line.children[1].offsetLeft - line.children[0].offsetLeft);
  }, { passive: true });
  const title = part('span', 'family-name', T(`look.${kind}`));
  title.append(name);
  box.append(title, line);
  draw();
  requestAnimationFrame(() => {
    const node = line.querySelector('[aria-pressed="true"]');
    if (node) line.scrollLeft = node.offsetLeft - line.clientWidth / 2 + node.clientWidth / 2;
  });
  return box;
}

const between = (v) => (Number(v) === 50 ? '50 : 50' : T(Number(v) > 50 ? 'look.father' : 'look.mother'));

function person(label, path, fallback) {
  const at = () => Math.max(0, EVERYONE.findIndex((p) => p.value === (value(path) ?? value(fallback))));
  return steps({
    label, text: EVERYONE[at()].label,
    move: (by) => {
      const to = EVERYONE[(at() + by + EVERYONE.length) % EVERYONE.length];
      set(path, to.value);
      return to.label;
    },
  });
}

function more(refresh) {
  const p = S.look.parents;
  const other = p.skinMother !== undefined || p.skinFather !== undefined;
  const drop = (keys) => Object.fromEntries(Object.entries(S.look.parents).filter(([k]) => !keys.includes(k)));
  const out = [toggle({
    label: T('look.otherskin'), value: other,
    change: (on) => {
      change({ ...S.look, parents: on ? { ...S.look.parents, skinMother: p.mother, skinFather: p.father } : drop(['skinMother', 'skinFather']) });
      refresh();
    },
  })];
  if (other) out.push(person(T('look.skinof', { who: T('look.mother') }), ['parents', 'skinMother'], ['parents', 'mother']), person(T('look.skinof', { who: T('look.father') }), ['parents', 'skinFather'], ['parents', 'father']));
  const third = p.thirdMix !== undefined;
  out.push(toggle({
    label: T('look.third'), value: third,
    change: (on) => {
      change({ ...S.look, parents: on ? { ...S.look.parents, third: 0, thirdMix: 25 } : drop(['third', 'thirdMix']) });
      refresh();
    },
  }));
  if (third) out.push(person(T('look.thirdface'), ['parents', 'third'], ['parents', 'father']), range(T('look.share'), ['parents', 'thirdMix'], 1, 100, (v) => `${v} %`));
  return out;
}

export function parentsTab(refresh) {
  return rows(
    faces('mother', ['parents', 'mother']), faces('father', ['parents', 'father']),
    range(T('look.shape'), ['parents', 'shape'], 0, 100, between), range(T('look.tone'), ['parents', 'skin'], 0, 100, between),
    ...more(refresh),
  );
}

// ------------------------------------------------------------ face

export function faceTab() {
  const pads = part('div', 'pads');
  pads.append(...PADS.map((p) => pad({
    label: T(`pad.${p.text}`), ends: ['l', 'r', 't', 'b'].map((side) => T(`pad.${p.text}.${side}`)),
    values: [value(['face', p.x]) ?? 0, value(['face', p.y]) ?? 0],
    change: ([x, y]) => change(put(put(S.look, ['face', p.x], x), ['face', p.y], y)),
  })));
  return rows(pads, LINES.map((l) => range(T(`line.${l.text}`), ['face', l.at], -100, 100)), numbers(T('look.eyes'), ['eyes'], 0, EYES - 1));
}

// ------------------------------------------------------------ hair, make-up, skin

/** One overlay: its style, then colours and strength once it has one. */
function overlay(o, refresh) {
  const path = ['overlays', o.id];
  const redraw = () => whenReleased(refresh);
  const out = [numbers(T(`overlay.${o.text}`), [...path, 0], -1, o.count - 1, redraw)];
  if ((value([...path, 0]) ?? -1) < 0) return out;
  const colours = o.palette ? S.info.colours?.[o.palette] ?? [] : [];
  if (colours.length) {
    out.push(shades({
      label: T('look.colour'), value: value([...path, 2]), colours,
      change: (v) => change(o.second ? put(S.look, [...path, 2], v) : put(put(S.look, [...path, 2], v), [...path, 3], v)),
    }));
    if (o.second) out.push(shades({ label: T('look.second'), value: value([...path, 3]), colours, change: (v) => set([...path, 3], v) }));
  }
  out.push(range(T('look.strength'), [...path, 1], 0, 100, (v) => `${v} %`));
  return out;
}

export const overlayTab = (name) => (refresh) => rows(overlaysOf(name, S.info.overlays, S.body).map((o) => {
  const box = part('div', 'card');
  box.append(...overlay(o, refresh));
  return box;
}));

let hair = { count: 0, hidden: [] };

export function hairTab(refresh) {
  const colours = S.info.colours?.hair ?? [];
  const patterns = part('div', 'tones');
  const pictures = S.info.pictures;
  const large = hasPictures(pictures, 'hair', 2);
  const grid = makeGrid({
    columns: large ? 4 : 6, sign: 'hair', picture: (n) => pictureOf(pictures, 'hair', 2, n), tag: (n) => priceTag(hair.tags, n),
    pick: (n) => {
      sound('tick');
      // Another style starts in its first colour, with its own fade.
      change({ ...S.look, hair: { style: n, colour: S.look.hair.colour, highlight: S.look.hair.highlight, texture: 0, fade: S.look.hair.fade } });
      grid.choose(n);
      tones(patterns);
    },
  });
  post('piece', { piece: 'hair' }).then((reply) => {
    if (!reply.ok) return;
    hair = reply;
    const all = drawablesOf({ count: reply.count, hidden: awayOf(reply.hidden) });
    grid.show(all, S.look.hair.style, numbersOf(all, S.settings.game));
  });
  tones(patterns);
  grid.node.classList.add('grid-short');
  grid.node.classList.toggle('grid-large', large);
  const fade = (v) => (v < 0 ? T('look.fade.own') : v === 0 ? T('look.none') : `${v} / ${S.info.fades}`);
  return rows(
    grid.node, patterns,
    shades({ label: T('look.colour'), value: value(['hair', 'colour']), colours, change: (v) => set(['hair', 'colour'], v) }),
    shades({ label: T('look.highlight'), value: value(['hair', 'highlight']), colours, change: (v) => set(['hair', 'highlight'], v) }),
    numbers(T('look.fade'), ['hair', 'fade'], -1, S.info.fades, null, fade),
    overlaysOf('hair', S.info.overlays, S.body).map((o) => {
      const box = part('div', 'card');
      box.append(...overlay(o, refresh));
      return box;
    }),
  );
}

/** The patterns of a hair style, when it has some. */
async function tones(box) {
  const reply = await post('textures', { piece: 'hair', drawable: S.look.hair.style });
  const list = reply.ok && Array.isArray(reply.textures) ? reply.textures : [];
  box.replaceChildren(...(list.length > 1 ? list.map((t, i) => {
    const node = button('tone', String(S.settings.game ? t : i + 1), () => {
      set(['hair', 'texture'], t);
      for (const other of box.children) other.setAttribute('aria-pressed', String(other === node));
    });
    node.setAttribute('aria-pressed', String(t === S.look.hair.texture));
    return node;
  }) : []));
}

// ------------------------------------------------------------ all of it

export function randomFace() {
  sound('swap');
  return change(headOf(S.look, surprise(S.look, { ...S.info, body: S.body }), S.tabs));
}

/** The buttons for the face as a whole: random, copy, paste. */
export function faceTools(refresh) {
  const out = [
    iconButton('dice', T('look.random'), () => {
      randomFace();
      refresh();
    }),
    iconButton('copy', T('code.copyface'), () => copyCode('face', S.look)),
  ];
  out.push(iconButton('paste', T('code.paste'), () => pasteCode(refresh)));
  return out;
}

export async function copyCode(kind, look) {
  const reply = await post('copy', { text: codeOf(kind, look) });
  say(T(reply.ok ? 'code.copied' : 'notice.COPY'), !reply.ok);
}

/** Ask for a code and put on what it holds, a face or clothes. */
export async function pasteCode(refresh) {
  const text = await ask({ title: T('code.paste'), input: { max: 8000, hint: 'FSX-…' }, yes: T('code.use') });
  if (!text) return;
  const code = decode(text);
  const problem = codeProblem(S.look, code, S.tabs);
  if (problem) return say(T(`notice.${problem}`), true);
  sound('swap');
  const look = complete(withCode(S.look, code));
  await change(code.kind === 'face' ? headOf(S.look, look, S.tabs) : look, { fit: false });
  refresh();
}

export { picks, view };

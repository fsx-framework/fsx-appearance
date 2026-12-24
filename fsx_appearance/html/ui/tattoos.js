// SPDX-License-Identifier: Apache-2.0
// The tattoos tab: the parts of the body, their tattoos, and those the
// character has. Pointing at one shows it before it is taken.

import { post } from 'fsx-lib/lib/nui.js';
import { T } from '../lib/texts.js';
import { heading, iconButton, slider } from './controls.js';
import { icon } from './icons.js';
import { button, change, dress, part, S, sound, strip, view } from './state.js';

const ZONES = Object.freeze({
  torso: { view: 'torso', off: ['top'] }, head: { view: 'face', off: ['head'] }, left_arm: { view: 'torso', off: ['top'] },
  right_arm: { view: 'torso', off: ['top'] }, left_leg: { view: 'legs', off: ['legs'] }, right_leg: { view: 'legs', off: ['legs'] },
});
const MOST = 60;
const N = { all: [], body: null, zone: 'torso', text: '', list: null, mine: null, timer: null };

const mine = () => S.look.tattoos ?? [];
const has = (name) => mine().some(([n]) => n === name);
const label = (name) => N.all.find((t) => t[0] === name)?.[1] ?? name;

function preview(name) {
  clearTimeout(N.timer);
  N.timer = setTimeout(() => {
    const more = name && !has(name) ? [...mine(), [name, 1]] : mine();
    dress({ peek: { ...S.look, tattoos: more } });
  }, 90);
}

function toggle(name) {
  clearTimeout(N.timer);
  if (!has(name) && mine().length >= MOST) return;
  sound(has(name) ? 'drop' : 'pick');
  change({ ...S.look, tattoos: has(name) ? mine().filter(([n]) => n !== name) : [...mine(), [name, 1]] });
  for (const node of N.list.children) node.setAttribute('aria-pressed', String(has(node.dataset.name)));
  drawMine();
}

function drawMine() {
  const list = mine();
  N.mine.replaceChildren(...(list.length ? [heading(T('tattoo.mine', { n: list.length }))] : []), ...list.map(([name, strength]) => {
    const row = part('div', 'inked');
    row.append(
      slider({
        label: label(name), value: strength, min: 1, max: 10,
        change: (v) => change({ ...S.look, tattoos: mine().map((t) => (t[0] === name ? [name, v] : t)) }),
      }),
      iconButton('trash', T('tattoo.remove'), () => toggle(name)),
    );
    return row;
  }));
}

function drawList() {
  const text = N.text.trim().toLowerCase();
  const found = N.all.filter((t) => (text ? t[1].toLowerCase().includes(text) : t[2] === N.zone)).slice(0, 400);
  N.list.replaceChildren(...found.map(([name, title]) => {
    const node = button('name', title, () => toggle(name));
    node.append(icon('check'));
    node.dataset.name = name;
    node.setAttribute('aria-pressed', String(has(name)));
    node.addEventListener('pointerenter', () => preview(name));
    return node;
  }));
  if (!found.length) N.list.append(part('p', 'empty-text', T('look.nothing')));
}

function openZone(zone) {
  N.zone = zone;
  strip(ZONES[zone].off);
  view(ZONES[zone].view);
}

export function tattoosTab() {
  const box = part('div', 'wardrobe');
  const zones = part('div', 'picks zones');
  const field = part('input', 'search');
  Object.assign(field, { type: 'text', placeholder: T('look.search'), spellcheck: false });
  N.text = '';
  zones.append(...Object.keys(ZONES).map((zone) => {
    const node = button('pick', T(`zone.${zone}`), () => {
      sound('tick');
      N.text = '';
      field.value = '';
      openZone(zone);
      for (const other of zones.children) other.setAttribute('aria-pressed', String(other === node));
      drawList();
      N.list.scrollTop = 0;
    });
    node.setAttribute('aria-pressed', String(zone === N.zone));
    return node;
  }));
  field.addEventListener('input', () => {
    N.text = field.value;
    drawList();
  });
  N.list = part('div', 'names scroll');
  N.list.addEventListener('pointerleave', () => preview(null));
  N.mine = part('div', 'mine scroll');
  box.append(zones, field, N.list, N.mine);
  openZone(N.zone);
  const ready = N.body === S.body ? Promise.resolve() : post('tattoos', {}).then((reply) => {
    N.all = Array.isArray(reply.tattoos) ? reply.tattoos : [];
    N.body = reply.ok ? S.body : null; // else it asks again
  });
  ready.then(() => {
    drawList();
    drawMine();
  });
  return box;
}

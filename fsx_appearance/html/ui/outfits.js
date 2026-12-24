// SPDX-License-Identifier: Apache-2.0
// Lists of whole outfits: those of the character, of its work, and those a
// new character starts in.

import { post } from 'fsx-lib/lib/nui.js';
import { complete, modelOf } from '../lib/look.js';
import { T } from '../lib/texts.js';
import { iconButton } from './controls.js';
import { icon } from './icons.js';
import { rows, copyCode, pasteCode } from './person.js';
import { ask, button, change, changed, part, request, S, say, sound, tellBill } from './state.js';

/** `look` in outfit `o`. */
function dressed(look, o) {
  const out = { ...look, clothes: { ...look.clothes, ...o.clothes }, props: { ...look.props, ...o.props } };
  if (S.groomed && o.hair && look.hair) return complete({ ...out, hair: o.hair, overlays: { ...look.overlays, ...o.makeup } });
  return out;
}

function put(o, worn) {
  sound('swap');
  S.worn = worn;
  return change(dressed(S.look, o));
}

/** One line of a list: its name, and buttons at its end. */
function line({ name, small, on, act, tools = [], off = false }) {
  const row = part('div', 'line');
  const main = button('line-main', undefined, act);
  main.append(icon('outfits'), part('span', '', name));
  if (small) main.append(part('small', '', small));
  main.disabled = off;
  main.setAttribute('aria-pressed', String(on));
  row.append(main, ...tools);
  return row;
}

const empty = (text) => part('p', 'empty-text', text);

// ------------------------------------------------------------ of the character

async function act(data, done, refresh) {
  const reply = await request('outfit', data);
  if (!reply) return;
  S.outfits = reply.outfits ?? [];
  tellBill(reply);
  if (done) say(done);
  refresh();
}

async function name(title, value = '') {
  return ask({ title, input: { value, max: 32, hint: T('outfit.name') }, yes: T('outfit.save') });
}

async function share(o, refresh) {
  const reply = await post('near', {});
  const players = Array.isArray(reply.players) ? reply.players : [];
  if (!players.length) return say(T('notice.NOBODY'), true);
  const to = await ask({
    title: T('outfit.share', { name: o.name }), text: T('outfit.shareto'),
    options: players.map((p) => ({ value: p.id, label: T('outfit.player', { id: p.id, far: p.far }) })),
  });
  if (to) act({ act: 'share', n: o.n, to }, T('outfit.asked'), refresh);
}

const unsaved = () => T(S.priced ? 'outfit.first' : 'outfit.save.first');

export function outfitsTab(refresh) {
  const mine = S.outfits;
  const save = button('act act-wide', undefined, async () => {
    // An outfit is the saved look, not one that is only tried on.
    if (changed()) return say(unsaved(), true);
    const text = await name(T('outfit.new'));
    if (text) act({ act: 'save', name: text }, T('outfit.saved'), refresh);
  });
  save.append(icon('plus'), part('span', '', T('outfit.new')));
  const list = mine.map((o) => line({
    name: o.name, small: o.fits === false ? T('outfit.otherbody') : '', on: S.worn.outfit === o.n, off: o.fits === false,
    act: () => put(o, { outfit: o.n }).then(refresh),
    tools: [
      ...(o.fits === false ? [] : [
        iconButton('pen', T('outfit.rename'), async () => {
          const text = await name(T('outfit.rename'), o.name);
          if (text) act({ act: 'rename', n: o.n, name: text }, '', refresh);
        }),
        iconButton('save', T('outfit.update'), async () => {
          if (changed()) return say(unsaved(), true);
          if (await ask({ title: T('outfit.update'), text: T('outfit.updatetext', { name: o.name }), yes: T('outfit.save') })) act({ act: 'update', n: o.n }, T('outfit.saved'), refresh);
        }),
        ...(S.share ? [iconButton('share', T('outfit.share', { name: o.name }), () => share(o, refresh))] : []),
        iconButton('copy', T('code.copyclothes'), () => copyCode('clothes', { model: modelOf(o.body), clothes: o.clothes, props: o.props })),
      ]),
      iconButton('trash', T('outfit.delete'), async () => {
        if (await ask({ title: T('outfit.delete'), text: T('outfit.deletetext', { name: o.name }), yes: T('outfit.delete') })) act({ act: 'delete', n: o.n }, '', refresh);
      }),
    ],
  }));
  const tail = S.tabs.includes('clothes') ? [Object.assign(button('link', T('code.paste'), () => pasteCode(refresh)))] : [];
  return rows(save, list.length ? list : empty(T('outfit.none')), tail);
}

// ------------------------------------------------------------ starter outfits

export function startersTab(refresh) {
  const cards = part('div', 'starters');
  cards.append(...S.starters.map((o) => {
    const node = button('body-card', o.label, () => put(o, { starter: o.id }).then(refresh));
    node.setAttribute('aria-pressed', String(S.worn.starter === o.id));
    return node;
  }));
  return cards;
}

// ------------------------------------------------------------ work outfits

async function manage(data, refresh) {
  const reply = await request('manage', data);
  if (!reply) return;
  if (reply.uniforms) S.uniforms = reply.uniforms;
  if (reply.starters) S.starters = reply.starters;
  say(T(data.act === 'save' ? 'outfit.saved' : 'outfit.deleted'));
  refresh();
}

function remover(o, refresh) {
  return iconButton('trash', T('outfit.delete'), async () => {
    if (await ask({ title: T('outfit.delete'), text: T('outfit.deletetext', { name: o.label }), yes: T('outfit.delete') })) manage({ act: 'delete', id: o.id }, refresh);
  });
}

export function uniformsTab(refresh) {
  const own = line({
    name: T('uniform.own'), on: S.worn.uniform === 'own',
    act: () => {
      sound('swap');
      S.worn = { uniform: 'own' };
      change(S.first).then(refresh);
    },
  });
  const list = S.uniforms.map((o) => line({
    name: o.label, small: o.grade ? T('uniform.grade', { n: o.grade }) : '', on: S.worn.uniform === o.id,
    act: () => put(o, { uniform: o.id }).then(refresh),
    tools: S.boss && o.saved ? [remover(o, refresh)] : [],
  }));
  if (!S.boss) return rows(own, list.length ? list : empty(T('uniform.none')));
  const save = button('act act-wide', undefined, async () => {
    const text = await name(T('uniform.new'));
    if (!text) return;
    const grade = await ask({ title: T('uniform.from'), input: { value: '0', max: 4 }, yes: T('outfit.save') });
    if (grade !== null && /^\d+$/.test(grade)) manage({ act: 'save', name: text, grade: Number(grade), look: S.look }, refresh);
  });
  save.append(icon('plus'), part('span', '', T('uniform.new')));
  return rows(save, own, list, part('p', 'hint', T('uniform.hint')));
}

/** Staff: the outfits new characters choose from. */
export function staffOutfits(refresh) {
  const save = button('act act-wide', undefined, async () => {
    const text = await name(T('starter.new'));
    if (text) manage({ act: 'save', name: text, look: S.look }, refresh);
  });
  save.append(icon('plus'), part('span', '', T('starter.new')));
  return [part('h3', '', T('starter.title')), save, ...S.starters.map((o) => line({
    name: o.label, on: S.worn.starter === o.id, act: () => put(o, { starter: o.id }).then(refresh), tools: o.saved ? [remover(o, refresh)] : [],
  }))];
}

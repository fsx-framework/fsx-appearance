// SPDX-License-Identifier: Apache-2.0
// What the page knows, its elements, and the parts every tab uses.

import { post } from 'fsx-lib/lib/nui.js';
import { complete } from '../lib/look.js';
import { settingsOf } from '../lib/settings.js';
import { play } from '../lib/sound.js';
import { problemOf, T } from '../lib/texts.js';

export const $ = (id) => document.getElementById(id);

export const S = {
  open: false,
  settings: settingsOf(null),
  kind: '', // shop, creation, staff, wardrobe or locker
  tabs: [],
  tab: '',
  look: null,
  first: null, // the look when the editor opened
  body: 'male', // or female; false for a ped without a face
  info: {}, // what the client script says about the body
  outfits: [],
  uniforms: [],
  starters: [],
  worn: {}, // what was put on last: { outfit, starter, uniform }
  busy: false,
  light: true, // the soft light on the character
};

export function sound(name) {
  play(name, S.settings.volume, window);
}

export function part(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

export function button(className, text, onClick) {
  const node = part('button', className, text);
  node.type = 'button';
  node.addEventListener('click', onClick);
  return node;
}

let quiet = null;

/** A line below the buttons: `wrong` for a problem, which goes after a while. */
export function say(text, wrong = false) {
  clearTimeout(quiet);
  const line = $('say');
  line.classList.toggle('shown', Boolean(text));
  line.classList.toggle('wrong', wrong);
  if (text) line.textContent = text;
  if (text) quiet = setTimeout(() => line.classList.remove('shown'), wrong ? 7000 : 3000);
}

export function refused(code) {
  say(problemOf(code), true);
  sound('refuse');
}

/** Send a request that waits for the server, one at a time. The answer, or
 * null after the problem was shown. */
export async function request(name, data = {}) {
  if (S.busy) return null;
  S.busy = true;
  document.body.classList.add('busy');
  const reply = await post(name, data);
  S.busy = false;
  document.body.classList.remove('busy');
  if (reply.ok) return reply;
  refused(reply.code ?? 'UNAVAILABLE');
  return null;
}

// ------------------------------------------------------------ the look

let waiting = false; // a change is on its way to the game
let owed = null; // the newest change that is not
const heard = new Set();

/** Hear the bill after each change: `fn({ total, parts })`. */
export function onBill(fn) { heard.add(fn); }

/** Tell what an answer of the client script says of the bill, if it does. */
export function tellBill({ total, parts }) {
  if (typeof total !== 'number') return;
  for (const fn of heard) fn({ total, parts: parts ?? 0 });
}

/** Put the look on the character, the newest change only. With `fit` the
 * arms follow the top. */
export async function dress({ fit = false, peek = null } = {}) {
  owed = { look: peek ?? S.look, fit: fit || (owed?.fit ?? false), peek: peek !== null };
  if (waiting) return;
  waiting = true;
  while (owed) {
    const now = owed;
    owed = null;
    const reply = await post('dress', now);
    if (!S.open) break;
    if (reply.ok && !now.peek) {
      if (Array.isArray(reply.arms)) S.look = { ...S.look, clothes: { ...S.look.clothes, 3: reply.arms } };
      tellBill({ total: 0, ...reply });
    }
  }
  waiting = false;
}

export function change(look, options) {
  S.look = look;
  return dress(options);
}

export const changed = () => JSON.stringify(S.look) !== JSON.stringify(S.first);

/** Take what the client script says about the body. */
export function takeBody(data) {
  S.look = complete(data.look);
  S.body = data.body === 'female' || data.body === 'male' ? data.body : false;
  S.info = { overlays: {}, colours: {}, counts: {}, bare: {}, ids: {}, hairs: 1, fades: 0, ...data };
  if (Array.isArray(data.starters)) S.starters = data.starters;
  tellBill(data);
}

// ------------------------------------------------------------ the view

let shownView = '';
let taken = [];

export function view(name, back) {
  shownView = name;
  post('view', { name, ...(back === undefined ? {} : { back }) });
  for (const node of document.querySelectorAll('[data-view]')) node.setAttribute('aria-pressed', String(node.dataset.view === shownView));
}

/** Take parts off while a tab needs to see below: head, top, legs. */
export function strip(parts) {
  for (const p of new Set([...taken, ...parts])) {
    if (taken.includes(p) !== parts.includes(p)) takeOff(p, parts.includes(p));
  }
}

export function takeOff(name, on) {
  taken = on ? [...taken.filter((p) => p !== name), name] : taken.filter((p) => p !== name);
  post('off', { part: name, on });
  document.querySelector(`[data-off="${name}"]`)?.setAttribute('aria-pressed', String(on));
}

export const isOff = (name) => taken.includes(name);

export function forgetView() {
  taken = [];
  for (const node of document.querySelectorAll('[data-off]')) node.setAttribute('aria-pressed', 'false');
}

// ------------------------------------------------------------ a question

let answer = null;

/** Ask something: `{ title, text?, input?, options?, yes }`. The typed text,
 * the chosen option, true, or null. */
export function ask({ title, text = '', input = null, options = null, yes = T('question.yes') }) {
  closeQuestion();
  $('q-title').textContent = title;
  $('q-text').textContent = text;
  $('q-text').hidden = !text;
  $('q-input').hidden = input === null;
  $('q-input').value = input?.value ?? '';
  $('q-input').maxLength = input?.max ?? 32;
  $('q-input').placeholder = input?.hint ?? '';
  $('q-yes').textContent = yes;
  $('q-yes').hidden = options !== null;
  $('q-list').hidden = options === null;
  $('q-list').replaceChildren(...(options ?? []).map((o) => button('pick', o.label, () => finish(o.value))));
  $('cover').hidden = false;
  if (input) $('q-input').focus();
  return new Promise((resolve) => { answer = { resolve, typed: input !== null }; });
}

function finish(value) {
  $('cover').hidden = true;
  const old = answer;
  answer = null;
  old?.resolve(value);
}

/** Close the question. False when there was none. */
export function closeQuestion() {
  if ($('cover').hidden) return false;
  finish(null);
  return true;
}

export function initQuestion() {
  $('question').addEventListener('submit', (event) => {
    event.preventDefault();
    if (!answer) return;
    const text = $('q-input').value.trim();
    if (answer.typed && !text) return;
    finish(answer.typed ? text : true);
  });
  $('q-no').addEventListener('click', closeQuestion);
}

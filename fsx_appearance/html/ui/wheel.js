// SPDX-License-Identifier: Apache-2.0
// The clothing wheel: one part for each piece, a rim on the pieces that can
// be worn another way, and what a click does in the middle.

import { post } from 'fsx-lib/lib/nui.js';
import { hit, parts, RING } from '../lib/ring.js';
import { T } from '../lib/texts.js';
import { art } from './art.js';
import { icon } from './icons.js';
import { $, S, sound } from './state.js';

const NS = 'http://www.w3.org/2000/svg';
const ART = 60;
const BUTTON = 15; // half of a round button
const SMALL = 18;

let now = null; // what the client script says: { pieces, dress, undress, press }
let nodes = []; // for each piece: { box, rim }
let over = { on: 'middle', index: -1 };
let waiting = false;

const isOpen = () => now !== null;

function shape(tag, attributes) {
  const node = document.createElementNS(NS, tag);
  for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, value);
  return node;
}

function sign(node, x, y, size) {
  for (const [key, value] of Object.entries({ x: x - size / 2, y: y - size / 2, width: size, height: size })) node.setAttribute(key, value);
  return node;
}

/** Draw the parts; their states follow in drawState. */
function draw() {
  const all = parts(now.pieces.length);
  nodes = now.pieces.map((piece, i) => {
    const p = all[i];
    const box = shape('g', { class: 'slice' });
    box.append(shape('path', { d: p.piece }), shape('path', { d: p.edge, class: 'edge' }), sign(art(piece.name) ?? icon(piece.name), p.x, p.y, ART));
    const rim = shape('g', { class: 'rim' });
    rim.append(shape('circle', { cx: p.bx, cy: p.by, r: BUTTON }), sign(icon('swap'), p.bx, p.by, SMALL));
    return { box, rim };
  });
  $('wheel-ring').replaceChildren(...nodes.flatMap(({ box, rim }) => [box, rim]));
}

/** What a click does where the mouse is, or null for nothing. */
function action() {
  const piece = now.pieces[over.index];
  if (!piece) return null;
  if (over.on === 'rim' && piece.style) return { piece: piece.name, act: 'style' };
  return piece.state === 'none' || (piece.locked && piece.state === 'on') ? null : { piece: piece.name, act: 'turn' };
}

function drawState() {
  now.pieces.forEach((piece, i) => {
    const { box, rim } = nodes[i];
    const here = over.index === i;
    box.dataset.state = piece.locked && piece.state === 'on' ? 'locked' : piece.state;
    box.classList.toggle('over', here && !(over.on === 'rim' && piece.style));
    rim.classList.toggle('there', piece.style === true);
    rim.classList.toggle('turned', piece.turned === true);
    rim.classList.toggle('over', here && over.on === 'rim' && piece.style === true);
  });
  const piece = now.pieces[over.index];
  const act = action();
  $('wheel-name').textContent = piece ? T(`piece.${piece.name}`) : T('wheel.title');
  $('wheel-does').textContent = over.button ? T(`wheel.${over.button}`) : !piece ? '' : act?.act === 'style' ? T('wheel.style')
    : piece.locked && piece.state === 'on' ? T('wheel.locked') : T(`wheel.${piece.state}`);
  $('wheel-dress').disabled = now.dress !== true;
  $('wheel-undress').disabled = now.undress !== true;
  $('wheel').classList.toggle('waiting', waiting);
}

function aim(event) {
  const box = $('wheel-ring').getBoundingClientRect();
  const scale = (RING.rim * 2) / box.width;
  const [dx, dy] = [(event.clientX - box.left) * scale - RING.rim, (event.clientY - box.top) * scale - RING.rim];
  const next = hit(dx, dy, now.pieces.length);
  if (event.target.closest?.('button') || (next.on === over.on && next.index === over.index)) return;
  if (next.index !== over.index && next.index >= 0) sound('tick');
  over = next;
  drawState();
}

async function send(data) {
  if (waiting) return;
  waiting = true;
  sound(data.act === 'style' ? 'swap' : data.act === 'on' ? 'pick' : 'drop');
  drawState();
  const reply = await post('wheel', data);
  waiting = false;
  if (!isOpen()) return;
  if (!reply.ok) sound('refuse');
  if (reply.view) Object.assign(now, reply.view);
  drawState();
}

const close = () => post('wheel', { act: 'close' });

/** Open the wheel for a message of the client script. */
export function openWheel(m) {
  const pieces = Array.isArray(m.pieces) ? m.pieces : [];
  if (!pieces.length) return;
  now = { pieces, dress: m.dress, undress: m.undress, press: m.press === true };
  over = { on: 'middle', index: -1 };
  waiting = false;
  $('wheel').hidden = false;
  draw();
  drawState();
  sound('open');
  if (S.settings.motion) {
    $('wheel-disc').animate([{ opacity: 0, transform: 'scale(0.9)' }, { opacity: 1, transform: 'none' }], { duration: 160, easing: 'cubic-bezier(0.22, 1, 0.36, 1)' });
  }
}

/** Something changed while it is open. */
export function wheelState(m) {
  if (!isOpen() || waiting || !Array.isArray(m.pieces) || m.pieces.length !== now.pieces.length) return;
  Object.assign(now, { pieces: m.pieces, dress: m.dress, undress: m.undress });
  drawState();
}

export function closeWheel() {
  if (!isOpen()) return;
  now = null;
  $('wheel').hidden = true;
  $('wheel-ring').replaceChildren();
  sound('close');
}

export function initWheel() {
  const root = $('wheel');
  root.addEventListener('pointermove', (event) => { if (isOpen()) aim(event); });
  root.addEventListener('pointerdown', (event) => {
    if (!isOpen() || event.target.closest('button')) return;
    aim(event);
    if (over.on === 'out') {
      if (now.press) close();
      return;
    }
    const piece = now.pieces[over.index];
    // The right button is the other way to wear a piece.
    const act = event.button === 2 && piece?.style ? { piece: piece.name, act: 'style' } : action();
    if (act) send(act);
    else if (piece) sound('refuse');
  });
  root.addEventListener('contextmenu', (event) => event.preventDefault());
  document.addEventListener('keydown', (event) => { if (isOpen() && event.key === 'Escape' && !event.repeat) close(); });
  for (const [button, act] of [['dress', 'on'], ['undress', 'off']]) {
    const node = $(`wheel-${button}`);
    node.addEventListener('click', () => send({ piece: 'all', act }));
    node.addEventListener('pointerenter', () => {
      if (!isOpen()) return;
      over = { on: 'button', index: -1, button };
      drawState();
    });
  }
}

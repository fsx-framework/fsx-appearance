// SPDX-License-Identifier: Apache-2.0
// The page: opens the editor for what the client script sends, shows its
// tabs and the bill, and takes the mouse to the character.

import { pageAccent } from 'fsx-lib/theme.js';
import { listen, post } from 'fsx-lib/lib/nui.js';
import { initHold } from './lib/hold.js';
import { priceText, settingsOf } from './lib/settings.js';
import { problemOf, setTexts, T } from './lib/texts.js';
import { grab } from './lib/frame.js';
import { clothesKey, clothesTab, clothesTools } from './ui/clothes.js';
import { closeDrawer, initDrawer } from './ui/drawer.js';
import { art } from './ui/art.js';
import { icon } from './ui/icons.js';
import { outfitsTab, staffOutfits, startersTab, uniformsTab } from './ui/outfits.js';
import { bodyTab, faceTab, faceTools, hairTab, overlayTab, parentsTab } from './ui/person.js';
import { tattoosTab } from './ui/tattoos.js';
import { closeWheel, initWheel, openWheel, wheelState } from './ui/wheel.js';
import {
  $, ask, button, change, changed, closeQuestion, forgetView, initQuestion, isOff, onBill, part, request, S, say, sound, strip, takeBody, takeOff, tellBill, view,
} from './ui/state.js';

/** What each tab shows, where it looks, what it takes off, and its tools. */
const TABS = Object.freeze({
  body: { make: (refresh) => bodyTab(() => {
    drawRail();
    drawViews();
    refresh();
  }), view: 'body' },
  parents: { make: parentsTab, view: 'face', off: ['head'], tools: faceTools },
  face: { make: faceTab, view: 'face', off: ['head'], tools: faceTools },
  hair: { make: hairTab, view: 'face', off: ['head'] },
  makeup: { make: overlayTab('makeup'), view: 'face', off: ['head'] },
  skin: { make: overlayTab('skin'), view: 'face', off: ['head'] },
  clothes: { make: clothesTab, tools: clothesTools },
  tattoos: { make: tattoosTab },
  outfits: { make: (refresh) => {
    const box = outfitsTab(refresh);
    if (S.kind === 'staff' && S.boss) box.append(...staffOutfits(refresh));
    return box;
  }, view: 'body' },
  starters: { make: startersTab, view: 'body', icon: 'outfits' },
  uniforms: { make: uniformsTab, view: 'body' },
});

let total = 0;
let parts = 0;

// ------------------------------------------------------------ tabs

function draw() {
  const box = $('pane');
  const old = box.firstElementChild?.scrollTop ?? 0;
  const tab = TABS[S.tab];
  box.replaceChildren(tab.make(draw));
  box.firstElementChild.scrollTop = old;
  drawFoot();
}

function drawHead() {
  const tab = TABS[S.tab];
  $('title').textContent = T(`tab.${S.tab}`);
  $('sub').textContent = S.name ? S.name : S.label ?? '';
  const tools = part('div', 'tools');
  tools.append(...(tab.tools?.(draw) ?? []));
  $('title').parentElement.querySelector('.tools')?.remove();
  $('title').parentElement.append(tools);
}

function openTab(name) {
  S.tab = name;
  for (const node of $('rail').children) node.setAttribute('aria-selected', String(node.dataset.tab === name));
  const tab = TABS[name];
  strip(tab.off ?? []);
  if (tab.view) view(tab.view, false);
  drawHead();
  $('pane').replaceChildren();
  draw();
  if (S.settings.motion) {
    $('pane').animate([{ opacity: 0, transform: 'translateY(0.75rem)' }, { opacity: 1, transform: 'none' }], { duration: 200, easing: 'cubic-bezier(0.22, 1, 0.36, 1)' });
  }
}

// Other peds have no face to change.
const FACE = ['parents', 'face', 'hair', 'makeup', 'skin', 'tattoos'];

function tabsNow() {
  const tabs = S.body ? S.tabs : S.tabs.filter((name) => !FACE.includes(name));
  return tabs.length ? tabs : S.tabs;
}

function drawRail() {
  const tabs = tabsNow();
  $('rail').hidden = tabs.length < 2;
  $('app').classList.toggle('no-rail', tabs.length < 2);
  $('rail').replaceChildren(...tabs.map((name) => {
    const node = button('stop', undefined, () => {
      if (S.tab === name) return;
      sound('tick');
      openTab(name);
    });
    node.append(icon(TABS[name].icon ?? name), part('span', '', T(`tab.${name}`)));
    node.dataset.tab = name;
    node.setAttribute('role', 'tab');
    node.setAttribute('aria-selected', String(S.tab === name));
    return node;
  }));
}

// ------------------------------------------------------------ the bill and the buttons

let shown = 0;
let counting = null;

/** Count to the new total. */
function count(to) {
  cancelAnimationFrame(counting);
  const from = shown;
  const start = performance.now();
  const step = (now) => {
    const share = S.settings.motion ? Math.min(1, (now - start) / 260) : 1;
    shown = Math.round(from + (to - from) * share);
    $('total').textContent = priceText(shown, S.settings.symbol);
    if (share < 1) counting = requestAnimationFrame(step);
  };
  counting = requestAnimationFrame(step);
}

function drawFoot() {
  const buying = S.priced && total > 0;
  $('bill').hidden = !buying;
  $('parts').textContent = parts > 0 ? T(parts === 1 ? 'bill.one' : 'bill.many', { n: parts }) : '';
  $('done').textContent = T(S.kind === 'locker' || S.kind === 'wardrobe' ? 'act.wear' : buying ? 'act.buy' : S.priced ? 'act.done' : 'act.save');
  $('done').disabled = (S.kind === 'locker' && !S.worn.uniform) || (S.kind === 'wardrobe' && !S.worn.outfit);
  $('undo').hidden = S.kind === 'locker' || S.kind === 'wardrobe';
  $('undo').disabled = !changed();
  $('leave').textContent = T('act.leave');
  $('leave').hidden = !S.back;
}

onBill((bill) => {
  ({ total, parts } = bill);
  count(total);
  drawFoot();
});

async function finish() {
  if (S.kind === 'locker') return request('uniform', { id: S.worn.uniform });
  return request('save', { look: S.look, total, outfit: S.worn.outfit, starter: S.worn.starter });
}

async function leave() {
  if (!S.back || S.busy) return;
  if (S.kind !== 'locker' && S.kind !== 'wardrobe' && changed()) {
    const sure = await ask({ title: T('leave.title'), text: T(S.priced ? 'leave.shop' : 'leave.text'), yes: T('leave.yes') });
    if (!sure) return;
  }
  request('close');
}

// ------------------------------------------------------------ the view

function drawViews() {
  const press = (node, on) => node.setAttribute('aria-pressed', String(on));
  const make = (name, sign, act, data) => {
    const node = button('eye', undefined, () => act(node));
    node.append(icon(sign), part('span', '', T(name)));
    Object.assign(node.dataset, data);
    press(node, false);
    return node;
  };
  const group = (...nodes) => {
    const box = part('div', 'eyes');
    box.append(...nodes);
    return box;
  };
  const poses = ['idle', 'arms', 'up'];
  let pose = 0;
  let back = false;
  const views = [['body', 'view-body'], ['face', 'view-face'], ['torso', 'top'], ['legs', 'legs'], ['feet', 'shoes']];
  const off = [['head', 'hat'], ['top', 'undershirt'], ['legs', 'legs']];
  $('views').replaceChildren(
    group(...views.map(([name, sign]) => make(`view.${name}`, sign, () => { back = false; view(name, false); }, { view: name }))),
    ...(S.body ? [group(...off.map(([name, sign]) => make(`off.${name}`, sign, () => takeOff(name, !isOff(name)), { off: name })))] : []),
    group(
      make('view.back', 'back', () => {
        back = !back;
        post('view', { name: document.querySelector('[data-view][aria-pressed="true"]')?.dataset.view ?? 'body', back });
      }, {}),
      ...(S.body ? [make('view.pose', 'pose', () => {
        pose = (pose + 1) % poses.length;
        post('pose', { name: poses[pose] });
      }, {})] : []),
      make('view.light', 'light', (node) => {
        S.light = !S.light;
        press(node, S.light);
        post('light', { on: S.light });
      }, { light: '1' }),
    ),
  );
  press(document.querySelector('[data-light]'), S.light);
  for (const node of document.querySelectorAll('[data-off]')) press(node, isOff(node.dataset.off));
}

/** Drag turns the character and tilts the camera, the wheel comes closer. */
function initTurning() {
  const scene = $('scene');
  let from = null;
  let owed = null;
  const send = (by) => {
    if (owed) {
      for (const k of ['degrees', 'tilt', 'steps']) owed[k] += by[k] ?? 0;
      return;
    }
    owed = { degrees: 0, tilt: 0, steps: 0, ...by };
    requestAnimationFrame(() => {
      post('turn', owed);
      owed = null;
    });
  };
  scene.addEventListener('pointerdown', (event) => {
    from = [event.clientX, event.clientY];
    scene.setPointerCapture(event.pointerId);
    scene.classList.add('turning');
    if (document.activeElement instanceof HTMLElement) document.activeElement.blur();
  });
  scene.addEventListener('pointermove', (event) => {
    if (!from) return;
    send({ degrees: ((event.clientX - from[0]) / innerWidth) * 360, tilt: ((event.clientY - from[1]) / innerHeight) * 80 });
    from = [event.clientX, event.clientY];
  });
  for (const type of ['pointerup', 'pointercancel']) {
    scene.addEventListener(type, () => {
      from = null;
      scene.classList.remove('turning');
    });
  }
  scene.addEventListener('wheel', (event) => send({ steps: event.deltaY < 0 ? -0.1 : 0.1 }), { passive: true });
}

// ------------------------------------------------------------ messages and keys

function open(m) {
  closeAll();
  S.light = true;
  const list = (v) => (Array.isArray(v) ? v : []);
  Object.assign(S, {
    open: true, kind: m.kind, tabs: list(m.tabs).filter((t) => TABS[t]), label: m.label, name: m.name, back: m.back === true, boss: m.boss === true,
    priced: m.priced === true, share: m.share === true, groomed: m.groomed === true, outfits: list(m.outfits), uniforms: list(m.uniforms),
    starters: list(m.starters), peds: list(m.peds), bodies: m.bodies, worn: {},
  });
  takeBody(m);
  // A new body with nothing to choose from needs no tab.
  S.first = S.look;
  [total, parts, shown] = [0, 0, 0];
  $('app').hidden = false;
  $('app').dataset.kind = m.kind;
  drawRail();
  drawViews();
  forgetView();
  openTab(tabsNow()[0]);
  sound('open');
  if (S.settings.motion) {
    for (const node of [$('rail'), document.querySelector('.column'), $('views')]) {
      node.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 300, easing: 'ease-out' });
    }
  }
}

function closeAll() {
  closeDrawer();
  closeQuestion();
  S.open = false;
  S.busy = false;
  document.body.classList.remove('busy');
  say('');
  $('app').hidden = true;
  $('pane').replaceChildren();
}

function applySettings(message) {
  S.settings = settingsOf(message);
  const { size, opacity, accent, side } = S.settings;
  const root = document.documentElement;
  root.style.fontSize = `calc(clamp(14px, 100vh / 67.5, 24px) * ${size / 100})`;
  root.style.setProperty('--sheet', String(opacity / 100));
  document.body.dataset.side = side;
  document.body.dataset.wheel = S.settings.wheel.place;
  root.style.setProperty('--wheel-size', String(S.settings.wheel.size / 100));
  pageAccent(accent);
}

function applyTexts(message) {
  setTexts(message.texts, message.language);
  for (const node of document.querySelectorAll('[data-text]')) node.textContent = T(node.dataset.text);
  $('settings-open').setAttribute('aria-label', T('drawer.title'));
  $('drawer-close').setAttribute('aria-label', T('drawer.close'));
  $('undo').setAttribute('aria-label', T('act.undo'));
  $('undo').title = T('act.undo');
  for (const name of ['dress', 'undress']) {
    $(`wheel-${name}`).setAttribute('aria-label', T(`wheel.${name}`));
    $(`wheel-${name}`).title = T(`wheel.${name}`);
  }
}

const ON = Object.freeze({
  texts: applyTexts,
  settings: applySettings,
  open(message) {
    closeWheel();
    open(message);
  },
  wheel: openWheel,
  wheelState,
  bill: tellBill,
  close() {
    if (S.open) sound('close');
    closeWheel();
    closeAll();
  },
  grab: async (m) => post('grabbed', { id: m.id, ...await grab(m, (pink) => post('wall', { pink })) }),
});

function key(event) {
  if (!S.open) return;
  const typing = event.composedPath()[0] instanceof HTMLInputElement && event.composedPath()[0].type === 'text';
  let used = false;
  if (event.key === 'Escape') {
    if (!event.repeat && !closeQuestion() && !closeDrawer()) leave();
    used = true;
  } else if (!typing && $('cover').hidden && $('drawer').hidden && S.tab === 'clothes' && event.composedPath()[0].type !== 'range') {
    used = clothesKey(event);
  }
  if (used) event.preventDefault();
}

initHold(window);
initQuestion();
initDrawer();
initTurning();
initWheel();
$('wheel-dress').append(art('top'));
$('wheel-undress').append(icon('outfits'));
$('undo').append(icon('undo'));
$('done').addEventListener('click', finish);
$('leave').addEventListener('click', leave);
$('undo').addEventListener('click', async () => {
  sound('swap');
  S.worn = {};
  const other = S.first.model !== S.look.model;
  if (other) {
    const reply = await post('body', { model: S.first.model });
    if (!reply.ok) return say(problemOf('NO_MODEL'), true);
    takeBody(reply);
  }
  await change(S.first);
  if (!S.open) return;
  if (other) {
    drawRail();
    drawViews();
    openTab(tabsNow().includes(S.tab) ? S.tab : tabsNow()[0]);
  } else {
    draw();
  }
});
document.addEventListener('keydown', key);
listen((message) => ON[message.type]?.(message));
post('ready', {});

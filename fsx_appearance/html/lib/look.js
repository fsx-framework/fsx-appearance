// SPDX-License-Identifier: Apache-2.0
// The look as the page changes it (shared/look.lua has the same shape), and
// what each tab with rows offers. Pure.

const FATHERS = ['Benjamin', 'Daniel', 'Joshua', 'Noah', 'Andrew', 'Juan', 'Alex', 'Isaac', 'Evan', 'Ethan', 'Vincent', 'Angel',
  'Diego', 'Adrian', 'Gabriel', 'Michael', 'Santiago', 'Kevin', 'Louis', 'Samuel', 'Anthony'];
const MOTHERS = ['Hannah', 'Audrey', 'Jasmine', 'Giselle', 'Amelia', 'Isabella', 'Zoe', 'Ava', 'Camila', 'Violet', 'Sophia',
  'Evelyn', 'Nicole', 'Ashley', 'Grace', 'Brianna', 'Natalie', 'Olivia', 'Elizabeth', 'Charlotte', 'Emma'];

const people = (names, from, picture, more) => Object.freeze([...names.map((label, i) => ({ value: from + i, label, picture: `${picture}_${i}` })), ...more]);

/** The faces a character can have as parents, by the game's number, with
 * the name of the game's own picture. */
export const PARENTS = Object.freeze({
  mother: people(MOTHERS, 21, 'female', [{ value: 45, label: 'Misty', picture: 'special_female_0' }]),
  father: people(FATHERS, 0, 'male', [
    { value: 42, label: 'Claude', picture: 'special_male_0' }, { value: 43, label: 'Niko', picture: 'special_male_1' },
    { value: 44, label: 'John', picture: 'special_male_2' }]),
});
export const EVERYONE = Object.freeze([...PARENTS.mother, ...PARENTS.father]);

/** Two features of the face on one square: the numbers of the features
 * across and down. */
export const PADS = Object.freeze([
  { text: 'nose', x: 0, y: 1 }, { text: 'bridge', x: 2, y: 3 }, { text: 'tip', x: 5, y: 4 }, { text: 'brows', x: 7, y: 6 },
  { text: 'cheekbones', x: 9, y: 8 }, { text: 'jaw', x: 13, y: 14 }, { text: 'chin', x: 17, y: 15 }, { text: 'chinshape', x: 18, y: 16 },
]);
/** The features with a slider of their own. */
export const LINES = Object.freeze([{ text: 'cheeks', at: 10 }, { text: 'opening', at: 11 }, { text: 'lips', at: 12 }, { text: 'neck', at: 19 }]);

export const EYES = 32;

export function get(look, path) {
  return path.reduce((at, key) => (at === null || at === undefined ? undefined : at[key]), look);
}

/** `look` with `value` at `path`; everything on the way is copied. What is
 * missing is made: a list where the path has a number, as the game reads it. */
export function put(look, path, value) {
  const [key, ...rest] = path;
  const copy = Array.isArray(look) ? [...look] : { ...look };
  copy[key] = rest.length > 0 ? put(look?.[key] ?? (typeof rest[0] === 'number' ? [] : {}), rest, value) : value;
  return copy;
}

const HAIRY = [1, 2, 10]; // these start in the colour of the hair

/** `look` with a value for every overlay: none, full strength, a colour. An
 * empty list of the client script counts as no value. */
export function complete(look) {
  if (!look.parents) return { ...look, clothes: { ...look.clothes }, props: { ...look.props } };
  const overlays = Object.fromEntries(Array.from({ length: 12 }, (_, id) => {
    const colour = HAIRY.includes(id) ? look.hair?.colour ?? 0 : 0;
    return [String(id), look.overlays?.[id] ?? [-1, 100, colour, colour]];
  }));
  return { ...look, overlays, clothes: { ...look.clothes }, props: { ...look.props }, tattoos: Array.isArray(look.tattoos) ? look.tattoos : [] };
}

const OVERLAYS = Object.freeze({
  hair: [['brows', 2, 'hair'], ['beard', 1, 'hair'], ['chest', 10, 'hair']],
  makeup: [['makeup', 4, 'makeup', true], ['blush', 5, 'makeup'], ['lipstick', 8, 'makeup']],
  skin: [['complexion', 6], ['blemishes', 0], ['freckles', 9], ['ageing', 3], ['sundamage', 7], ['bodymarks', 11]],
});

/** The overlays of a tab: { text, id, palette, second, count }. */
export function overlaysOf(tab, counts = {}, body = 'male') {
  return OVERLAYS[tab]
    .filter(([text]) => body === 'male' || (text !== 'beard' && text !== 'chest'))
    .map(([text, id, palette, second]) => ({ text, id: String(id), palette, second: second === true, count: counts[id] ?? 1 }));
}

/** The next value of a row from `min` to `max`, around the ends. */
export function next(value, by, min, max) {
  const count = max - min + 1;
  return min + ((((value - min + by) % count) + count) % count);
}

/** A random face for `look`; the clothes stay. */
export function surprise(look, { hairs = 1, overlays = {}, colours = {}, body = 'male' } = {}, random = Math.random) {
  const pick = (n) => Math.floor(random() * n);
  const near = (spread) => Math.round((random() + random() - 1) * spread);
  const female = body === 'female';
  const hair = pick(Math.min(16, colours.hair?.length || 1));
  const marks = { ...look.overlays, 2: [pick(overlays['2'] ?? 1), 100, hair, hair] };
  if (!female) marks[1] = [random() < 0.5 ? -1 : pick(overlays['1'] ?? 1), 90, hair, hair];
  return {
    ...look,
    parents: { mother: 21 + pick(21), father: pick(21), shape: female ? pick(50) : 50 + pick(50), skin: pick(101) },
    face: Array.from({ length: 20 }, () => near(45)),
    hair: { style: pick(Math.min(22, hairs)), colour: hair, highlight: hair, texture: 0, fade: -1 },
    eyes: pick(8),
    overlays: marks,
  };
}

/** The parts of a look each tab changes, as in shared/look.lua. */
const SECTIONS = Object.freeze({
  parents: { parts: ['parents'] },
  face: { parts: ['face', 'eyes'] },
  hair: { parts: ['hair'], overlays: [1, 2, 10] },
  makeup: { overlays: [4, 5, 8] },
  skin: { overlays: [0, 3, 6, 7, 9, 11] },
});

/** `look` with the head of `made`, only what the `tabs` can change. */
export function headOf(look, made, tabs) {
  const out = { ...look, overlays: { ...look.overlays } };
  for (const { parts = [], overlays = [] } of tabs.map((tab) => SECTIONS[tab] ?? {})) {
    for (const name of parts) out[name] = made[name];
    for (const id of overlays) out.overlays[id] = made.overlays[id];
  }
  return out;
}

// ------------------------------------------------------------ clothes

/** The pieces of clothing in the order of the screen, with their icon. */
export const PIECES = Object.freeze(['top', 'undershirt', 'arms', 'legs', 'shoes', 'neck', 'vest', 'bag', 'mask', 'decals', 'hat', 'glasses', 'ears', 'watch', 'bracelet']);
/** Where the camera looks for each. */
export const VIEW = Object.freeze({
  top: 'torso', undershirt: 'torso', arms: 'torso', legs: 'legs', shoes: 'feet', neck: 'torso', vest: 'torso', bag: 'torso', mask: 'face',
  decals: 'torso', hat: 'head', glasses: 'face', ears: 'face', watch: 'hands', bracelet: 'hands',
});

/** The group and the number of piece `name`: ['clothes', '11']. */
export function slotOf(name, ids = {}) {
  if (ids.clothes?.[name] !== undefined) return ['clothes', String(ids.clothes[name])];
  if (ids.props?.[name] !== undefined) return ['props', String(ids.props[name])];
  return null;
}

/** The drawables a grid shows: all of a piece without the hidden ones. */
export function drawablesOf({ count = 0, hidden = [] }) {
  const away = new Set(hidden);
  return Array.from({ length: count }, (_, i) => i).filter((n) => !away.has(n));
}

/** The number on each tile: 1, 2, 3 and so on, or with `game` the drawable. */
export const numbersOf = (drawables, game = false) => new Map(drawables.map((n, i) => [n, game ? n : i + 1]));

/** Of `numbers`, the drawables of `set` whose number starts with `text`. */
export function findIn(numbers, set = null, text = '') {
  const only = set && new Set(set);
  return [...numbers.keys()].filter((n) => (!only || only.has(n)) && String(numbers.get(n)).startsWith(text));
}

/** What a tile costs: a price, 0 for free, or null to say nothing. `tags` is
 * { price, other } from the game; what the character has is -1 there. */
export function tagOf(tags, drawable) {
  if (!tags) return null;
  const price = tags.other?.[drawable] ?? tags.price;
  return typeof price === 'number' && price >= 0 ? price : null;
}

const nothings = (pictures, group, id) => pictures?.index?.[`${group}_${id}_none`] ?? [];

/** What the grid of a piece leaves out: what the game hides, and what shows
 * nothing on the body, as "none" is there once. */
export const awayOf = (hidden, pictures, group, id) => [...(Array.isArray(hidden) ? hidden : []), ...nothings(pictures, group, id)];

/** Whether there are pictures of a piece. */
export const hasPictures = (pictures, group, id) => Boolean(pictures?.address && (pictures.any || pictures.index?.[`${group}_${id}`]));

/** The address of a picture, or null when there is none. */
export function pictureOf(pictures, group, id, drawable, texture = 0) {
  if (!pictures?.address || drawable < 0) return null;
  if (!pictures.any && !pictures.index?.[`${group}_${id}`]?.includes(drawable)) return null;
  return pictures.address.replace(/\{(group|id|drawable|texture)\}/g, (_, key) => ({ group, id, drawable, texture })[key]);
}

/** Which rows of a long grid to draw: from the first to before the last. */
export function windowOf(top, height, row, total, spare = 2) {
  if (row <= 0) return [0, 0];
  return [Math.max(0, Math.floor(top / row) - spare), Math.min(total, Math.ceil((top + height) / row) + spare)];
}

// ------------------------------------------------------------ codes

const FACE = ['parents', 'face', 'hair', 'eyes', 'overlays'];
const FORM = Object.freeze({ F: 'face', C: 'clothes' });

/** A look's face or clothes as text a player can send to others. */
export function codeOf(kind, look) {
  const what = kind === 'face' ? Object.fromEntries(FACE.map((k) => [k, look[k]])) : { model: look.model, clothes: look.clothes, props: look.props };
  return `FSX-${kind === 'face' ? 'F' : 'C'}-${btoa(JSON.stringify(what))}`;
}

/** What a code holds: { kind, data }, or null. The client script and the
 * server check every value again. */
export function decode(text) {
  const found = /^\s*FSX-([FC])-([A-Za-z0-9+/=]{4,8000})\s*$/.exec(String(text));
  if (!found) return null;
  try {
    const data = JSON.parse(atob(found[2]));
    return data !== null && typeof data === 'object' && !Array.isArray(data) ? { kind: FORM[found[1]], data } : null;
  } catch {
    return null;
  }
}

const isObject = (v) => v !== null && typeof v === 'object';

// Clothes and accessories a body can go without. A look that does not name
// one of them does not wear it.
const NO_CLOTHES = Object.freeze(Object.fromEntries([1, 5, 7, 9, 10].map((id) => [id, [0, 0]])));
const NO_PROPS = Object.freeze(Object.fromEntries([0, 1, 2, 6, 7].map((id) => [id, [-1, 0]])));

/** `look` with what a code holds, or null when it does not fit its body. */
export function withCode(look, { kind, data }) {
  if (kind === 'clothes') {
    if (data.model !== look.model || !isObject(data.clothes) || !isObject(data.props)) return null;
    const none = look.parents ? NO_CLOTHES : {};
    return { ...look, clothes: { ...look.clothes, ...none, ...data.clothes }, props: { ...NO_PROPS, ...data.props } };
  }
  if (!look.parents || !isObject(data.parents) || !Array.isArray(data.face)) return null;
  return complete({ ...look, ...Object.fromEntries(FACE.filter((k) => data[k] !== undefined).map((k) => [k, data[k]])) });
}

const BODIES = Object.freeze({ male: 'mp_m_freemode_01', female: 'mp_f_freemode_01' });

/** The ped of a saved outfit's `body`: male, female or the name of a ped. */
export const modelOf = (body) => BODIES[body] ?? body;

/** Why `look` cannot take what decode() returned, on a page with `tabs`, as
 * the name of a text, or null. The numbers of clothes mean others on the
 * other body, so those never fit. */
export function codeProblem(look, code, tabs) {
  if (!code) return 'BAD_CODE';
  if (code.kind === 'face') {
    if (!look.parents) return 'CODE_NOFACE';
    if (!tabs.includes('face') && !tabs.includes('parents')) return 'CODE_FACE';
  } else {
    if (!tabs.includes('clothes')) return 'CODE_CLOTHES';
    const { model } = code.data;
    if (typeof model === 'string' && model !== look.model) {
      return { [BODIES.male]: 'CODE_MALE', [BODIES.female]: 'CODE_FEMALE' }[model] ?? 'CODE_PED';
    }
  }
  return withCode(look, code) ? null : 'BAD_CODE';
}

// SPDX-License-Identifier: Apache-2.0
// An action that repeats while the mouse button is down. The release counts
// anywhere in the window, so it also ends when the button is drawn again.

const FIRST = 350; // ms before it repeats
const NEXT = 90; // ms between repeats

let timer = null;
let later = null; // runs at the release

/** End the action that is held, then do what waited for it. */
export function release() {
  if (timer === null) return;
  clearTimeout(timer);
  timer = null;
  const fn = later;
  later = null;
  fn?.();
}

/** Do `act` now, and again while the button stays down. */
export function hold(act) {
  release();
  const again = () => {
    timer = setTimeout(again, NEXT);
    act();
  };
  timer = setTimeout(again, FIRST);
  act();
}

/** Run `fn` now, or at the release while something is held. */
export function whenReleased(fn) {
  if (timer === null) fn();
  else later = fn;
}

/** Listen for the release on `target`, the window. */
export function initHold(target) {
  for (const type of ['pointerup', 'pointercancel', 'blur']) target.addEventListener(type, release);
}

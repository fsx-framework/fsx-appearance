// SPDX-License-Identifier: Apache-2.0
// A picture out of the game's own files. The game answers with an error, at
// once, as long as it has not read the file.

const AGAIN_MS = 250;
const GIVE_UP_MS = 10000;

/** Show `address` in `img`, asking again until the game has it. `instead`
 * runs when it does not come. */
export function patient(img, address, instead) {
  let since = null;
  let tries = 0;
  const again = () => {
    if (!img.isConnected) return;
    tries += 1;
    img.src = `${address}?${tries}`;
  };
  img.addEventListener('error', () => {
    since ??= Date.now();
    if (Date.now() - since >= GIVE_UP_MS) instead();
    else setTimeout(again, AGAIN_MS);
  });
  img.src = address;
}

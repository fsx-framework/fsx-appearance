// SPDX-License-Identifier: Apache-2.0
// A grid of numbered tiles, with pictures where there are some. It can hold
// thousands: only the rows in view exist.

import { tagOf, windowOf } from '../lib/look.js';
import { priceText } from '../lib/settings.js';
import { T } from '../lib/texts.js';
import { icon } from './icons.js';
import { button, part, S } from './state.js';

/** The price on a tile as text, or null. */
export function priceTag(tags, n) {
  const price = tagOf(tags, n);
  return price === null ? null : price === 0 ? T('bill.free') : priceText(price, S.settings.symbol);
}

/** `columns` tiles across. `picture(n)` gives an address or null, `none` the
 * number that stands for nothing, `tag(n)` a price as text or null, `sign` the
 * icon behind the numbers. */
export function makeGrid({ columns = 5, sign, picture = () => null, tag = () => null, none = null, pick }) {
  const box = part('div', 'grid scroll');
  const long = part('div', 'grid-long');
  box.append(long);
  const tiles = new Map();
  let [list, chosen, row, size, numbers] = [[], null, 0, 0, new Map()];

  function tile(n) {
    const node = button('tile', undefined, () => pick(n));
    const address = n === none ? null : picture(n);
    if (address) {
      const img = part('img');
      img.alt = '';
      img.src = address;
      img.addEventListener('error', () => { img.replaceWith(icon(sign)); node.classList.remove('with-picture'); });
      node.append(img);
      node.classList.add('with-picture');
    } else {
      node.append(icon(n === none ? 'none' : sign));
      node.classList.toggle('empty', n === none);
    }
    if (n !== none) node.append(part('b', '', String(numbers.get(n) ?? n)));
    const price = n === none ? null : tag(n);
    if (price) node.append(part('i', '', price));
    node.dataset.n = String(n);
    return node;
  }

  function draw() {
    if (!row) return;
    const [from, to] = windowOf(box.scrollTop, box.clientHeight, row, Math.ceil(list.length / columns));
    const seen = new Set();
    for (let i = from * columns; i < Math.min(list.length, to * columns); i += 1) {
      const n = list[i];
      seen.add(n);
      let node = tiles.get(n);
      if (!node) {
        node = tile(n);
        tiles.set(n, node);
        long.append(node);
      }
      node.style.transform = `translate(${(i % columns) * row}px, ${Math.floor(i / columns) * row}px)`;
      node.style.width = `${size}px`;
      node.style.height = `${size}px`;
      node.setAttribute('aria-pressed', String(n === chosen));
    }
    for (const [n, node] of tiles) {
      if (!seen.has(n)) {
        node.remove();
        tiles.delete(n);
      }
    }
  }

  function measure() {
    const gap = 6;
    if (!box.clientWidth) return;
    size = Math.floor((box.clientWidth - 8 - gap * (columns - 1)) / columns);
    row = size + gap;
    long.style.height = `${Math.ceil(list.length / columns) * row}px`;
    draw();
  }

  box.addEventListener('scroll', draw, { passive: true });
  const watch = new ResizeObserver(measure);
  watch.observe(box);

  return {
    node: box,
    /** Show the drawables `next`, `now` chosen, with the number of each. */
    show(next, now, named) {
      list = next;
      numbers = named;
      chosen = now;
      for (const node of tiles.values()) node.remove();
      tiles.clear();
      box.classList.toggle('empty', list.length === 0);
      measure();
      this.reveal();
    },
    choose(n) {
      chosen = n;
      draw();
      this.reveal(true);
    },
    /** Scroll to the chosen tile, when it is out of view. */
    reveal(near = false) {
      const at = Math.floor(list.indexOf(chosen) / columns) * row;
      if (at < 0 || !row) return;
      if (!near) box.scrollTop = at - box.clientHeight / 2 + row / 2;
      else if (at < box.scrollTop) box.scrollTop = at;
      else if (at + row > box.scrollTop + box.clientHeight) box.scrollTop = at + row - box.clientHeight;
    },
    step(by) {
      const at = list.indexOf(chosen);
      return list.length ? list[(at + by + list.length) % list.length] : null;
    },
  };
}

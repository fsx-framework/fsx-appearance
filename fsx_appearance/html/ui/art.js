// SPDX-License-Identifier: Apache-2.0
// The drawings on the clothing wheel: grey shapes with a dark outline on a
// 64 by 64 grid. Each shape is [tone, path], from the back to the front.

const NS = 'http://www.w3.org/2000/svg';

const ART = Object.freeze({
  hat: [
    ['mid', 'M11 39C10 22 19 13 31 13s20 9 21 23c-13-4-29-3-41 3z'],
    ['light', 'M24 35.500C24 25 26 17 31 13c6 3 10 12 11 21-6-.8-12-.5-18 1.500z'],
    ['dark', 'M11 39c13-7 29-8 41-3 6 2 9 6 10 10-8-4-17-5-26-3-9 2-19 2-25-4z'],
    ['light', 'M28.500 13a2.500 2 0 0 1 5 0z'],
    ['shine', 'M16 30c1-6 4-10 8-13M40 41c6-.5 11 0 16 2'],
  ],
  glasses: [
    ['line', 'M6 27 9 18l8-3M58 27l-3-9-8-3'],
    ['dark', 'M4 24h25l3 3 3-3h25l-2 14c-1 5-5 8-11 8-7 0-11-4-12-11l-3-4-3 4c-1 7-5 11-12 11-6 0-10-3-11-8z'],
    ['light', 'M8 28h18c0 9-3 14-10 14-4 0-6-2-6.500-5zM56 28H38c0 9 3 14 10 14 4 0 6-2 6.500-5z'],
    ['shine', 'M13 38l8-8M43 38l8-8M17 39l4-4M47 39l4-4'],
  ],
  ears: [
    ['line', 'M27 35C12 31 12 9 30 9c12 0 16 12 9 20'],
    ['mid', 'M23 27l9-7 22 24c3 4 3 7 0 9s-6 1-9-2z'],
    ['dark', 'M43 41l6-5 5 6c3 4 3 7 0 9s-6 1-9-2z'],
    ['light', 'M28 21a8 8 0 1 0 .1 0z'],
    ['dark', 'M28 26a3.200 3.200 0 1 0 .1 0z'],
    ['shine', 'M37 33l5 5.500'],
  ],
  neck: [
    ['chain', 'M10 8c1 18 9 29 22 31M54 8c-1 18-9 29-22 31'],
    ['light', 'M32 37l9 6-3 11-6 5-6-5-3-11z'],
    ['mid', 'M32 43l4.500 3-1.500 6-3 2.500-3-2.500-1.500-6z'],
    ['shine', 'M27 45l1 5'],
  ],
  top: [
    ['mid', 'M22 10 11 16C7 26 5 38 4 49l9 3 4-19v23h30V33l4 19 9-3c-1-11-3-23-7-33L42 10z'],
    ['dark', 'M22 10c3 8 6 12 10 14 4-2 7-6 10-14l-5-3H27z'],
    ['light', 'M22 10l-4 5 9 14 5-5c-4-2-7-6-10-14zM42 10l4 5-9 14-5-5c4-2 7-6 10-14z'],
    ['line', 'M32 24v32'],
    ['dark', 'M17 50h30v6H17zM4.500 45l9.500 3-1 4-9-3zM59.500 45 50 48l1 4 9-3z'],
    ['light', 'M22 37h6v7h-6zM36 37h6v7h-6z'],
    ['shine', 'M13 21c-2 5-3 11-4 17'],
  ],
  undershirt: [
    ['mid', 'M23 10 8 18 4 32l11 4 3-5v25h28V31l3 5 11-4-4-14-15-8c-3 6-15 6-18 0z'],
    ['light', 'M23 10c-1.500.8-3 1.600-4 2.200 4 10 22 10 26 0-1-.6-2.500-1.400-4-2.200-3 6-15 6-18 0z'],
    ['line', 'M18 31v-8M46 31v-8M22 51h20'],
    ['shine', 'M12 20l-3 8M23 29v14'],
  ],
  vest: [
    ['dark', 'M17 7h7c1 7 15 7 16 0h7l2 16 6 6v27H9V29l6-6z'],
    ['mid', 'M19 19h26l4 9v25H15V28z'],
    ['light', 'M19 19h26l2 5H17zM16 7h8l-1 12h-7zM40 7h8v12h-7z'],
    ['light', 'M18 35h8v13h-8zM28 35h8v13h-8zM38 35h8v13h-8z'],
    ['line', 'M18 39.500h8M28 39.500h8M38 39.500h8M9 36h6M9 45h6M49 36h6M49 45h6'],
    ['shine', 'M20 30h10'],
  ],
  bag: [
    ['line', 'M24 13V9c0-5 16-5 16 0v4'],
    ['dark', 'M12 32h-4c-2 0-3 2-3 4v11c0 3 2 4 4 4h3zM52 32h4c2 0 3 2 3 4v11c0 3-2 4-4 4h-3z'],
    ['mid', 'M12 30c0-12 7-18 20-18s20 6 20 18v22c0 4-2 6-6 6H18c-4 0-6-2-6-6z'],
    ['light', 'M18 37h28v13c0 3-1 4-4 4H22c-3 0-4-1-4-4z'],
    ['dark', 'M12 28c12 4 28 4 40 0v4c-12 4-28 4-40 0z'],
    ['light', 'M29 28h6v9h-6z'],
    ['line', 'M18 42h28'],
    ['shine', 'M18 24c2-4 5-6 9-7'],
  ],
  shoes: [
    ['mid', 'M6 22c5 2 10 1 14-3 3 6 11 13 22 16 9 2 16 4 17 11H6z'],
    ['light', 'M6 22c5 2 10 1 14-3l3 5c-4 4-10 6-17 5zM45 36c8 2 13 4 14 10H44c-2-4-1-8 1-10z'],
    ['dark', 'M4 45h56c1 5-1 8-6 8H11c-5 0-7-3-7-8z'],
    ['line', 'M28 26l-5 5M33 30l-5 5M38 33l-5 5'],
    ['light', 'M12 35c8 4 16 6 25 6l-2 4H12z'],
    ['shine', 'M9 49.500h30'],
  ],
  legs: [
    ['mid', 'M17 7h30l5 49H37l-5-30-5 30H12z'],
    ['light', 'M17 7h30l.7 7H16.300z'],
    ['dark', 'M12.500 51 12 56h15l.8-5zM51.500 51l.5 5H37l-.8-5z'],
    ['line', 'M32 14v12M17 24c4 0 7-3 8-10M47 24c-4 0-7-3-8-10M23 7v7M41 7v7'],
    ['shine', 'M20 29l-2 17M43 29l1.500 15'],
  ],
  bracelet: [
    ['dark', 'M32 14c15 0 26 6 26 14s-11 14-26 14S6 36 6 28s11-14 26-14zm0 7c-10 0-18 3-18 7s8 7 18 7 18-3 18-7-8-7-18-7z'],
    ['mid', 'M6 28c0 8 11 14 26 14s26-6 26-14v9c0 9-11 15-26 15S6 46 6 37z'],
    ['light', 'M25 41.600c5 .6 9 .6 14 0v9.800c-5 .8-9 .8-14 0z'],
    ['line', 'M13 38v9M19 40.300v9.700M45 40.300v9.700M51 38v9'],
    ['shine', 'M28.500 46.500h7'],
  ],
  watch: [
    ['dark', 'M24 18 26 4h12l2 14zM24 46l2 14h12l2-14z'],
    ['line', 'M25.500 9.500h13M25.500 54.500h13'],
    ['light', 'M47 29h5v6h-5z'],
    ['mid', 'M32 15a17 17 0 1 0 .1 0z'],
    ['light', 'M32 20.500a11.500 11.500 0 1 0 .1 0z'],
    ['line', 'M32 25v7.500l5 3'],
    ['shine', 'M19 27c1.500-4 4-6.500 7.500-8'],
  ],
  gloves: [
    ['dark', 'M34 56l-2-15-7-9c-2-4 2-6 5-4l6 5-2-19c0-4 5-4 6 0l2 13V9c0-4 6-4 6 0l1 18 3-15c1-4 6-3 6 1l-2 18 2-7c1-3 5-2 5 1-1 10-3 18-7 23l1 8z'],
    ['light', 'M10 58l-1-14-5-11c-1-4 3-6 5-3l5 7-1-20c0-4 6-4 6 0l2 13V13c0-4 6-4 6 0v17l3-14c1-4 6-3 6 1l-3 18 3-7c2-3 5-1 5 2-2 9-4 16-9 20v8z'],
    ['mid', 'M9.600 50h22.400v8H10z'],
    ['line', 'M15 38c4-2 9-2 13 0M21 30v3M27 30v3'],
    ['shine', 'M14 44h9'],
  ],
  mask: [
    ['dark', 'M9 22 4 26l1 7 6 2zM55 22l5 4-1 7-6 2z'],
    ['light', 'M32 6c15 0 23 8 23 21 0 16-9 31-23 31S9 43 9 27C9 14 17 6 32 6z'],
    ['mid', 'M28 6.200h8L34.500 20h-5z'],
    ['deep', 'M15 27c4-3 9-3 12 1-1 5-9 6-12-1zM49 27c-4-3-9-3-12 1 1 5 9 6 12-1z'],
    ['line', 'M22 41v.1M27 44v.1M37 44v.1M42 41v.1M25 49v.1M39 49v.1M32 40v.1M32 48v.1M32 32v3M21 14v.1M43 14v.1'],
    ['shine', 'M13 34c1 4 2 7 4 10'],
  ],
  hair: [
    ['mid', 'M9 7h9v50H9c-2 0-3-1-3-3V10c0-2 1-3 3-3z'],
    ['line', 'M18 12h7M18 17h7M18 22h7M18 27h7M18 32h7M18 37h7M18 42h7M18 47h7M18 52h7'],
    ['light', 'M31 9c2-2 4-1 5 1l12 29-5 3zM59 9c-2-2-4-1-5 1L42 39l5 3z'],
    ['ring', 'M38 42a6.500 6.500 0 1 0 .1 0zM52 42a6.500 6.500 0 1 0 .1 0z'],
    ['deep', 'M45 32.500a1.800 1.800 0 1 0 .1 0z'],
    ['shine', 'M12 13v34'],
  ],
});

/** The drawing of a piece, or null when there is none. */
export function art(name) {
  if (!Object.hasOwn(ART, name)) return null;
  const svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('viewBox', '0 0 64 64');
  svg.setAttribute('class', 'art');
  svg.setAttribute('aria-hidden', 'true');
  for (const [tone, d] of ART[name]) {
    // A chain and the grips of scissors: a dark line with a lighter one on it.
    for (const layer of tone === 'chain' || tone === 'ring' ? [`${tone}-back`, tone] : [tone]) {
      const path = document.createElementNS(NS, 'path');
      path.setAttribute('class', layer);
      path.setAttribute('d', d);
      svg.append(path);
    }
  }
  return svg;
}

// SPDX-License-Identifier: Apache-2.0
// The settings of the screen, each checked and with a default. Pure.

const bool = (v, fallback) => (typeof v === 'boolean' ? v : fallback);
const num = (v, fallback, min, max) => (typeof v === 'number' && v >= min && v <= max ? v : fallback);

export function settingsOf(raw) {
  const { screen = {}, sound = {}, money = {}, numbers = {}, wheel = {} } = raw !== null && typeof raw === 'object' ? raw : {};
  return Object.freeze({
    accent: /^#[0-9a-f]{6}$/i.test(screen.accent ?? '') ? screen.accent : '',
    size: num(screen.size, 100, 80, 130),
    opacity: num(screen.opacity, 92, 30, 100),
    motion: bool(screen.motion, true),
    side: screen.side === 'right' ? 'right' : 'left',
    volume: bool(sound.enabled, true) ? num(sound.volume, 30, 0, 100) : 0,
    game: bool(numbers.game, false),
    wheel: Object.freeze({
      size: num(wheel.size, 100, 70, 140),
      place: ['left', 'centre'].includes(wheel.place) ? wheel.place : 'right',
    }),
    symbol: typeof money.symbol === 'string' ? money.symbol : '$',
  });
}

/** A price in whole dollars as text. */
export function priceText(total, symbol = '$') {
  return `${symbol}${Math.round(total).toString().replace(/\B(?=(\d{3})+$)/g, ',')}`;
}

# Configuration

- [Change a setting](#change-a-setting)
- [What players can change](#what-players-can-change)
- [Settings](#settings): [shops](#shops), [clothes](#clothes), [outfits](#outfits), [clothing wheel](#clothing-wheel), [screen](#screen), [sound](#sound)
- [Colours](#colours)
- [Texts and languages](#texts-and-languages)
- [config.lua](#configlua)
- [What the core decides](#what-the-core-decides)

## Change a setting

Copy the line you want from [`settings.example.cfg`](../fsx_appearance/settings.example.cfg) into your `settings.cfg` and change the value:

```cfg
setr fsx:fsx_appearance:prices.enabled "false"
setr fsx:fsx_appearance:screen.side "right"
```

Then run `exec settings.cfg` in the server console. It counts for the next screen that opens. A new key needs a restart of the package.

A wrong value is ignored: the default stays, and the server console names the setting.

## What players can change

Players change [screen](#screen), [sound](#sound) and the way the [clothing wheel](#clothing-wheel) opens, its place and its size with the slider button of the screen. Everything else is yours alone.

| | |
|---|---|
| Your value | What every player starts with |
| A player's value | Counts over yours, for that player. Kept on their computer, for all their characters |
| A locked setting | Your value for everyone. Players no longer see it |

Lock settings by name, or all of them with `*`:

```cfg
setr fsx:fsx_appearance:locked "screen.accent screen.size"
```

## Settings

### Shops

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `store.blips` | `true` | `true`, `false` | Show the shops on the map |
| `store.key` | `E` | a key | Opens a shop or a wardrobe. Players can change it in the settings of the game |
| `prices.enabled` | `true` | `true`, `false` | Shops cost [money](shops.md#prices) |
| `leave.distance` | `5` | 0–50 metres | An open shop, wardrobe or locker room closes, without saving, when the player is this far from where it was opened. `0` leaves it open. New characters are not affected |

### Clothes

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `creation.clothes` | `true` | `true`, `false` | New characters choose every piece. `false` offers the [starter outfits](outfits.md#outfits-of-new-characters) only |
| `colours.all` | `false` | `true`, `false` | Also offer [colours without a texture](clothes.md#names-and-numbers) in the game. For servers with a pack that brings them |
| `numbers.game` | `false` | `true`, `false` | Show the [numbers of the game](clothes.md#names-and-numbers) on pieces and colours, as `config.lua` uses them |
| `fit.enabled` | `true` | `true`, `false` | A top brings the [arms](clothes.md#arms) that fit it |
| `pictures.enabled` | `true` | `true`, `false` | Show [pictures](pictures.md) where there are any |
| `pictures.address` | empty | an address | Where the pictures are. Empty uses the folder `pictures/` |

### Outfits

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `outfits.max` | `30` | 0–60 | Outfits a character can save |
| `outfits.share` | `true` | `true`, `false` | Players can hand an outfit to someone nearby |
| `outfits.hair` | `false` | `true`, `false` | An outfit also keeps hair and make-up |
| `uniform.duty` | `true` | `true`, `false` | [Work clothes](outfits.md#work-clothes) only while on duty |

### Clothing wheel

What it does is in [Clothing wheel](wheel.md).

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `wheel.enabled` | `true` | `true`, `false` | The wheel with its key and commands. `false` removes them, for a server with [another script](wheel.md#another-script-instead) for it. Needs a restart of the package |
| `wheel.key` | `Y` | a key | Opens the wheel. Players can change it in the settings of the game |
| `wheel.mode` | `hold` | `hold`, `press` | Open while the key is down, or until the next press |
| `wheel.place` | `right` | `left`, `centre`, `right` | Where it opens |
| `wheel.size` | `100` | 70–140 % | Size of the wheel |
| `wheel.vehicle` | `true` | `true`, `false` | Also in a vehicle |
| `wheel.moves` | `true` | `true`, `false` | The character moves for it. `false` changes the clothes at once |
| `wheel.stay` | `false` | `true`, `false` | Hats and glasses stay on when somebody is hit |

### Screen

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `screen.size` | `100` | 80–130 % | Size of the screen |
| `screen.opacity` | `92` | 30–100 % | How dark the side behind the panel is |
| `screen.accent` | empty | a colour | A colour such as `#2f80ed`. Empty uses `theme.accent` |
| `screen.side` | `left` | `left`, `right` | The side of the panel |
| `screen.motion` | `true` | `true`, `false` | The camera glides. `false` cuts |

### Sound

| Setting | Default | Values | Meaning |
|---|---|---|---|
| `sound.enabled` | `true` | `true`, `false` | Sounds |
| `sound.volume` | `30` | 0–100 % | Volume |

## Colours

The screen uses the colours of [fsx_lib](https://github.com/fsx-framework/fsx-lib/blob/main/docs/configuration.md#colours). To change them for this screen only:

```cfg
setr fsx:fsx_appearance:theme.accent "#2f80ed"
```

## Texts and languages

The texts are in `locales/`: English, German, Spanish and French. The server's language counts:

```cfg
setr fsx_locale "de"
```

For another language, copy `locales/en.json` to `locales/<language>.json` and translate it. A text that is missing shows in English.

## config.lua

These are not in `settings.cfg`. An update replaces the file, so note your changes. Restart the package after a change. Prices are in whole dollars, distances in metres.

**Often changed**

| Key | Meaning |
|---|---|
| `shops`, `stores` | [Kinds of shops and their places](shops.md) |
| `prices.items` | [Prices of single items](shops.md#prices-of-single-items) |
| `money` | [How prices are written, and which accounts pay](shops.md#accounts) |
| `wardrobes` | [Rooms with the saved outfits](shops.md#wardrobes) |
| `lockers`, `uniforms` | [Work clothes](outfits.md#work-clothes) |
| `starters` | [Outfits of new characters](outfits.md#outfits-of-new-characters) |
| `rules`, `sets`, `peds`, `fit.arms` | [Clothes](clothes.md) |
| `wheel` | [What is on the clothing wheel, its commands and its moves](wheel.md#for-owners) |
| `creation.tabs` | The tabs of a new character, in order |
| `commands` | The names of the commands. `''` turns one off. `staffAliases` are more names of `/pedmenu` |

**Limits**

| Key | Default | Meaning |
|---|---|---|
| `store.radius` | 3 | How far a [place](shops.md#where-a-shop-can-be-used) without a `radius` of its own reaches |
| `outfits.distance` | 5 | How far away a player can be who gets an outfit |
| `reload.wait` | 20 | Seconds between two uses of `/reloadlook` |
| `rate.burst`, `rate.perSecond` | 8, 2 | Requests a player can make at once, and per second after that |
| `settleMs` | 500 to 8000 | Waits, in milliseconds, before asking the core again how a change ended |
| `limits.model` | 8000 | The longest wait for a model, in milliseconds |
| `fadeMs` | 350 | How long a fade takes |

## What the core decides

Prices, shops and clothes are all set in this package. It uses these names and numbers from `fsx.toml`:

| What | In `fsx.toml` | In [`config.lua`](#configlua) |
|---|---|---|
| Accounts that pay | `[economy.accounts.<kind>]` | `money.accounts` |
| Decimals of the money | `minor_digits` of `[economy]` | `money.digits` must be the same |
| Jobs, gangs and their grades | `[groups.<id>]` | `groups` of shops, lockers, uniforms and rules |

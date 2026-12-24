# Shops

Everything here is in `config.lua`. Restart the package after a change.

- [Kinds of shops](#kinds-of-shops)
- [Places](#places): [where a shop can be used](#where-a-shop-can-be-used), [shopkeepers](#shopkeepers)
- [Prices](#prices): [single items](#prices-of-single-items), [accounts](#accounts)
- [Who may use a place](#who-may-use-a-place)
- [Wardrobes](#wardrobes)

## Kinds of shops

```lua
shops = {
    barber = {
        label = 'shop.barber', use = 'use.barber', tabs = { 'hair', 'makeup' },
        prices = { piece = 20, hair = 35 },
        blip = { sprite = 71, colour = 47, scale = 0.7 }, radius = 12.0,
    },
}
```

| Field | Meaning |
|---|---|
| `label` | The name on the map and on the screen: a text, or a key of `locales/` |
| `use` | The line beside the key E |
| `tabs` | What it offers: `body`, `parents`, `face`, `hair`, `makeup`, `skin`, `clothes`, `tattoos`, `outfits` |
| `prices` | [Prices](#prices) |
| `blip` | [Sprite and colour](https://docs.fivem.net/docs/game-references/blips/) on the map. Leave it out for none |
| `radius` | [How far the shop reaches](#where-a-shop-can-be-used), in metres |
| `marker` | `true` shows a marker at the place |
| `ped` | A [shopkeeper](#shopkeepers). Leave it out for none |

Add your own kind with a name of its own.

## Places

```lua
stores = {
    { shop = 'barber', x = -814.22, y = -183.70, z = 37.57, heading = 116.9 },
    { shop = 'clothing', x = 105.2, y = -1303.0, z = 28.8, label = 'Stage wardrobe', prices = { piece = 200 }, radius = 4.0 },
}
```

`shop` is the kind. A place can replace what its kind says: `label`, `use`, `tabs`, `prices`, `blip`, `radius`, `marker` and `ped`. `blip = false` and `ped = false` mean none, `prices = false` means free.

### Where a shop can be used

Players press E anywhere within `radius` of the place. If the place is inside a building, players more than 3 metres away must be in the same building, so the shop does not open from the street. Put the place near the middle of the room and choose a `radius` that covers it.

### Shopkeepers

The shops have no shopkeepers. To add one, name a [ped](https://docs.fivem.net/docs/game-references/ped-models/) at a place:

```lua
stores = {
    -- at the place, looking towards `heading`
    { shop = 'barber', x = -814.22, y = -183.70, z = 37.57, heading = 116.9, ped = 's_m_m_hairdress_01' },
    -- on a spot of its own
    { shop = 'barber', x = 136.78, y = -1708.40, z = 29.29,
        ped = { model = 's_m_m_hairdress_01', x = 134.6, y = -1707.9, z = 29.29, heading = 140.0 } },
}
```

For one in every shop of a kind, write `ped = 's_m_m_hairdress_01'` at the kind in `shops`.

The ped is only there to be seen: players use the shop in the same way.

## Prices

`prices` stands at a kind of shop, or at one place:

```lua
prices = { piece = 25, top = 45, shoes = 40 }  -- by category; 25 for all others
prices = { total = 500 }                       -- the whole purchase, whatever it is
prices = { visit = 20, piece = 25 }            -- 20 once, and 25 for each thing
prices = false                                 -- free
```

To make every shop free, set `prices.enabled` to `false` in the [settings](configuration.md#shops).

| Key | Costs |
|---|---|
| `total` | The whole purchase. No other price counts |
| `visit` | Once, when anything changed, on top of the others |
| `piece` | Each changed part without a price of its own |
| `top`, `undershirt`, `legs`, `shoes`, `neck`, `bag`, `vest`, `mask`, `decals` | That piece of clothing |
| `hat`, `glasses`, `ears`, `watch`, `bracelet` | That accessory |
| `parents`, `face`, `eyes`, `hair` | That part of the person |
| `beard`, `brows`, `chest`, `makeup`, `blush`, `lipstick` | That part of hair and make-up |
| `blemishes`, `ageing`, `complexion`, `sundamage`, `freckles`, `bodymarks` | That part of the skin |
| `tattoo`, `untattoo` | Each new tattoo, each one removed |

A price of 0 is free. Taking a piece off is free, and so is what the character wears already or has in a saved outfit. Arms are free.

### Prices of single items

The list `prices.items` goes before the prices of the shop:

```lua
prices = {
    enabled = true,
    items = {
        { piece = 'top', body = 'male', drawables = { 4, { 20, 25 } }, price = 350 },
        { piece = 'hat', drawables = { 46 }, textures = { 2 }, price = 0 },
        { piece = { 'watch', 'bracelet' }, shop = 'jeweller', price = 900 },
    },
}
```

| Field | Meaning |
|---|---|
| `piece` | A name from the table above: clothes, accessories or `hair`. Or a list of names |
| `drawables` | Numbers and `{ first, last }`. Without it, all |
| `textures` | Only these colours |
| `body` | `male` or `female`. Without it, both |
| `shop` | Only in this kind of shop |
| `price` | In whole dollars. 0 is free |

The first entry that fits counts. The screen shows the numbers of items and colours with [`numbers.game`](clothes.md#names-and-numbers). Numbers can [move](clothes.md#clothing-packs) when you add or remove a clothing pack.

The list has no effect in a shop with `total` or without prices. A tile shows the price of its first colour.

### Accounts

```lua
money = { symbol = '$', digits = 2, accounts = { 'cash', 'bank' } }
```

`digits` are the decimal places of your currency in the core. The first account with enough money pays the whole bill.

## Who may use a place

Kinds, places, wardrobes, [rules](clothes.md#clothes-for-some-players) and [bodies](clothes.md#other-bodies) take these fields. One that fits is enough. Without any, everybody may.

| Field | Who |
|---|---|
| `groups = { police = 2 }` | Members of a job or a gang from this grade on |
| `duty = true` | With `groups`: only while on duty |
| `ace = 'my.permission'` | Players with this permission |
| `citizens = { 'K7M2P9QX' }` | Characters by one of their numbers in the core, such as the citizen ID |

## Wardrobes

In a wardrobe, players change into their saved outfits for free:

```lua
wardrobes = {
    { label = 'Clubhouse', x = 981.0, y = -101.9, z = 74.8, groups = { lostmc = 0 } },
}
```

It opens within `radius` of the place, 3 metres without one. A marker shows it; `marker = false` hides that.

A script can open one anywhere with [`openWardrobe`](scripting.md#on-the-server).

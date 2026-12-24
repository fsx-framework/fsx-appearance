# Clothes

Everything here is in `config.lua`. Restart the package after a change.

- [Names and numbers](#names-and-numbers)
- [Clothes for some players](#clothes-for-some-players)
- [Sets](#sets)
- [Arms](#arms)
- [Clothing packs](#clothing-packs)
- [Other bodies](#other-bodies)

## Names and numbers

`config.lua` names each piece:

| Clothes | Accessories |
|---|---|
| `top`, `undershirt`, `arms`, `legs`, `shoes`, `neck`, `bag`, `vest`, `mask`, `decals` | `hat`, `glasses`, `ears`, `watch`, `bracelet` |

A piece is `{ drawable, texture }`: the numbers of the game for the piece and its colour, both counted from 0.

The screen leaves out clothes that only a newer version of the game can show and clothes that show nothing, and counts the rest 1, 2, 3. To see the numbers of the game on the pieces and colours while you write `config.lua`:

```cfg
setr fsx:fsx_appearance:numbers.game "true"
```

Some colours of the game have no texture and show black and white squares. The screen leaves those out too. If a pack on your server brings these textures, show the colours:

```cfg
setr fsx:fsx_appearance:colours.all "true"
```

## Clothes for some players

A rule keeps clothes for those who fit it. For everybody else the screen does not offer them, and the server refuses them.

```lua
rules = {
    -- Police vests
    { piece = 'vest', body = 'male', drawables = { { 1, 12 }, 15 }, groups = { police = 0 } },
    -- One colour of a hat, for one character
    { piece = 'hat', drawables = { 46 }, textures = { 2 }, citizens = { 'K7M2P9QX' } },
    -- This shop has these tops only
    { piece = 'top', body = 'female', shop = 'clothing', drawables = { { 0, 120 } }, only = true },
}
```

| Field | Meaning |
|---|---|
| `piece` | A name, or a list of names |
| `drawables` | Numbers and `{ first, last }`. Without it, all |
| `textures` | Only these colours |
| `body` | `male` or `female`. Without it, both |
| `shop` | Only in this kind of shop |
| `only` | Turns the rule around: nothing else of the piece is offered |
| `groups`, `duty`, `ace`, `citizens` | [Who fits](shops.md#who-may-use-a-place). Without any, the rule counts for everybody |

A character that wears such a piece already keeps it. [Work clothes](outfits.md#work-clothes) and `/pedmenu` ignore the rules.

## Sets

Buttons above the clothes that show a part of them:

```lua
sets = {
    { label = 'Summer', body = 'male', piece = 'top', drawables = { 0, 1, { 5, 9 } } },
}
```

## Arms

A top needs arms that fit, or the character has holes. With `fit.enabled` the package takes them from the game when a player chooses a top. Clothing packs often do not name them. Then add them:

```lua
fit = { enabled = true, arms = { male = { [430] = 4 }, female = {} } }
```

This gives male top 430 the arms 4.

## Clothing packs

Clothes of streamed packs show with the others. A look remembers the pack of each piece and its number in it. When you add or remove another pack, the numbers of the game move, and the characters still wear the same clothes. The numbers in `config.lua` do not move with them: check your rules, sets, arms and prices after such a change.

To use this, the pack needs a name of its own in its `.meta` file (`dlcName`). The package reads it.

## Other bodies

Players see female and male only, also in `/pedmenu`. To give some of them other peds, allow the permission `appearance.peds`, or name them in `config.lua`:

```lua
peds = {
    { models = 'all', ace = 'appearance.peds' },
    { models = { 'a_c_retriever', 'a_c_cat_01' }, citizens = { 'K7M2P9QX' } },
}
```

`'all'` is the list in `data/peds.json`. Add your own peds there. Such a ped has clothes, but no face, hair or tattoos to change.

What a new character can be is up to the character script. With `fsx_characters`, set `peds` in its `config.lua`.

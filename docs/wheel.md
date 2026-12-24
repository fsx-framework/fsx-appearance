# Clothing wheel

- [Use it](#use-it)
- [Commands](#commands)
- [What happens to the clothes](#what-happens-to-the-clothes)
- [For owners](#for-owners)
- [Another script instead](#another-script-instead)

## Use it

![The clothing wheel](images/wheel.jpg)

Hold **Y**. The wheel opens beside the character, and you can walk on.

| What | How |
|---|---|
| Take a piece off, put it on again | Click it. A coloured part is off |
| Wear it another way | Click the round button beside it, or right click the piece |
| Everything on again, everything off | The two buttons in the middle |
| Close it | Let go of the key. If it opens with one press: the key again, Escape, or a click beside the wheel |

Dark parts have nothing to take off. Another way to wear a piece can be:

| Piece | Ways |
|---|---|
| Top | Jacket open or closed, hood up or down, sleeves rolled up |
| Hat | Visor up or down, cap forwards or backwards |
| Legwear, shoes | Trousers over or in the boots |
| Neck | Chain over or under the shirt |

The game decides which clothes have one.

## Commands

| Command | Piece |
|---|---|
| `/hat`, `/glasses`, `/ears`, `/mask` | Head |
| `/neck`, `/top`, `/undershirt`, `/vest`, `/bag` | Upper body |
| `/gloves`, `/watch`, `/bracelet` | Hands |
| `/pants`, `/shoes` | Legs |
| `/hair` | Ties long hair, and opens it again |
| `/jacket`, `/visor` | Wears the top or the hat another way |
| `/clothes` | Puts everything on again. When all is on, takes it off |

Each one takes a piece off, and puts it on the next time.

## What happens to the clothes

- Nothing is saved. After joining again, the character wears everything.
- A shop, a wardrobe and an outfit see the character with everything on. New clothes are worn whole.
- A top comes off together with the undershirt, the decals and the arms that belong to it.
- A hat or glasses that somebody knocked off can be put on again.
- Without the vest, the armour stays.

It does not work while the character is dead, falls, lies on the ground, is under water or in handcuffs, or while a shop is open. [Clothes a job requires](scripting.md#clothes-a-job-requires) stay on.

## For owners

[Settings](configuration.md#clothing-wheel) such as the key are in `settings.cfg`. The rest is in `wheel` of `config.lua`:

| Key | Meaning |
|---|---|
| `pieces` | What is on the wheel, clockwise from the top. Without a piece here, players cannot take it off |
| `fixed` | Those of them that can only be worn another way, not taken off |
| `undress` | What the button for everything takes off. `{}` turns it off |
| `styles` | Pieces that can be worn another way |
| `commands`, `styleCommands`, `allCommand` | The names of the commands. `''` turns one off |
| `bare` | What a body wears where a piece is off, for packs that replace clothes of the game |
| `tied`, `long` | The tied hair of each body, and the styles that can be tied |
| `clips` | The move for each piece: animation, length, and when the clothes change |

For a server where nobody undresses in public, this leaves the head, the hands and the bag, and jackets can still be opened:

```lua
-- in Config.wheel
local wheel = {
    pieces = { 'hat', 'glasses', 'ears', 'neck', 'top', 'bag', 'bracelet', 'watch', 'gloves', 'mask' },
    fixed = { 'top' },
    undress = {},
}
```

## Another script instead

If your server already has a script to take clothes off, turn this one off in `settings.cfg` and restart the package:

```cfg
setr fsx:fsx_appearance:wheel.enabled "false"
```

The wheel, its key and its commands are gone, and so are its options for players. Shops, outfits and everything else stay.

- What the other script takes off is not lost: the character still owns it, and shops and wardrobes show it.
- After a purchase or a change of outfit the character wears everything. `fsx_appearance:changed` tells the other script, so it can forget what was off.

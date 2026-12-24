# Scripting

- [On the server](#on-the-server)
- [On the client](#on-the-client)
- [Take clothes off](#take-clothes-off)
- [Events](#events)
- [Clothes in functions](#clothes-in-functions)
- [Examples](#examples)
- [Clothes a job requires](#clothes-a-job-requires)
- [The creation of a character script](#the-creation-of-a-character-script)
- [The form of a look](#the-form-of-a-look)

## On the server

`exports.fsx_appearance:openEditor(source, options)`. The functions wait for the core, so call them from an event, a command or a thread, not while your file loads.

| Function | What it does | Returns |
|---|---|---|
| `getPlayerAppearance(source)` | The saved [look](#the-form-of-a-look) | A table, or `nil` without one |
| `getWornAppearance(source, worn, kept)` | The saved look in the clothes of `worn`, which came from the player's game. Only clothes the character owns or was given count. With `kept = true`, `worn` is an earlier answer of this function, and all of it counts | The same |
| `setPlayerAppearance(source, look)` | Saves a look and puts it on | `true`, or `false` and a code |
| `openEditor(source, options)` | Opens the screen anywhere: `{ tabs, prices, label, shop }` | `true`, or `false` and a code |
| `openWardrobe(source, label)` | Opens the saved outfits | `true`, or `false` and a code |
| `openUniforms(source, group, boss)` | Opens the [work clothes](outfits.md#work-clothes) of a group. The player must be a member. From grade `boss` on they can change them | `true`, or `false` and a code |
| `openCreation(source, again)` | Opens the screen of a new character. With `again = true` also for one that has a look | `true`, or `false` and a code |
| `limitBodies(source, models)` | Which peds a new character can be: `'all'`, or a list of ped names. For character scripts, before they open the creation. Holds until the character is closed. `nil` ends it: then male, female and the [other bodies](clothes.md#other-bodies) of the player | `true` |
| `setRequiredClothes(source, clothes)` | [Clothes the player must wear](#clothes-a-job-requires), or `nil` to end it | `true`, or `false` and a code |
| `getOutfits(source)` | The saved outfits | `{ { n, name, clothes, props }, … }` |
| `addOutfit(source, name, clothes)` | Gives the player an outfit | `true`, or `false` and a code |

A function raises an error when the player has no character yet.

```lua
RegisterCommand('makeover', function(source)
    exports.fsx_appearance:openEditor(source, {
        tabs = { 'hair', 'makeup' }, label = 'Mobile stylist', prices = { visit = 80 },
    })
end)
```

`tabs` and `prices` work as in [`config.lua`](shops.md#kinds-of-shops). Without `prices` it is free.

| Code | Meaning |
|---|---|
| `NO_LOOK` | The character has no look yet |
| `HAS_LOOK` | It has one already |
| `REQUIRED` | The player must wear certain clothes now |
| `OTHER_BODY` | It does not fit the body |
| `NOT_ALLOWED`, `OFF_DUTY` | Not a member, or not on duty |
| `BAD_LOOK`, `INVALID_ARGUMENT` | The table is not valid |
| `OUTFITS_FULL` | No room for another outfit |
| `UNAVAILABLE` | The core does not answer |

## On the client

| Function | What it does |
|---|---|
| `getPedAppearance(ped)` | What a ped wears now: `model`, `clothes` and `props`. Not its face, hair and tattoos |
| `setPedAppearance(ped, look)` | Puts a look on a ped that has the model of the look. Nothing is saved |
| `isOpen()` | Whether the screen is open |
| `closeEditor()` | Closes it without saving |
| `openCreation(options)` | [For character scripts](#the-creation-of-a-character-script) |

## Take clothes off

On the client. `piece` is a name from the [clothing wheel](wheel.md#commands), such as `mask`, or `all`. Call them from a thread: they wait for the move of the character.

| Function | What it does | Returns |
|---|---|---|
| `takeOff(piece)` | Takes a piece off | `true`, or `false` and a code |
| `putOn(piece)` | Puts it on again | `true`, or `false` and a code |
| `otherStyle(piece)` | Wears it another way | `true`, or `false` and a code |
| `getPiece(piece)` | How a piece is now | `on`, `off`, or `none` when the player wears nothing there |
| `openWheel()`, `closeWheel()` | Open and close the wheel | `openWheel`: whether it opened |
| `blockWheel(on)` | With `true` nothing can be taken off or put on, until your script calls it with `false` or stops | |

```lua
-- somebody is searched
exports.fsx_appearance:takeOff('mask')
exports.fsx_appearance:blockWheel(true)
```

| Code | Meaning |
|---|---|
| `NOT_NOW` | Not possible in this moment, or blocked |
| `NOTHING_ON`, `NOTHING_OFF` | There is nothing to take off, or to put on |
| `NO_STYLE` | It cannot be worn another way |
| `REQUIRED` | The player must wear it now |
| `NOT_FOUND` | It is not on the wheel |
| `WAIT` | The character is still busy with another piece |

`getPedAppearance` and saved looks count a piece that is off as worn.

## Events

On the server, with `AddEventHandler`:

| Event | Arguments | When |
|---|---|---|
| `fsx_appearance:saved` | `source`, `{ kind, shop, changed, paid, new }` | A look was saved on the screen. `changed` lists the parts, `paid` is in whole dollars |
| `fsx_appearance:opened` | `source`, `kind` | The screen opens |
| `fsx_appearance:closed` | `source`, `kind`, `saved` | It closed |
| `fsx_appearance:created` | `source`, `look` | A new character has its look |
| `fsx_appearance:creationLeft` | `source` | The player went back without one |
| `fsx_appearance:uniform` | `source`, `group`, `id` | Work clothes were put on |

`kind` is `shop`, `wardrobe`, `locker`, `creation` or `staff`.

On the client:

| Event | Arguments | When |
|---|---|---|
| `fsx_appearance:changed` | | The player wears something else |
| `fsx_appearance:worn` | `piece`, `state` | A piece was taken off, put on or turned: `on` or `off`. `piece` can be `all` |
| `fsx_appearance:opened`, `fsx_appearance:closed` | `kind`; `kind`, `saved` | As on the server |

## Clothes in functions

`clothes` are named pieces, as in `config.lua`, or the fields `clothes` and `props` of a look:

```lua
local overall = { top = { 0, 1 }, undershirt = { 59, 1 }, legs = { 36, 0 }, arms = { 0, 0 } }
```

The numbers differ between the bodies. Look at `getPlayerAppearance(source).model` first.

## Examples

Use the look of a player on another ped, such as one in a menu or a photo:

```lua
-- server
RegisterNetEvent('my_script:look', function()
    local src = source
    TriggerClientEvent('my_script:look', src, exports.fsx_appearance:getPlayerAppearance(src))
end)

-- client: `ped` has the model `look.model` already
RegisterNetEvent('my_script:look', function(look)
    if look then exports.fsx_appearance:setPedAppearance(ped, look) end
end)
```

Give a player an outfit as a reward:

```lua
local ok, code = exports.fsx_appearance:addOutfit(source, 'Race winner', {
    top = { 0, 1 }, undershirt = { 59, 1 }, legs = { 36, 0 }, arms = { 0, 0 },
})
if not ok then print('no outfit: ' .. code) end
```

React to a purchase:

```lua
AddEventHandler('fsx_appearance:saved', function(source, info)
    if info.paid > 0 then
        print(('%s paid %d at %s'):format(GetPlayerName(source), info.paid, info.shop or 'a script'))
    end
end)
```

Close the screen before a cutscene:

```lua
-- client
if exports.fsx_appearance:isOpen() then exports.fsx_appearance:closeEditor() end
```

## Clothes a job requires

```lua
exports.fsx_appearance:setRequiredClothes(source, overall)
-- when the work is over
exports.fsx_appearance:setRequiredClothes(source, nil)
```

Nothing is saved. Shops and wardrobes stay closed, `/reloadlook` brings the required clothes back, and the [clothing wheel](wheel.md) does not take them off.

## The creation of a character script

The manifest has `fsx_looks 'scene'`. A character script that finds this line opens the screen before the character enters the world:

```lua
-- client, in a thread. The screen is dark, and the player's ped stands frozen
-- where the camera should look at it.
local ok, code = exports.fsx_appearance:openCreation({
    name = 'Ada Lovelace', model = 'mp_f_freemode_01', heading = 140.0,
    sky = { hour = 18, weather = 'CLEAR' }, back = true,
})
```

`false` with a code, for example `HAS_LOOK`, or without one, means the screen did not open: fade in and let the player continue. Otherwise the screen fades in. When the player is done, it is dark again, the ped is still frozen, and `isOpen()` is `false`. The server hears `fsx_appearance:created` or, with `back`, `fsx_appearance:creationLeft`.

## The form of a look

All values are whole numbers. The keys of the inner tables are text.

| Field | |
|---|---|
| `model` | The name of the ped model |
| `parents` | `{ mother, father, shape, skin }`, the last two in percent. Optional: `skinMother`, `skinFather`, `third`, `thirdMix` |
| `face` | 20 numbers from -100 to 100 |
| `hair` | `{ style, colour, highlight, texture, fade }`. `fade` is -1 for that of the style |
| `eyes` | The eye colour |
| `overlays` | `['1'] = { style, strength, colour, colour2 }`: beard and so on, by the [number of the game](https://docs.fivem.net/natives/?_0x48F44967FA05CC1E). Style -1 is none |
| `clothes`, `props` | `['11'] = { drawable, texture }`, by the number of the game. Saved pieces also have the clothing pack and the number in it |
| `tattoos` | `{ { name, strength }, … }`, by the names in `data/marks.json` |

Peds other than the two online characters have `model`, `clothes` and `props`.

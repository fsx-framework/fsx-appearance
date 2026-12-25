# Outfits

- [Saved outfits](#saved-outfits)
- [Work clothes](#work-clothes)
- [Add work clothes in the game](#add-work-clothes-in-the-game)
- [Outfits of new characters](#outfits-of-new-characters)

## Saved outfits

Players save outfits in clothing shops and wear them there and in [wardrobes](shops.md#wardrobes). `outfits.max` sets how many. An outfit belongs to a body: it can only be worn with that body.

With `outfits.share`, a player can hand a copy to someone nearby, who is asked first. The clothes in a received outfit count as owned and cost nothing.

## Work clothes

![Work clothes](images/work.jpg)

A room for a group, in `config.lua`:

```lua
lockers = {
    { label = 'use.locker', group = 'police', boss = 2, x = 454.91, y = -990.89, z = 30.69 },
}
```

| Field | Meaning |
|---|---|
| `group` | The ID of a job or a gang in the core |
| `boss` | From this grade on, members can add and delete outfits there. Leave it out for nobody |
| `label` | The line beside the key E |
| `radius` | How far the room reaches, in metres. 3 without one |
| `marker` | `false` hides the marker |

Its outfits:

```lua
uniforms = {
    police = {
        { label = 'Patrol', grade = 0, body = 'male', wear = {
            top = { 55, 0 }, undershirt = { 58, 0 }, arms = { 0, 0 }, legs = { 35, 0 }, shoes = { 25, 0 }, hat = { 46, 0 },
        } },
    },
}
```

| Field | Meaning |
|---|---|
| `grade` | Members see it from this grade on |
| `body` | `male` or `female` |
| `wear` | [Pieces](clothes.md#names-and-numbers). What is not named stays as it is. `{ -1, 0 }` takes an accessory off |

Work clothes are free and do not replace the saved look. "Your own clothes" puts that back on. With `uniform.duty`, the room is open only while on duty.

## Add work clothes in the game

1. Go to the room with a character of the grade `boss` or higher.
2. Put the clothes together in the tab Clothes.
3. In the tab Work clothes choose Save as work clothes, a name and the lowest grade.

They are saved in the core for the whole server. Each group sees its own.

## Outfits of new characters

With `creation.clothes` set to `false`, new characters choose one of these. They are also what a new character wears when the screen opens.

```lua
starters = {
    male = {
        { label = 'outfit.street', wear = { arms = { 0, 0 }, legs = { 0, 0 }, shoes = { 1, 0 }, undershirt = { 15, 0 }, top = { 0, 0 } } },
    },
}
```

Staff can add more in the game: `/pedmenu`, put the clothes together, then Outfits of new characters.

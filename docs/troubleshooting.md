# Troubleshooting

Look at the server console first. Lines of the package start with `[fsx_appearance]`.

- [Shops](#shops)
- [Clothes](#clothes)
- [Clothing wheel](#clothing-wheel)
- [Outfits](#outfits)
- [Pictures](#pictures)
- [Settings](#settings)

## Shops

| Problem | What to do |
|---|---|
| "This character has no look yet." | The character was made without the screen. Staff can open it with `/pedmenu <player>`, or a script with [`openCreation`](scripting.md#on-the-server) |
| "The server cannot do that right now." | The core does not answer, or the package is not [approved](installation.md#install). Restart the core after you approve it |
| "You do not have enough money." with money on the account | One account must pay the whole bill. Check that `money.accounts` in `config.lua` names accounts of your core |
| "You cannot change your clothes now." | A script [requires clothes](scripting.md#clothes-a-job-requires) and did not end it |
| Prices are a hundred times too high or too low | `money.digits` in `config.lua` must be that of your currency in the core |
| The line with the key E does not show in a shop | The place is outside the building, or `radius` is too small. See [Where a shop can be used](shops.md#where-a-shop-can-be-used) |
| A shopkeeper stands in a wall or in the air | Give the [`ped`](shops.md#shopkeepers) a position of its own |

## Clothes

| Problem | What to do |
|---|---|
| Holes at the arms | Add the [arms](clothes.md#arms) of this top |
| A piece shows black and white squares | The game has no texture for this colour. The character has it from before, or `colours.all` is on without a [pack](clothes.md#names-and-numbers) that brings the textures |
| A piece is not offered | A [rule](clothes.md#clothes-for-some-players) keeps it for others, or only the [newer version of the game](clothes.md#names-and-numbers) can show it |
| Characters wear other clothes after a clothing pack changed | The pack has no name of its own. See [Clothing packs](clothes.md#clothing-packs) |
| A phone or a cup hangs on the character | `/reloadlook` |

## Clothing wheel

| Problem | What to do |
|---|---|
| The key does nothing | The game keeps the key a player had first. Change it in the settings of the game under Key Bindings, FiveM. The wheel stays closed under water, in handcuffs, and while another menu is open |
| Two scripts take clothes off | Turn this one [off](wheel.md#another-script-instead) |
| Another script has the same command | Rename or remove it in [`wheel.commands`](wheel.md#for-owners) |
| Other clothes show where a piece is off | A clothing pack replaces clothes of the game. Name another number in [`wheel.bare`](wheel.md#for-owners) |
| Gloves cannot be taken off | The game knows no arms for this top. Add its [arms](clothes.md#arms) |
| A jacket cannot be opened | The game or the pack has no open one |

## Outfits

| Problem | What to do |
|---|---|
| "For another body" | The outfit was saved with the other body |
| The room with work clothes does not open | The player is not a member, or not on duty. See `uniform.duty` in the [settings](configuration.md#outfits) |
| A leader cannot add work clothes | The grade is below `boss` of the [room](outfits.md#work-clothes) |

## Pictures

| Problem | What to do |
|---|---|
| The shops show numbers | [Download the pictures](pictures.md#download-the-pictures) or make them, then restart the package. Check `pictures.enabled` |
| "cannot write" in the console | The server may not write into the folder of the package |
| Pictures are empty | Start the command again with the [piece](pictures.md#make-the-pictures). The computer was too slow to load the clothes |

## Settings

| Problem | What to do |
|---|---|
| A setting does not change | Run `exec settings.cfg` in the server console. The line needs `setr`, and no `#` in front |
| One player sees another screen | They chose it themselves. [Lock the setting](configuration.md#what-players-can-change) to use yours |

Still stuck? Ask on the [Discord](https://discord.gg/6qzN7UUNaG).

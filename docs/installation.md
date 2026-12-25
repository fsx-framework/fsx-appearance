# Installation

- [Before you start](#before-you-start)
- [Install](#install)
- [Permissions](#permissions)
- [Check that it works](#check-that-it-works)
- [Leave parts out](#leave-parts-out)
- [Update](#update)
- [Remove](#remove)

## Before you start

| You need | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer, with the modules `identity`, `groups` and `economy` |
| [fsx_lib](https://github.com/fsx-framework/fsx-lib) | 0.1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

`fsx.toml` needs this line, so that you can approve packages:

```toml
resource_policy = "resources.approved.toml"
```

**Only one script may change how characters look.** Remove other clothing, barber and tattoo scripts from `server.cfg`.

## Install

1. Copy the `fsx_appearance` folder into your server's `resources`. Keep the folder name.

   For pictures in the shops, also copy the [pictures](pictures.md#download-the-pictures) into it. They are a second download.

2. Add it to `server.cfg`, after the core and the library:

   ```cfg
   exec settings.cfg

   ensure fsx_core
   ensure fsx_lib
   set fsx_presentation fsx_lib
   ensure fsx_appearance
   ```

3. Allow the commands for your admins. See [Permissions](#permissions).

4. Approve the package:

   ```sh
   fsx-server resources sync --config fsx.toml --resources server-data/resources --apply --only fsx_appearance
   ```

5. Check the file, then restart the core and the server:

   ```sh
   fsx-server check --config fsx.toml
   ```

Looks that were made with the screen of `fsx_characters` stay. The package takes each one over when its character is played.

## Permissions

```cfg
add_ace group.admin command.pedmenu allow
add_ace group.admin command.clothingpictures allow
```

| Permission | What it allows |
|---|---|
| `command.pedmenu` | `/pedmenu [player]`: every tab, for free, for yourself or for another player |
| `command.clothingpictures` | [`/clothingpictures`](pictures.md) |
| `appearance.peds` | Every [other ped](clothes.md#other-bodies), for new characters and in `/pedmenu`. Without it, players choose female or male |

Give `command.pedmenu` to staff only. Nothing costs money there, clothing rules do not count, and it can change the [outfits of new characters](outfits.md#outfits-of-new-characters).

## Check that it works

1. Join and create a character. Its look opens after the identity.
2. Go into a clothing shop on the map and press E.
3. Choose a top. The price shows above Buy.
4. Press Buy. The top stays on, also after you leave and join again.

## Leave parts out

| Without | How |
|---|---|
| Prices | `setr fsx:fsx_appearance:prices.enabled "false"` |
| Shops on the map | `setr fsx:fsx_appearance:store.blips "false"` |
| A shop | Remove its line from `stores` in [`config.lua`](shops.md#places) |
| A command | Set its name to `''` in `commands` in `config.lua` |

## Update

1. Read the [changelog](../CHANGELOG.md).
2. Note what you changed in `config.lua`, and keep your `pictures` folder.
3. Replace the folder and make those changes again. `settings.cfg` stays as it is, and so do looks, outfits and work clothes.
4. Approve the package again, then restart the core and the server.

## Remove

Remove the `ensure` line and the folder. Looks and outfits stay in the core's database.

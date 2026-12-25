# fsx_appearance

<p>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/Version-0.1.0-CB0219?style=flat-square&labelColor=000000" alt="Version: 0.1.0"></a>
  <a href="https://github.com/fsx-framework/fsx-core"><img src="https://img.shields.io/badge/FSX_Core-1.0+-CB0219?style=flat-square&labelColor=000000" alt="FSX Core: 1.0+"></a>
  <a href="https://github.com/fsx-framework/fsx-lib"><img src="https://img.shields.io/badge/fsx__lib-0.1+-CB0219?style=flat-square&labelColor=000000" alt="fsx_lib: 0.1+"></a>
  <a href="https://docs.fivem.net/docs/"><img src="https://img.shields.io/badge/FiveM-cerulean-F40552?style=flat-square&labelColor=000000&logo=fivem&logoColor=white" alt="FiveM: cerulean"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache_2.0-555555?style=flat-square&labelColor=000000" alt="License: Apache 2.0"></a>
  <a href="https://discord.gg/6qzN7UUNaG"><img src="https://img.shields.io/badge/Discord-join-5865F2?style=flat-square&labelColor=000000&logo=discord&logoColor=white" alt="Discord: join"></a>
</p>

How characters look in FSX. One editor for new characters, clothing shops, barbers, tattoo parlours, surgeons, wardrobes and work clothes.

![Clothes in a shop](docs/images/clothes.jpg)

| ![The parents of a character](docs/images/face.jpg) | ![Hair and its colours](docs/images/hair.jpg) |
|---|---|
| Choose the parents and shape the face | Hair, colours and highlights |
| ![Saved outfits](docs/images/outfits.jpg) | ![The clothing wheel](docs/images/wheel.jpg) |
| Save outfits and wear them again | Take clothes off and put them on with the wheel |

## Features

| | |
|---|---|
| **New characters** | Body, parents, face, hair, make-up, skin and clothes |
| **Shops** | 15 clothing shops, 7 barbers, 6 tattoo parlours and a surgeon. Players pay for what they changed |
| **Clothes** | Every piece and colour of the game and of your clothing packs. Arms follow the top |
| **Tattoos** | The tattoos of the game, by part of the body, with a preview |
| **Outfits** | Save, rename, wear, hand to another player, copy as a code |
| **Clothing wheel** | Hold a key to take a mask, a hat or a jacket off and put it on again, open a jacket or turn a cap round. Also with commands such as `/mask` |
| **Work clothes** | Outfits for each group and grade. Leaders add them in the game |
| **Rules** | Clothes for some groups, players or shops only |
| **Pictures** | Pictures of all clothes as a [second download](docs/pictures.md#download-the-pictures), and a command that makes them for your clothing packs |
| **Screen** | Side, size, colour and camera, for the server and for each player |
| **Languages** | English, German, Spanish, French, and any you add |
| **Scripts** | Open the editor, read and set looks, require clothes for a job |

## Requirements

| | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer, with the modules `identity`, `groups` and `economy` |
| [fsx_lib](https://github.com/fsx-framework/fsx-lib) | 0.1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

## Quick start

1. Copy the `fsx_appearance` folder into `resources`. Keep its name. For pictures in the shops, add the [pictures](docs/pictures.md#download-the-pictures).
2. Add it to `server.cfg`, after the core and the library:

   ```cfg
   ensure fsx_core
   ensure fsx_lib
   ensure fsx_appearance
   ```

3. Approve the package and restart the core:

   ```sh
   fsx-server resources sync --config fsx.toml --resources server-data/resources --apply --only fsx_appearance
   ```

[Installation](docs/installation.md) has every step.

## Documentation

| Guide | What is in it |
|---|---|
| [Installation](docs/installation.md) | Install, permissions, update, remove |
| [Controls](docs/controls.md) | Everything a player can do |
| [Configuration](docs/configuration.md) | Every setting, colours, languages |
| [Shops](docs/shops.md) | Places, prices, wardrobes, who may use them |
| [Clothes](docs/clothes.md) | Rules, sets, arms, clothing packs, other bodies |
| [Clothing wheel](docs/wheel.md) | Take clothes off and put them on, commands, what owners can change |
| [Outfits](docs/outfits.md) | Saved outfits, work clothes, outfits of new characters |
| [Pictures](docs/pictures.md) | Download, make and show pictures of the clothes |
| [Scripting](docs/scripting.md) | Functions and events for your own scripts |
| [Troubleshooting](docs/troubleshooting.md) | Problems and what to do |

## Repository layout

| Path | Contents |
|---|---|
| `fsx_appearance/` | The resource to install |
| `fsx_appearance/settings.example.cfg` | Every setting, ready to copy |
| `docs/` | The guides |

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities privately, as described in [SECURITY.md](SECURITY.md). For questions, join the [Discord](https://discord.gg/6qzN7UUNaG).

## License

[Apache License 2.0](LICENSE). The lists of tattoos, hair fades and peds in `fsx_appearance/data/` are under the [MIT License](fsx_appearance/data/LICENSE).

FSX is an independent project. It is not affiliated with Rockstar Games, Take-Two Interactive or Cfx.re.

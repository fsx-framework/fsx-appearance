# Contributing

Open an issue before a large change, so the approach can be agreed first.

## Where things are

| Path in `fsx_appearance/` | Contents |
|---|---|
| `config.lua` | Shops, places, prices, rules, work clothes |
| `settings.json` | The settings, with their defaults and limits |
| `shared/` | The form of a look, the bill and the rules. Client and server use the same files |
| `server/requests.lua` | What a client can ask for |
| `server/visit.lua` | Opens the editor, checks a change, charges and saves |
| `server/store.lua`, `server/outfits.lua`, `server/uniforms.lua` | Looks, saved outfits and work clothes in the core |
| `server/api.lua` | Exports and commands |
| `client/editor.lua`, `client/camera.lua`, `client/dress.lua` | The editor in the game: the character, its view and its clothes |
| `client/wheel.lua`, `client/layer.lua` | The clothing wheel |
| `client/shops.lua` | Places on the map |
| `html/` | The screen: `ui/` has the tabs, `lib/` what they share |
| `locales/` | Texts, one file for each language |

To try a change, copy the folder to a test server and run `ensure fsx_appearance`.

## Rules

- Check values from the client on the server.
- Measure distances on the server.
- New settings go in `settings.json`, `settings.example.cfg` and [docs/configuration.md](docs/configuration.md).
- Pages show text with `textContent`, not HTML.
- No loops or timers while nothing is shown.
- Every source file starts with its SPDX license identifier.

## Pull requests

Keep each pull request to one change. Describe what changes for the user. Contributions are accepted under the [Apache License 2.0](LICENSE).

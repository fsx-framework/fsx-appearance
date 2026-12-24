# Pictures

The screen shows a number for each piece. With pictures, it shows the piece.

- [Make the pictures](#make-the-pictures)
- [Use pictures from an address](#use-pictures-from-an-address)

## Make the pictures

You need the [permission](installation.md#permissions) `command.clothingpictures`.

1. Stand still, outside a vehicle, and type `/clothingpictures`. Your character is moved in front of a coloured wall, out of sight of other players, and puts on one piece after the other.
2. Wait. A message names each piece when it is done.
3. Restart the package. The pictures are in `fsx_appearance/pictures/`.

| Command | What it does |
|---|---|
| `/clothingpictures` | Everything, for both bodies |
| `/clothingpictures male` | One body |
| `/clothingpictures both top` | One piece |
| `/clothingpictures both missing` | What has no picture yet, for example after you added a clothing pack |
| `/clothingpictures stop` | Stops and keeps the pictures made so far |

Pieces: `top`, `undershirt`, `arms`, `legs`, `shoes`, `neck`, `vest`, `bag`, `mask`, `hair`, `hat`, `glasses`, `ears`, `watch`, `bracelet`, `decals`.

Pieces that show nothing on the body get no picture, and the shop leaves them out.

Players download the pictures when they join. To keep that download small, put them on a [web server](#use-pictures-from-an-address).

Keep the folder `pictures` when you update the package.

## Use pictures from an address

```cfg
setr fsx:fsx_appearance:pictures.address "https://example.com/{body}/{group}_{id}_{drawable}.webp"
```

| In the address | |
|---|---|
| `{body}` | `male` or `female` |
| `{group}` | `clothes`, `props` or `hair` |
| `{id}` | The [number of the piece](https://docs.fivem.net/natives/?_0x262B14F48D29DE80) in the game |
| `{drawable}` | The [number of the game](clothes.md#names-and-numbers) for the drawable |
| `{texture}` | Always `0` |

A picture that cannot be loaded shows the sign of the piece instead.

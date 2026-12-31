# Artwork, sound and licences

The game grew out of [Dots and Boxes project](https://github.com/niloorh/Dots-and-Boxes-Agent). The [reference script](../ref/player.py) documents the starting point for the move evaluation used in the game.

## Visuals

| Asset | Origin |
| --- | --- |
| [Moonlit garden](../game/assets/sky.png) and [stone texture](../tooling/stone.png) | Generated for this project with OpenAI image generation. The base texture was prepared for use on the board. |
| Board, ivy, flowers, icons and title emblem | Drawn with the project’s [illustration functions](../tooling/illustration.js) and [sprite generator](../tooling/draw.cjs). |
| Hand and sleeve | Generated from curves and articulated finger positions in [hand.cjs](../tooling/hand.cjs). The animation uses 73 poses with a separate foreground layer for the thumb. [Apple’s hand gesture demonstration](https://developer.apple.com/tutorials/videos/com.apple.HIG/visionos-spatial-gesture-indirect.mp4) served as a visual reference. No frames from the demonstration are included. |
| Wall fracture, glowing point and growing vine | Animated at runtime by [ending.gd](../game/ending.gd) and [interludes.gd](../game/interludes.gd). |

## Sound

- [Garden theme](../game/assets/garden.mp3) is a 68-second instrumental generated with OpenAI Sound for the game.
- [Dew](../game/assets/dew.wav) is a short, softly ringing effect generated with OpenAI Sound. The game varies its pitch slightly and fades down the music for each passage.
- Leaf, stone and falling-brick sounds are generated with filtered noise in [garden.gd](../game/garden.gd).

No recording or lyrics from the song that inspired the concept are included. The generated assets are documented here for transparency. They have no separate public-domain or CC0 dedication. See the [OpenAI Terms of Use](https://openai.com/policies/terms-of-use/) and [sound generation guide](https://help.openai.com/en/articles/20001764-generating-sound-in-chatgpt-and-codex).


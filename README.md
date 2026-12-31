# From the Inside

*From the Inside* is a single-player adaptation of **Dots and Boxes** about the walls we build and the ivy that finds its way through. Built in Godot 4.8, the game puts you in control of the ivy as you try to open more bricks than your AI opponent seals.

![From the Inside title screen in a moonlit garden](docs/title.jpg)

The game builds on the [Dots and Boxes AI Agent](https://github.com/niloorh/Dots-and-Boxes-Agent). It adapts the original Python scoring algorithm to GDScript and introduces three progressively larger boards. Between rounds, short animated scenes follow the ivy as it climbs the wall.

## Gameplay

Click between two adjacent dots to grow a vine. The AI places stone edges. Whoever completes the fourth side of a square claims that brick and takes another turn. A shared edge can complete two squares at once.

Finish the board with more than half the bricks open to advance.

![The last wall midway through a game, with five bricks open and four sealed](docs/the-last-wall.jpg)

| Chapter | Dots | Openings needed |
| --- | --- | --- |
| The First Crack | 3 × 3 | 3 of 4 |
| A Little Higher | 4 × 4 | 5 of 9 |
| The Last Wall | 5 × 5 | 9 of 16 |

### Controls

| Action | Input |
| --- | --- |
| Grow along an edge | Click, or use the arrow keys and Enter |
| Ask for a hint | H |
| Undo your last move and the wall’s replies | U |
| Pause and change difficulty | Esc |
| Skip a story scene | Click, Space, Enter or Esc |
| Toggle sound | M |
| Toggle fullscreen | F11 |

The game saves progress locally. You can enable **Gentle mode** from the pause menu to make the opponent less predictable and give yourself more scoring opportunities.

## AI opponent

The [GDScript agent](game/board.gd) uses the same move evaluation as the [Python reference](ref/player.py). It prioritises moves that complete squares. When no capture is available, it favours moves that leave fewer three-sided squares for the player to claim.

The opponent plays its first move at random. After that, the chance of choosing a random legal move drops from 30% in the first chapter to 12% in the second and 0% in the third. The agent breaks ties randomly in every chapter. Gentle mode sets the random move probability to 45% throughout.



# Touch Bar Rush (TouchBarRush)

[한국어](README.md) · **English**

A word-typing game that reimagines the classic falling-word typing drill
(Korea's Hancom "Acid Rain") sideways onto the Touch Bar's horizontal strip.

![word rush](docs/screenshot-rush.png)

## Modes

- **Word Rush — Korean/English**: words stream from right to left. Type each one exactly
  before it crosses the left defense line to clear it and score.
- Build combos to raise your score; from 10 combo, **Fever mode** kicks in.
- As the level rises, expect two lanes, theme shifts, longer words, and boss words.
- Power-up words: clear all, slow, heal, danger bonus.
- Judgments: PERFECT / GOOD / LATE / MISS.

## Controls

- Click the floating game window and type.
- Tap the Touch Bar to bring the game window to the front.
- In Word Rush, Enter clears the input buffer. After game over, Enter restarts.
- Tension BGM plays during the game, and a fanfare fires when you set a record.

## Build

```sh
./build.sh
open TouchBarRush.app
```

First launch: right-click the app → Open → confirm Open. No special permissions needed.

## Test

```sh
.build/release/TouchBarRush --test-engine
.build/release/TouchBarRush --render-sample /tmp/touchbar-rush-samples
```

## License

MIT — [LICENSE](LICENSE)

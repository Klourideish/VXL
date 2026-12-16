# Bento Brawl

Four courier bots settle the lunch rush on a flying sushi platter. First to five ring-outs wins. Play solo against three CPU rivals or bring a second player on the same screen. VXL M0.33, game API 0.4, 60 Hz, 1280 × 720 logical canvas. The Windows build needs Vulkan.

From the preview root, run `./vxl.exe play games/bento-brawl`. Use `workbench` in place of `play` for live editing. The included production archive runs independently of the source library in VXL Play.

## Controls

| Action | Player 1 | Player 2 | Gamepad |
| --- | --- | --- | --- |
| Choose a bot | Left / Right | A / D | D-pad left / right |
| Join the picker | Already in | F | A on pad 2 |
| Leave the picker | — | G | B on pad 2 |
| Start or rematch | Enter or Z | — | Start or A |
| Steer | Arrows | WASD | Left stick / D-pad |
| Punch or return food | Z | F | A |
| Throw food | X | G | B |
| Boost | C | H | X |
| Pause or resume | Enter | — | Start |
| Return to picker when paused or after a match | X | — | B |
| Toggle music | V | — | Y |

Steer toward a rival to bias aim. Punch as flying food approaches to send it back. Run over a stocked plate with a free hand to reload. The lights over a bot show heat. Repeated hits launch it farther. Heat cools after a few quiet seconds. The mint strip under each score shows booster charge. Boost into a punch to launch someone across the platter. A fresh blue ring protects a respawning bot until it attacks, boosts or the protection expires.

* **Miso** loves close contact and hits harder with gloves.
* **Nori** takes naps between volleys and cools down one extra step on pickup.
* **Yuzu** moves fastest and recharges boosters in 53 ticks instead of 76.
* **Ume** loves an audience and gets extra knockback on throws.

## Edit and verify

All models, lettering, animations and audio were authored for this project. There are no shared asset mounts. The pinned capabilities supply construction, rendering, pose, motion, timing and effects operations. Use `synth.py` with Python and NumPy to re-render the included PCM score and effects. Playing the game needs no Python.

The helmet faces +Z. A fighter pivots around its chassis. In `match.luau`, contact drives bounded spring joints for torso pitch and roll, neck, arms and knees. Ring-outs release the chassis into ballistic flight. This is a partial ragdoll with gameplay collision volumes. Each limb does not have a separate rigid body. In `robots.luau` the same pose feeds the arena camera, live portraits and both boot sockets. The trails keep 30 ticks and cut on respawn. Static scenery shares a render packet. The game does not use gameplay randomness for effects.

Run the traces in `tests` on either the source project or the packed archive. `ring.json` checks an entire match. `pair.json` exercises both seats, pause, audio toggling and leaving. `rematch.json` checks a second round. The optional benchmark seed 33 checks posed meshes and measures the opposite boots and gloves at sampled poses. Other benchmark seeds enable offline score recording for short captures.

```powershell
$v = '.\vxl.exe'
$p = 'games/bento-brawl'
& $v validate $p --prepared --first-tick
& $v replay $p "$p/tests/ring.json" --benchmark-seed 33
& $v replay $p "$p/tests/showcase.json" --benchmark-seed 22 --output bento-score.json
python -B verification/toolkit/score.py bento-score.json $p bento-score.wav --rate 32000
```

For an independent rebuild, run this from the developer kit with Python 3.11 or later and a fresh output path. The included production package is ready to play without running this step.

```powershell
python -B verification/toolkit/delivery.py check games/bento-brawl bento-check --production --tier first-tick --warm-trace games/bento-brawl/tests/ring.json --warm-at 1,110,139,310,800,2180 --trace games/bento-brawl/tests/ring.json --trace games/bento-brawl/tests/pair.json --trace games/bento-brawl/tests/rematch.json --capture
```

## Read one bot from shape to motion

1. Start in [cast.luau](cast.luau) with the proportions and palette. In [robots.luau](robots.luau), follow `face`. Nested ovals place the ivory rim and visor at different depths. The signs in `sides` put the same stack of discs on either side. One model unit spans a glove.
2. [shop.luau](shop.luau) collects named regions and an anchor, looks up prepared geometry and inspects each result. Notice which input files contribute to the key. An edit to a recipe must invalidate its cached mesh.
3. Follow an impact through [match.luau](match.luau), the shared pose in [main.luau](main.luau) and the sockets in [robots.luau](robots.luau). Compare the portrait with the fighter in motion. The render code uses the same sampled pose.
4. Compare [arena.luau](arena.luau) with [letter.luau](letter.luau) for scenery and custom lettering. [sound.luau](sound.luau) plays the PCM cues made by [synth.py](synth.py). Regenerating the score overwrites the WAVs in that project, so work in a copy.

To experiment, start a new game with its own ID. Try building a new visor with three offset ovals, then check it from the front and side before adding movement.

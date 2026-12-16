# Optional tools

Use Python 3.11 or later. The two scripts here use only the standard library. Only run them on trusted inputs. Run all commands from the developer root.

## Isolated delivery

```powershell
python -B verification/toolkit/delivery.py check games/bento-brawl bot-check --tier first-tick --production --trace games/bento-brawl/tests/ring.json --capture
```

The check resolves pins and types, validates source, stages products, packs, checks the package against an empty library and replays the trace. Use a fresh output directory each time. `--capture` needs Vulkan. Use `--bake` instead of `--production` for a separate Baker pass. Read `delivery.json` and inspect the image and replay checks. Reports can include personal paths. Keep them private until redacted.

```powershell
python -B verification/toolkit/delivery.py mounts development/atlas-starter shared/human@0.2
```

Review the printed mount rows and compare destination conflicts before adding them. The tool cannot resolve dynamic file use.

## Offline audio

[Record and render the Bento Brawl score](../../games/bento-brawl/README.md#edit-and-verify) with `score.py`. Use PCM16 files and a matching sample rate. Offline replay cannot establish device latency or the audible result in a room.

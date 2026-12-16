# Writing VXL games in Luau

See [motion and pose authoring](MOTION.md) for clocks, cue dispatch, rig inputs, resolved attachments, sound banks and view-independent effects.

VXL loads the game's Luau entry script, usually `main.luau`, from an editable project or a `.vxl` package. A game controls its rules, menus, levels, cameras, and presentation through the same runtime in Play and Workbench. [Project workflow](GAME_CREATION.md)

## Surface budgets

Use schema 3. Configure resource policy independently of providers with `[capacity]`. The small profile has one CPU surface pool by default. Use `vxl resources` and the [resource guide](RESOURCES.md) for all profiles. Place the following after top-level manifest keys.

```toml
[capacity]
version = 1
profile = "small"

[capacity.surfaces]
cpu_surface_mib = 192
gpu_surface_mib = 128
surface_cache_mib = 32
coverage_cache_mib = 16
```

| Integer MiB | Small default | Accepted | Scope |
| --- | ---: | ---: | --- |
| cpu_surface_mib | 96 | 1..768 | Live unique colour and detail mip payloads, generated and decoded together |
| gpu_surface_mib | 64 | 1..768 | Spatial texture array payload across simultaneous views |
| surface_cache_mib | 32 | 0..768 | Strong native finish references within the CPU pool |
| coverage_cache_mib | 16 | 0..128 | Separate raster source coverage cache |

These are admission limits. Nothing preallocates the full allowance. Zero disables the corresponding retention. Device texture dimensions and array layer counts also constrain uploads. Allow headroom for project files, staging, generation scratch, meshes, render targets and driver overhead. Host bounds are safety limits and cannot guarantee free RAM or VRAM. Test on the smallest target device.

Read `material.stats().surfaces` or replay `preparation.cooked.surfaces` for generated, prepared, total and peak bytes, counts, cache ownership and refusals. Cache-only and shared bytes describe the finish pool. `topology_surface_bytes` counts distinct surfaces referenced by retained assembly templates, which can overlap that pool. Cold templates may also be evicted under pressure. `product_file_bytes` counts distinct mounted native surface files (including retained old backing), and `product_capacity_bytes` measures their buffer capacity. `backing_bytes` combines that capacity with generated texels once, with `peak_backing_bytes` as its high water mark. Prepared mip views alias the file payloads. Adding them to the entire surface total double counts that backing. Coverage retention has separate `cacheBytes`, `cachePeakBytes`, `cacheLimitBytes` and `cacheEvictions` on the material stats table. A dropped view frees admission space but the project retains its file. The counters measure payloads, excluding allocator overhead and temporary copies. Legacy CPU limit denotes each pool separately. See cooked rejection counters for integrity, payload or surface pressure failures.

Under CPU pressure VXL releases cache-only finishes first. Live handles remain valid. An oversized working set fails explicitly under unified admission, including valid prepared hits that cannot fit. Legacy projects retain their fallback. Under GPU pressure VXL evicts cold array pages and selectively repacks mixed pages. A frame whose required unique textures exceed the limit fails. See replay `performance.resources.gpu_sheet_texel_payload_bytes` for residency and `gpu_surface_*` for demand, high water, cumulative uploads, evictions and compactions. Driver padding, in-flight releases and non-spatial images are outside these figures.

Use independent `capacity.package` and `capacity.preparation` allowances to control file count, expanded size, preparation steps and Baker product budgets. Preserve headroom for mounted sources and provider files. Inspect `vxl.resources()` for live demand. See [shared finishes](../capabilities/spatial-variation@0.1/README.md).

## Create and run a project

From the preview root, use the Windows release executable. In the portable release, use `.\vxl.exe`.

```powershell
$vxl = '.\vxl.exe'
& $vxl new luau-beacon --title 'Luau Beacon'
& $vxl workbench luau-beacon
```

The scaffold creates `games/luau-beacon/game.vxl.toml` and a playable `main.luau`. Edit the script and play your changes in Workbench, which watches the project for updates. The manifest selects the entry point and describes the game. Add shared capabilities there if the game uses them.

When ready to share, package the project and check the same file in Play.

```powershell
& $vxl pack luau-beacon .\luau-beacon.vxl
& $vxl validate .\luau-beacon.vxl
& $vxl play .\luau-beacon.vxl
```

To recover an editable Luau project from a package, run `& $vxl extract .\luau-beacon.vxl .\luau-beacon-dev` with a new destination directory.

## Game callbacks

| Export | Contract |
|---|---|
| `update(dt)` | Advance simulation by one fixed step. VXL calls this with `dt = 1 / simulation_hz` seconds. Read input, run physics, queue audio and change game state here. |
| `draw(alpha)` | Emit the current frame. VXL resets the canvas, transform, and clip before every draw. Interpolate previous and current simulation poses with `alpha` in `[0, 1]`. Rendering and simulation may run at different rates. |
| `state` | Optional plain data table for inspection, live edits, replay assertions, and reload. VXL injects a snapshot as global `state` before evaluating a replacement script. |
| `benchmark(seed)` | Optional setup for `vxl replay --benchmark-seed`. Use it to enter a representative repeatable gameplay scene. The seed is a number. |

The sandbox has the Luau standard utilities used for math, strings, tables, and coroutines. Filesystem access, process execution, arbitrary network access, and loading native code are outside the script API. The optional [VXL Companion capability](../capabilities/companion@0.3/README.md) exposes a local phone session through a versioned interface. `print(...)` writes to runtime logs. `vxl.asset_text("assets/level.json")` reads a UTF-8 project asset up to 1 MiB. VXL reports callback failures in the runtime and bounds execution time and memory.

### Fixed simulation frequency

The default is 120 Hz. Schema 3 accepts integer frequencies from 30 through 240 Hz in the top-level `simulation_hz` field of `game.vxl.toml`.

```toml
schema = 3
simulation_hz = 60
```

Use `dt` for gameplay durations, movement and animation. When a physics world advances once per update, configure its timestep to match `dt`. Keep previous and current simulation poses for `draw(alpha)`. The selected frequency is fixed for the loaded game. Rendering, input collection, audio and rhythm transport keep their own timing.

## A playable first project

Replace the scaffold's `main.luau` with this game. Press A or Z to launch, move to the beacon, and press B or X to return to the start. The exported speed can be edited while the game is running.

```luau
--!strict

type Run = {x: number, previousX: number, speed: number, screen: string}
local run: Run = (state :: Run?) or {x = 160, previousX = 160, speed = 240, screen = "ready"}

local function update(dt: number)
	if run.screen == "ready" then
		if vxl.pressed(1, "a") then run.screen = "run" end
	elseif run.screen == "run" then
		run.previousX = run.x
		run.x = math.clamp(run.x + vxl.axis(1, "x") * run.speed * dt, 72, 1208)
		if run.x >= 1020 then
			run.screen = "clear"
			vxl.sound(660, 0.18, 0.2, "triangle")
		end
	elseif vxl.pressed(1, "b") then
		run.x, run.previousX, run.screen = 160, 160, "ready"
	end
end

local function draw(alpha: number)
	vxl.clear("#111D2D")
	vxl.gradient_rect(64, 116, 1152, 494, "#18293E", "#263B4C", 18)
	vxl.line(115, 448, 1165, 448, 5, "#657F91")
	vxl.path("M1020 274 L1052 338 L1020 402 L988 338 Z", "#EDD188", 4)
	local x = run.previousX + (run.x - run.previousX) * alpha
	vxl.circle(x, 410, 30, "#75E2DE")
	vxl.text("Luau Beacon", 114, 207, 51, "#F1E8D4")
	local message = if run.screen == "ready" then "A / Z   Launch"
		elseif run.screen == "clear" then "Beacon reached   B / X   Play again"
		else "Left / Right   Move to the beacon"
	vxl.text(message, 114, 555, 24, "#CEDCE0")
end

return {state = run, update = update, draw = draw}
```

### Inspect and tune in Workbench

Workbench attempts a state-preserving reload when files change. Use Ctrl+R to reload explicitly or F8 for a fresh run. If a replacement script fails to load or draw, Workbench keeps the last working version.

To inspect this example's state or change the speed from another process, reopen Workbench with `& $vxl workbench luau-beacon --ipc`. Run these commands from a second PowerShell session, with `$vxl` set to the executable there as well.

```powershell
Set-Content -Path .\luau-beacon-request.json -Encoding Ascii -Value '{"cmd":"state"}'
& $vxl control --file .\luau-beacon-request.json
Set-Content -Path .\luau-beacon-request.json -Encoding Ascii -Value '{"cmd":"set","path":"speed","value":420}'
& $vxl control --file .\luau-beacon-request.json
```

Store finite numbers, strings, booleans, dense arrays, and string-keyed records in `state`. Use plain tables with all-array or all-record keys. Keep callbacks, coroutines, and native physics world handles in locals. Serialize the inputs needed to reconstruct a world on reload. When changing the state layout, initialize new fields explicitly or migrate by schema version if old state needs to carry over. Audio playback resets on reload. [Local control and screenshots](CONTROL.md)

## Runtime API

Use the core declarations for signatures and the capability catalogue for feature-specific examples. [Core Luau types](luau.d.luau) · [Capability catalogue](../CAPABILITIES.md)

### Drawing

- The canvas defaults to 1280 × 720 logical units, with origin at the top left and Y increasing down. Set the top-level manifest key `canvas_width` to an integer between 720 and 2560 for a different aspect ratio. For example, `canvas_width = 1720` fills a 3440 × 1440 display in fullscreen. `vxl.canvas_size()` returns the logical width and height. VXL centers the canvas and preserves its aspect ratio in Play, Workbench and replay. The library and Workbench controls use their own 1280 × 720 canvas. Later draw commands layer over earlier ones.
- Use `clear`, `rect`, `circle`, and `line` for primitives. Rectangles optionally accept a corner radius. `gradient_rect` blends its two colours horizontally. `path_gradient(svgPath, startColor, endColor, x1, y1, x2, y2)` fills an SVG path with a two-stop linear gradient in path coordinates. Colours are `#RRGGBB` or `#RRGGBBAA`.
- `polygon` takes a flat numeric `{x1, y1, x2, y2, ...}` array. `path` takes SVG path data. Omit stroke width for a fill, or specify a positive width for a stroke. Draw twice if you need both.
- `text` uses the bundled vector font. Its Y coordinate is a baseline. Alignment is `"left"` by default, with `"center"` and `"right"` available.
- Use `push` and `pop` around local transforms. `translate`, `rotate` and `scale` compose from the current transform. Rotation uses radians. `clip` intersects the clip with the transformed rectangle's axis-aligned bounds, and `unclip` restores the previous clip. Balance both stacks.
- For parallax or multiple views, use the same game state with separate transform and clip blocks. VXL provides the drawing operations. The game implements the camera positions and view layout.

### Input

Read logical players with `vxl.button(player, action)` for held actions, `vxl.pressed(player, action)` for a new press, and `vxl.axis(player, "x")` or `"y"` for a value from −1 to 1. Under the standard mapping, X is positive right and Y is positive down. `vxl.players()` reports the highest joined identity, with a minimum of 1. Disconnection does not renumber joined players. Apply the player limits or game-specific roles from your manifest and rules.

`look_x` and `look_y` are independent camera axes with the same sign convention. They read the right stick or the digital look actions. Timed input and replay can hold the corresponding `look_*` actions.

`lt` and `rt` expose independent trigger pressure from 0 to 1. `vxl.button` and `vxl.pressed` also accept these actions using pressure thresholds with hysteresis. Keyboard and injected trigger actions read as full pressure while held.

| Logical action | Controller | Keyboard P1 | Keyboard P2 |
|---|---|---|---|
| `up/down/left/right` | D-pad or left stick | Arrow keys | W/S/A/D |
| `a/b/x/y` | South/East/West/North | Z/X/C/V | F/G/H/R |
| `lb/rb` | Left/Right shoulder | Right Shift/Right Ctrl | Q/E |
| `lt/rt` | Left/Right trigger | U/O | 1/3 |
| `start/select` | Start/Back | Enter/Backspace | Tab/T |
| `look_up/down/left/right` | Right stick (axes) | I/K/J/L | Numpad 8/2/4/6 |

Gamepads join the first available slot unless a disconnected slot matches the returning pad. The two keyboard maps remain available with controllers. A joystick axis or its D-pad equivalent may move the same logical player. Escape and the VXL interface hotkeys are reserved by the application.

With runtime `0.4`, `vxl.pointer()` returns `x, y, inside, leftHeld, leftPressed, rightPressed, moved` for the shared mouse. Coordinates are in the active game's logical canvas, including the Workbench preview. Read the edge flags in `update(dt)`. The pointer is inactive in headless replays. Games choose whether to use the mouse and which local player it controls.

The optional `launcher_input` manifest field selects the Play library indicator. Choose `controller`, `keyboard-mouse`, `pocket`, or `hybrid`. Use `hybrid` for games that support both local controllers and Pocket. Gameplay that uses Companion declares the `companion` family in the manifest. By default the launcher shows Pocket for games that declare Companion and Controller for other games. [Companion capability](../capabilities/companion@0.3/README.md)

This preview allows `players_max` up to 20 for projects declaring Companion or a Pocket or hybrid launcher input. Set `max_players` explicitly when opening a larger Companion room. It defaults to eight. The local input functions still address controller slots 1–8.

### Audio

`vxl.sound(frequency, seconds, gain?, wave?, pan?)` queues a procedural tone. Waveforms are sine, square, triangle, and noise. Gain ranges from 0 to 1, with pan from −1 left to 1 right. Use pan based on horizontal position for simple spatial cues.

`vxl.audio_play("assets/music.ogg", gain, pan, true)` queues an imported looping sample and returns an ID for `vxl.audio_stop(id)`. Supported inputs are WAV, Ogg Vorbis, MP3 and FLAC, with an 8 MiB limit per asset. Use `vxl.audio_tempo(bpm)` to set the clock tempo and `vxl.audio_beat()` to read its fractional beat. Pass a future integer beat as the fifth argument to `audio_play` to schedule its start. The default is 120 BPM. The clock is unavailable in muted or headless runs, so `audio_beat()` can return `nil`. Use simulation time for game rules that must replay reproducibly.

Call `vxl.audio_prepare("assets/storm.ogg")` once from a menu or scene setup to request an ordinary mixer sample before its first play. The hint starts no sound and uses a bounded background queue. Playback uses the ready sample when available and keeps its synchronous fallback otherwise. The ordinary mixer retains up to 32 samples and 64 MiB of decoded PCM under least-recently-used eviction. Reload discards stale preparation results. Rhythm transport preparation has its own interface and timing.

For new audio, short PCM WAV cues are straightforward to author and inspect. Ogg Vorbis works well for longer music and ambience when compact files matter. Use FLAC when exact source samples matter. For charted music, author and verify beats against the decoded asset shipped in the package. Check loop seams and timing before changing an existing asset's encoding.

For a sample-clocked soundtrack or chart editor, declare `rhythm-timing`. It supplies an independent seekable transport and logical input presses timestamped against its playback position. In `update(dt)`, judge each press using its own `position`. In `draw(alpha)`, read the live transport position to place moving notes. [Transport and calibration](../capabilities/rhythm-timing@0.1/README.md)

### Saved progress

Play and Workbench share one save slot per manifest ID. The slot lives at `%LOCALAPPDATA%\VXL\M026\saves\game-<id>.save` by default. Set `VXL_SAVE_DIR` before starting VXL to use a different directory. An editable project and its packaged release share progress when they use the same ID and save directory. By default replay and validation start with an empty in-memory slot, which lasts for the current session.

`vxl.save_read()` returns the saved UTF-8 string, or `nil` for an empty slot. A failed read returns `nil` and an error message. Read during initialization or update. `vxl.save_write(data)` accepts a UTF-8 string up to `capacity.persistence.save_kib` (default 64 KiB) inside `update(dt)` and atomically replaces the previous value. It returns `true` on success or `false` and an error message. The most recent successful write wins if two sessions share a slot. VXL writes synchronously, so use it at checkpoints or other milestones. Choose a format, add a version, and validate progress when loading. Saves are stored separately from the serialized `state` and from the game archive.

With `runtime = "0.2"` or later, `vxl.json_encode(data)` and `vxl.json_decode(text)` return a result or `nil, error`. They handle the resolved save size per encoded document (default 64 KiB) and nesting up to 24 levels. Use finite numbers, booleans, UTF-8 strings, string-keyed records, dense arrays, and `vxl.json_null` for JSON null. Plain empty tables encode as objects. Decoded empty arrays and nulls round-trip. The `progress` capability provides versioned save envelopes, migration, and checkpoint or collectible state.

### Capabilities

Search by feature with a command such as `vxl capabilities physics`. A source manifest can declare capability families or exact current pins. Require the family ID in Luau. VXL resolves dependencies and records the exact versions when you package.

For picking, trigger volumes or continuous contact queries, see [collision](../capabilities/collision@0.1/README.md). Keep its world in a local variable, register the shapes once and update their poses during the fixed step. Use the physics providers when you need simulated responses.

```toml
capabilities = ["spatial-render"]
```

```luau
local renderer = require("spatial-render")
```

`require("./rules")` loads `rules.luau` from the project root. If you need to see providers, native bindings or which dependency introduced a capability, run `vxl capabilities --project <game>`. [Capability catalogue and dependency model](../CAPABILITIES.md)

### Shared assets

Map selected files from the VXL root's `assets/` directory through `[[assets]]`. Use the mapped paths in the game. A package embeds the selected files along with the resolved capability graph. [Library index](../assets/LIBRARY.md) · [Asset creation](ASSET_CREATION.md)

## Optional editor tooling

If you use Luau Language Server, generate declarations for the project and add the output to `luau-lsp.types.definitionFiles`. Regenerate the file when its capability declarations or asset imports change. [Luau Language Server setup](https://github.com/JohnnyMorganz/luau-lsp#standalone)

```powershell
& $vxl types luau-beacon --output .\luau-beacon.d.luau
luau-lsp analyze '--definitions:@vxl=luau-beacon.d.luau' games/luau-beacon/main.luau
```

## Preparing expensive resources

If procedural construction makes startup slow, VXL Baker can prepare supported native geometry, vector paths, and materials. The game's source remains editable. [Baker](BAKER.md)

### Custom cooked data

On game API `0.4`, call `vxl.cooked_read(path, kind, revision, parameters, inputs)` before an expensive deterministic generation step. Use an `assets/cooked/*.vxc` path, a positive cooking revision, a deterministic parameter string and the exact resolved input paths. The method returns a verified `buffer` on a hit. Generate from source on a miss. After successful generation, call `vxl.cooked_store(path, kind, revision, parameters, inputs, buffer)` to record the product during an explicit cooking run.

Run `vxl cook <game> <input-replay.json> <new-output-dir>`, then add the produced `assets/cooked` files to the editable game and package normally. VXL validates recipe identity, SHA-256 input and payload digests, and product lengths. Each payload is limited to 16 MiB, with up to 64 MiB captured per run. Cooked resources use the archive's existing lifetime and package limits. Consumers still validate their own payload layout. Source, parameter or revision changes cause a miss. Keep the editable generator and use a progress-aware fallback. [Baker](BAKER.md)

## Verify gameplay without a window

To check repeatable input and inspect its result, save this trace as `luau-beacon-replay.json` and run `& $vxl replay luau-beacon .\luau-beacon-replay.json` after installing the [playable example](#a-playable-first-project).

```json
{
  "ticks": 62,
  "events": [
    {"tick": 0, "player": 1, "action": "a", "down": true},
    {"tick": 1, "player": 1, "action": "a", "down": false},
    {"tick": 1, "player": 1, "action": "right", "down": true},
    {"tick": 61, "player": 1, "action": "right", "down": false}
  ],
  "checks": [
    {"tick": 1, "path": "screen", "equals": "run"},
    {"tick": 62, "path": "x", "equals": 280}
  ]
}
```

Add `--screenshot .\luau-beacon.png --width 1280 --height 720` to capture the final frame for visual inspection. [Replay timing and capture options](CONTROL.md#replay-and-capture)

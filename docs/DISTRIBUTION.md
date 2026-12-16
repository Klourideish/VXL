# Ship a finished VXL game

## Package a game

Run from the developer root. This example rebuilds Buoy. Change the project, output name and trace together. Create new outputs so the original stays intact.

```powershell
.\vxl.exe validate games/buoy --prepared --first-tick
.\vxl.exe pack games/buoy buoy-test.vxl
.\vxl.exe validate buoy-test.vxl --prepared --first-tick
.\vxl.exe replay buoy-test.vxl games/buoy/timing.json
.\vxl.exe play buoy-test.vxl
```

For expensive construction, use `pack ... --production`. See [preparation](PREPARED_ASSETS.md), [optional training](PRODUCTION.md) and [isolated checks](../verification/toolkit/README.md). Opening a package can run code. Only handle trusted files, including during extraction and validation.

The package embeds project files, selected provider declarations and Luau code, mounted assets and prepared products. The code can be recovered with `extract`. Inspect the contents as ZIP entries before sharing. Ship a same-stem `.vxw` alongside a world-stream game. Keep your editable originals and the exact release version.

## What belongs in a player folder

Under the [runtime licence](../LICENSE.md), distribute the following together in a clean folder for your finished game.

- Copy `vxl.exe`, `SDL3.dll`, `libc++.dll` and `libunwind.dll` unchanged from the same release.
- Copy `LICENSE.md`, `THIRD_PARTY_NOTICES.md`, `licenses/` and the **entire** `notices/` directory, including covered dependency sources. Use the complete bundle from the matching developer ZIP. Include any additional attribution for content you use. Preserve applicable VXL code notices for embedded Luau modules. See the [developer guide](../LICENSING.md).
- Add your game, any world sidecar, controls and your own terms. For example, put `my-game.vxl` beside the executable. Use a simple launcher file named `Play.cmd`.

```bat
@echo off
cd /d "%~dp0" || exit /b 1
"%~dp0vxl.exe" --root "%~dp0." play my-game.vxl --vsync
if errorlevel 1 pause
```

Test the folder away from your developer workspace with a fresh save location. Confirm that the package opens from a path with spaces, audio and input work and progress persists as intended. Include no credentials, private keys or local caches. Do not include the whole development kit in a commercial player bundle.

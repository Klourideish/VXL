# Play Bento Brawl in a minute

Use **Windows x64** with a Vulkan-capable graphics driver. The runtime is distributed through GitHub Releases. A clone or **Code → Download ZIP** contains the authoring files only.

1. Under **Releases → VXL M0.33 · Public Technical Preview 1 → Assets**, get **VXL-M033-Developer-Windows-x64.zip** for the full workspace or **Bento-Brawl-1.0.1-Windows-x64.zip** for the game alone. Download **SHA256SUMS.txt** too. In PowerShell run `Get-FileHash -Algorithm SHA256 .\VXL-M033-Developer-Windows-x64.zip` with your chosen filename. Compare with the matching line from a trusted copy. If it matches, extract the entire ZIP to a short writable local folder. Keep the three DLLs beside `vxl.exe`.
2. Double-click **Play Bento Brawl.cmd**. Select a courier bot with Left and Right. Press **Enter** to play solo, or have player two press **F** before starting.
3. Knock opponents off the platter five times. Pick up food by crossing a stocked plate. Try Z just before a flying roll reaches you. Enter pauses. Close the window to exit.

| Action | Player one | Player two | Gamepad |
| --- | --- | --- | --- |
| Move | Arrows | WASD | Left stick or D-pad |
| Punch or return food | Z | F | A |
| Throw | X | G | B |
| Boost | C | H | X |

V toggles music. [More controls and character differences](games/bento-brawl/README.md#controls) · [How the bots work](games/bento-brawl/README.md#read-one-bot-from-shape-to-motion)

## See what changes

Open the entire extracted developer folder in your preferred editor. The root contains `vxl.exe`, `games`, `capabilities` and `assets`. AI tools can read [AGENTS.md](AGENTS.md) or [CLAUDE.md](CLAUDE.md). Use your editor's terminal in that folder. Examples assume PowerShell. In reference pages, `vxl` means `.\vxl.exe`.

```powershell
.\vxl.exe play playables/bento-brawl.vxl
.\vxl.exe types games/bento-brawl -o bots.d.luau
.\vxl.exe workbench games/bento-brawl
```

Close the game window before the next command. Workbench watches the editable project. It can preserve compatible state on reload. The package stays fixed until you repack. See how [robots.luau](games/bento-brawl/robots.luau) stacks ovals to build the visor. Open a new project for experiments.

## Make your own game

Use a new ID and a new output path. This starter needs only the preview.

```powershell
.\vxl.exe new orbit
.\vxl.exe capabilities --project orbit
.\vxl.exe types orbit -o orbit.d.luau
.\vxl.exe workbench orbit
```

Move with the arrows. Change the circle colour in `games/orbit/main.luau` and save. Close Workbench, then prepare and play a package.

```powershell
.\vxl.exe validate orbit --prepared --first-tick
.\vxl.exe pack orbit orbit.vxl
.\vxl.exe validate orbit.vxl --prepared --first-tick
.\vxl.exe play orbit.vxl
```

For a game with a win condition and a baked resource, follow [Tide Run](tutorial/README.md). For release builds see [shipping a game](docs/DISTRIBUTION.md). Only run trusted projects, including when validating them.

## Try the two collections

- **ATLAS 0.2** — run `.\vxl.exe workbench development/atlas-starter` and press Z to change subjects. Open [one portrait](assets/shared/atlas-hair@0.1/README.md) to see how a cut fits the head. The [Surface & Light tutorial](assets/shared/atlas-light@0.1/README.md) covers material and lighting choices.
- **Residential Living Room** — double-click **Open Living Room.cmd**. Z advances through the room and individual pieces. X returns to the previous view. Try the [cabinet and TV walkthrough](docs/PRECISION_INTEGRATION.md) to start using pieces in your own project.

[Asset catalogue](assets/LIBRARY.md) · [Efficient asset authoring](docs/EFFICIENT_ASSET_AUTHORING.md) · [Precision](docs/PRECISION.md)

## Prompts to try

- “Read AGENTS.md. Trace a Bento Brawl hit from match.luau to the pose and the boot trails. Link the functions and leave the example unchanged.”
- “Start a new game called orchard. Let me catch three falling pears using the arrows. Use only the base API, add a restart key and prove the win with a replay.”
- “Study the ATLAS starter. Mount a single character in a new project, give it an independent pose, and test it in both the source and the package.”

## Using a clone

For the simplest setup, open the extracted developer ZIP as your workspace. For a matching `vxl-m033-preview.1` clone, copy only `vxl.exe`, `SDL3.dll`, `libc++.dll` and `libunwind.dll` from that developer ZIP to the clone root. Run `.\vxl.exe play games/bento-brawl` to play from source. For the shortcuts and packaged examples, also copy the five `.cmd` files and `playables/` from that ZIP. Keep these local additions out of Git. Each `COMPONENTS.json` describes its original tree.

## If it doesn't open

- Run `.\vxl.exe build-info` and `.\vxl.exe play playables/bento-brawl.vxl --mute` to see diagnostics. Missing DLLs usually mean incomplete extraction. Restore from a trusted archive. Do not download individual DLLs.
- For a graphics error, check the GPU vendor's Vulkan driver and try the local desktop. Reduce load with `--width 960 --height 540 --fps 60`. Headless validation alone cannot demonstrate playback.
- If projects appear missing, open the extracted root and check for an inherited `VXL_ROOT` override. Use `.\vxl.exe --root . list`. For write errors use a writable folder outside system directories.
- This preview is unsigned. Verify the download against the publisher's hash before running it. Respect device security policies. Never turn off protection for a game.

See [system requirements and limitations](KNOWN_LIMITATIONS.md) for optional tools, saves and diagnostics.

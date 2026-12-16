# From an interaction to a project

Choose what the player does, how they know it worked and what happens next. Start with one control and a visible state change. [Tide Run](../tutorial/README.md) covers a complete small build.

```powershell
.\vxl.exe new crossing --with 'camera,collision'
.\vxl.exe capabilities --project crossing
.\vxl.exe types crossing -o crossing.d.luau
.\vxl.exe workbench crossing
```

Omit `--with` when the base API suffices. Inspect [provider guides](../CAPABILITIES.md) and the generated types. Keep definitions outside the game folder. If you use Luau Language Server, load one project definitions file at a time. An editor extension is optional.

1. Open `games/crossing/game.vxl.toml`. Keep schema 3, runtime "0.4" and a unique lower-case ID. Set the title, player range, entry, optional `simulation_hz` and top-level capability pins before capacity tables and asset mounts. See [the flagship manifest](../games/bento-brawl/game.vxl.toml). Use a new ID for a fork to avoid sharing saves.
2. Implement `update(dt)` and `draw(alpha)` in `main.luau`. Read [callbacks](LUAU.md#game-callbacks) and expose a small plain `state` table for replay. Store native handles separately. Make time, contact, scoring and cue dispatch independent of draw count.
3. Split reusable rules into modules loaded with `require("./rules")` from the project root. For shared geometry, copy the precise mount rows from a [working host](../assets/LIBRARY.md). Watch for logical path conflicts. Prepare immutable products with [Baker](BAKER.md).
4. Save a change in Workbench and watch it reload. Restart after incompatible state changes. Test a start, fail, restart and win. Use [local replay](CONTROL.md#replay-and-capture) at your project's simulation frequency. Check each player independently.
5. Close Workbench. Validate, pack and test the [actual package](DISTRIBUTION.md). Treat all files in the project directory as potentially included. Do not store secrets, recordings, caches, local save backups or your distribution output there.

# Tide Run · Build a small game

Sail left and right to collect three flags before time runs out. The skiff uses three vector paths and one reusable assembly. The example leaves all installed games untouched.

Run these commands in PowerShell at the developer root. Use fresh names if you already have these files.

```powershell
.\vxl.exe new tide-run --with vector-assembly
.\vxl.exe capabilities --project tide-run
.\vxl.exe types tide-run -o tide-run.d.luau
```

Read `tide-run.d.luau` and the [vector assembly contract](../capabilities/vector-assembly@0.1/README.md). Replace only the newly created starter script with [this recipe](main.luau).

```powershell
Copy-Item tutorial/main.luau games/tide-run/main.luau
.\vxl.exe workbench tide-run
```

Press Z to launch. Steer right, left, then right with the arrows. Aim for the red pennant. Z starts another run after a win or a timeout. Close Workbench before returning to this terminal.

## Prepare, check and play

```powershell
.\vxl.exe validate tide-run --prepared --first-tick
.\vxl.exe baker skiff-products --project tide-run
.\vxl.exe pack tide-run tide-run.vxl --production
.\vxl.exe validate tide-run.vxl --prepared --first-tick
.\vxl.exe replay tide-run.vxl tutorial/sail.json --screenshot home.png
.\vxl.exe play tide-run.vxl
```

The standalone Baker step lets you inspect the output. Production packing runs Baker itself. You can skip the separate Baker command when shipping. The [replay](sail.json) checks the flag order and final `home` state over 380 ticks. Try lowering the time limit to two seconds and observe the failing check. Restore it before packaging again.

`prepare` builds or loads a skiff. The input list names `main.luau`, so changing its paths invalidates existing products. `update` moves and scores the boat at 120 Hz. `draw` reads that state and submits the same local shape at its new position. Changing its vertical bob has no effect on steering or the replay outcome.

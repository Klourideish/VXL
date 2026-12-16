# Precision · integrate a dimensioned part

The [Precision guide](PRECISION.md) covers geometry and fit. For a first project use the furnished room’s cabinet and TV to practise alignment, measure support height and reuse finishes. Both pieces are authored in metres.

1. From the extracted developer root, run `.\vxl.exe new fitting --with 'spatial-construction,spatial-material,spatial-render'`.
2. Open `games/fitting/game.vxl.toml`. Append the seven `[[assets]]` blocks from the [room manifest](../development/ashcombe/game.vxl.toml) after the project settings. Keep the paths unchanged. The example does not use the room’s lighting system.
3. Replace `games/fitting/main.luau` with the first code block in [Place two pieces](../assets/shared/ashcombe@0.1/INTEGRATION.md#place-two-pieces). Notice how the TV sits at the height of its support.
4. Run these commands from the developer root. Close Workbench before continuing.

```powershell
.\vxl.exe types fitting -o fitting.d.luau
.\vxl.exe validate fitting --prepared --first-tick
.\vxl.exe workbench fitting
.\vxl.exe pack fitting fitting.vxl
.\vxl.exe validate fitting.vxl --prepared --first-tick
.\vxl.exe play fitting.vxl
```

Change the cabinet width, leave the television at its original size and check the fit again. If the support height changes, use the scaled height when placing the TV. Check the [bounds](../assets/shared/ashcombe@0.1/DIMENSIONS.md). For a recessed control, follow the [extruded plate example](PROFILES.md) and repeat the [clearance checks](MESH_INSPECTION.md).

Use new IDs and output paths on later runs. The [shipping guide](DISTRIBUTION.md) covers packaging and the required notices.

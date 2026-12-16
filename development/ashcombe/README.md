# Residential Living Room · Ashcombe 0.1

[All twelve pieces](../../assets/shared/ashcombe@0.1/README.md) · [Reuse a piece](../../assets/shared/ashcombe@0.1/INTEGRATION.md) · [Dimensions](../../assets/shared/ashcombe@0.1/DIMENSIONS.md)

![The living room in daylight](../../docs/images/Ashcombe.png)

From the extracted developer folder, double-click **Open Living Room.cmd** or run `.\vxl.exe play development/ashcombe`. Press **Z** for the next view and **X** to go back. Cycle through the furnished room, reading corner, seating, media wall, evening lighting and twelve individual objects. The furniture is static. Close the window to exit.

## Inspect the construction

Open `.\vxl.exe workbench development/ashcombe`. [main.luau](main.luau) prepares one piece per coroutine step and records the geometry counts. [room.luau](room.luau) places the furniture, adds the shell, framed landscape, window and dressing, then sets the camera and lighting. Both lamps use the same shade material. At dusk, the host increases shade emission and warms two lights. Individual pieces leave lighting, movement and collision to the game.

To use your first piece, copy the seven mounts in [game.vxl.toml](game.vxl.toml) to your own game, then follow [the cabinet and TV example](../../assets/shared/ashcombe@0.1/INTEGRATION.md). The [nine finishes](../../assets/shared/ashcombe@0.1/finishes.luau) are generated in Luau. Leave the shared files intact and override tints or finishes in your own project.

## Prepare a standalone copy

From the developer root, run the optional [delivery helper](../../verification/toolkit/README.md) with Python 3.11 or later. Choose a fresh output folder.

```powershell
python -B verification/toolkit/delivery.py check development/ashcombe out/room --bake --tier first-tick --trace development/ashcombe/Room.json
.\vxl.exe play out/room/ashcombe.vxl
```

The helper runs Baker, stages the products, packs the project and checks the package against an empty library. The included short replay opens the initial view. Use the view controls to inspect individual pieces.

# Local and streamed worlds

Open [Lantern Line](../games/lantern/main.luau) for the fixed-step drive loop, [district.luau](../games/lantern/district.luau) for region transitions and [town.py](../games/lantern/town.py) for the small repeated record format. The world covers a 512 by 512 grid of addresses with reused blocks. The example demonstrates streamed state and revisiting a delivery. It does not demonstrate hundreds of thousands of unique street designs.

Lantern Line includes its nine required [support modules](../games/lantern/assets/general/) inside the editable project. [The catalogue module](../games/lantern/assets/general/catalogue.luau) loads all six recipe groups. Keep that folder intact when repacking. The separate world file remains required.

1. Author stable one-based region IDs. Keep durable game identity distinct from cache entries. See [byte pages and grouped records](STREAMING.md) and [the packer](../tools/world_pack.py).
2. Request a window around each observer. Distinguish prefetch, render, gameplay and physics requirements. Pin interactive or transferring objects until handover completes. Use explicit resident budgets for the union. Keep simulation schedules independent of camera visibility.
3. Store sparse changes under stable keys. Validate the revision on reopen. A region ID or journal change can affect existing saves. Use disposable saves for development.
4. In the extracted developer ZIP, run `.\vxl.exe replay playables/lantern-line.vxl games/lantern/delivery.json`. Inspect the checks for the restored delivery after returning to the block. Keep both package files together.

See [world-stream](../capabilities/world-stream@0.1/README.md), [spatial-scene](../capabilities/spatial-scene@0.5/README.md) and [resource policy](RESOURCES.md) for scheduling, bulk changes, resident parts and geometry hints.

## Survey plates

[World geography](../capabilities/world-geography@0.1/README.md) supplies a finite stylised survey. The plate indices are 1 land and relief, 2 rock provinces, 3 mineral seams, 4 rivers and divides, 5 caves and faults, 6 temperature, 7 rainfall, 8 woodland, 9 arable ground, 10 settlement sites, 11 roads and trade, 12 lost places, 13 wet ground. Reuse a retained image when switching layers. A plate is a display sample. Use the survey and [terrain queries](PAGING.md) for local surface or collision decisions. Check [voxel grids](../capabilities/voxel-world@0.1/README.md) and [water](../capabilities/world-hydraulics@0.1/README.md) separately.

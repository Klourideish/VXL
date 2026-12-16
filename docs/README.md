# Authoring guide

Use PowerShell at the extracted developer root. When a reference uses `vxl`, run `.\vxl.exe`. Replace uppercase path names with your own. Use fresh output folders. [Start with Bento Brawl](../QUICKSTART.md).

| Goal | Read | Open alongside |
| --- | --- | --- |
| Make a first interaction | [Project layout](GAME_CREATION.md), [Luau callbacks, input and saves](LUAU.md) | [Tide Run](../tutorial/README.md), [Buoy](../games/buoy/main.luau) |
| Choose APIs | [Capability catalogue](../CAPABILITIES.md), [full Luau declarations](luau.d.luau) | [Machine catalogue](catalogue.json) and the selected module.toml files |
| Build art and characters | [Asset workflow](ASSET_CREATION.md), [efficient construction](EFFICIENT_ASSET_AUTHORING.md), [profiles](PROFILES.md), [mesh inspection](MESH_INSPECTION.md) | [ATLAS 0.2](../assets/LIBRARY.md#atlas-02), [Residential Living Room](../assets/LIBRARY.md#residential-living-room) |
| Fit a dimensioned part | [Precision](PRECISION.md), [integration walkthrough](PRECISION_INTEGRATION.md) | [Dimensions](../assets/shared/ashcombe@0.1/DIMENSIONS.md), [finishes](../assets/shared/ashcombe@0.1/finishes.luau) |
| Animate and score | [Motion](MOTION.md), [music authoring](../MUSIC_AUTHORING.md) | [Bento Brawl](../games/bento-brawl/README.md) |
| Plan workloads | [Rendering and budgets](FOUNDATION.md), [resource limits](RESOURCES.md), [worlds](WORLD.md), [streaming](STREAMING.md), [terrain](PAGING.md) | [Lantern Line](../games/lantern/game.vxl.toml) |
| Prepare and test | [Prepared assets](PREPARED_ASSETS.md), [Baker](BAKER.md), [production](PRODUCTION.md), [replay and IPC](CONTROL.md) | [Isolated delivery](../verification/toolkit/README.md) |
| Release your game | [Shipping](DISTRIBUTION.md), [licensing](../LICENSING.md), [security](../SECURITY.md) | [Known limitations](../KNOWN_LIMITATIONS.md) |

`.\vxl.exe --help` lists the commands. Add `--help` after a command for its arguments. Treat project input as executable content, including during validation.

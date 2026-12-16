# Reusable asset catalogue

Choose one of two collections. Start at the [developer root](../QUICKSTART.md). Copy the relevant mount rows into your own game, preserve their logical paths and give each instance independent state. Keep the shared recipes immutable. [Machine-readable index](catalogue.json) · [Licences](../licenses/SCOPE.md)

## ATLAS 0.2

| Build | Read | Try |
| --- | --- | --- |
| Anatomy and expression | [Human 0.2](shared/human@0.2/README.md) · [12 body and face descriptions](shared/human@0.2/examples.luau) · [provenance](shared/human@0.2/LICENSES.md) | [ATLAS starter](../development/atlas-starter/main.luau). Press Z to cycle through the subjects. |
| Skin, eyes and lighting | [Surface & Light 0.1](shared/atlas-light@0.1/README.md) · [mounts](shared/atlas-light@0.1/mounts.toml) | Follow the single-portrait tutorial to select among four surface treatments and five lighting rigs. |
| Hair and movement | [Character & Hair 0.1](shared/atlas-hair@0.1/INTEGRATION.md) · [cut parameters](shared/atlas-hair@0.1/cast.luau) | [One portrait](../development/atlas-hair-portrait/main.luau). Rotate with Left and Right, then inspect [subject.luau](../development/atlas-hair-portrait/subject.luau). |

```powershell
.\vxl.exe workbench development/atlas-starter
.\vxl.exe workbench development/atlas-hair-portrait
```

Close the first window before opening the next. The portrait mounts its own surface and motion adapters. Use its [complete manifest](../development/atlas-hair-portrait/game.vxl.toml) when working with hair.

## Residential Living Room

[![Ashcombe room with a sofa, reading chair, bookshelves and media wall](../docs/images/Ashcombe.png)](../development/ashcombe/README.md)

**Open Living Room.cmd** launches the [editable showcase](../development/ashcombe/README.md). Use **Z** and **X** for five room views and twelve individual pieces. The layout, cameras and evening lighting belong to the project. The reusable furniture and surface recipes live in [Ashcombe 0.1](shared/ashcombe@0.1/README.md).

```powershell
.\vxl.exe play development/ashcombe
```

Start with the [piece list](shared/ashcombe@0.1/README.md), [dimensions](shared/ashcombe@0.1/DIMENSIONS.md) and [nine procedural finishes](shared/ashcombe@0.1/finishes.luau). The [integration guide](shared/ashcombe@0.1/INTEGRATION.md) shows how to place a cabinet and television or change an armchair’s fabric.

## Authoring references

Use [efficient asset authoring](../docs/EFFICIENT_ASSET_AUTHORING.md) to choose density, [Precision](../docs/PRECISION.md) to plan a fitted part, and [prepared assets](../docs/PREPARED_ASSETS.md) to bake a project. The [capability catalogue](../CAPABILITIES.md) covers the underlying operations.

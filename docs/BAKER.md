# VXL Baker

Preparation is an optional workflow; see the [asset creation guide](ASSET_CREATION.md) for when to use it. Baker runs the same asset constructors used by Play and headless validation. It writes immutable native mesh, surface and vector payloads that a runtime can reuse through the prepared resource APIs. Layered material baking automatically participates. Native spatial assembly topology can be shared in memory across runtime VMs when its validated nodes, bind transforms, materials and geometry identities match. Asset source still supplies rig and collider definitions. Mutable actors, physics bodies, live poses, palette state and instance transforms belong to their own runtime.

```powershell
.\vxl.exe baker .\prepared-project --project my-game
```

For a Luau project, Baker runs the entry and calls the optional `prepare()` hook until it returns `true`. Move bounded resource preparation into that hook. Baker does not advance `update`, submit drawing frames or start audio. Use `--deadline-secs` to set a 1–300 second deadline per project or asset. To cancel, supply `--cancel-file` when starting the job and create that file when you want it to stop. Cancellation is checked between steps, at Luau interrupt points and before publishing the output. An individual native call must return before cancellation can take effect. The output path must be new. Failed and cancelled jobs do not publish a partial directory.

Play and Workbench use the same `prepare()` hook under a separate 350 ms deadline per step. Gameplay ticks wait for a ready result. The entry, fixed update and draw keep their existing deadlines.

## Budgets and ownership

Baker follows the [project surface policy](LUAU.md#surface-budgets) and the separate [capacity.preparation limits](RESOURCES.md). Each product is limited to 16 MiB. Capture holds encoded outputs until publication, so allow additional working memory. The runtime shares verified surface bytes with their project files. File buffers remain loaded while mounted. A valid surface over the unified working-set limit reports pressure and stops admission. Missing or invalid products can still build live. Check separate integrity, payload and budget counters.

For [shared finishes](../capabilities/spatial-variation@0.1/README.md), construct both finishes during preparation. Each distinct recipe produces one ordinary product. Maps, modes and placement bindings stay in the editable script.

## Prepared resources in a project

Products are content-addressed `.vxc` files under `assets/cooked/native/` within the output. Move that subtree into the editable project under the same relative path to include it in the package. Keep the editable source files. Never put generated products in the input list. See [prepared assets](PREPARED_ASSETS.md).

```luau
local spatial = require("spatial-render")
local label = "assets/cooked/my-crate.vxc"
local revision = 1
local inputs = {"assets/crate/generator.luau"}
local parameters = "size=2;colour=#aaccee"

local mesh, triangleCount, vertexCount = spatial.prepared_mesh(
    label, revision, parameters, inputs, function()
        return buildCrateMesh(2, "#aaccee")
    end
)
```

Supply a stable label identifying the resource, a positive recipe revision, canonical parameters and all resolved source dependencies. A changed parameter, recipe revision, source file or native product format changes its key. The label is the recipe identity, while Baker chooses the actual output filename. `prepared_mesh_read` checks memory and available products. On a miss, use the ordinary constructor and call `prepared_mesh_store`. This two-step form permits yielding during the fallback procedure. The mesh APIs return the handle, triangle count and vertex count. Prepared meshes are immutable and can be drawn or attached repeatedly with independent transforms.

Use `spatial-material.prepared_sheet` for a generated colour sheet, with a callback that returns `material.sheet`. `material.bake` derives its key from the validated layered recipe automatically. Use `vector-assembly.prepared_assembly` for an immutable vector group, with a callback that returns `vector.compile`. As with prepared meshes, transforms and gameplay state belong to placed instances.

Use [`artwork.prepared_rgba`](../capabilities/artwork@0.2/README.md) when the same illustration feeds 2D art or a spatial colour sheet. The builder returns the straight RGBA8 buffer from `artwork.bake`. Keep the image or sheet handle after preparation.

Baker reports product paths, output bytes, preparation steps, resource hits, misses, rejected products and native builds. The retained mesh, surface and vector byte totals exclude GPU and Luau memory. The topology total conservatively includes its referenced geometry and can overlap those totals. The cache is bounded. On missing or rejected products, ordinary resource constructors remain available under the runtime’s existing callback limits.

# Choosing a workload

Start with a base-only vector game. Add providers when they solve an actual problem. Schema 3 projects use exact pins and capacity version 1. [Buoy](../games/buoy/main.luau) uses defaults, [Bento Brawl](../games/bento-brawl/game.vxl.toml) adds 3D parts, timing and effects, and [Lantern Line](../games/lantern/game.vxl.toml) selects a world profile. Change individual capacities only after reading [resolved limits](RESOURCES.md).

## Geometry and surfaces

Build a master mesh for the closest camera. Preserve topology at seams and fitted joins. Eligible opaque rigid prepared geometry can use derived levels. Keep exact parts at full detail with `detail_px=0` in draw options. Compare silhouettes at game and inspection distances and test shadows. See [spatial rendering](../capabilities/spatial-render@0.8/README.md).

### Surface preparation

Generate expensive immutable sheets during `prepare`. Reuse local UVs and bind independent wear, labels and tints without baking one large sheet per instance. Keep silhouette, holes and moving boundaries in geometry. Compare the [woven, glazed and timber finishes](../assets/shared/ashcombe@0.1/finishes.luau). Count CPU payloads, GPU residency and per-view submissions separately. See [layered materials](../capabilities/spatial-material@0.4/README.md) and [variation](../capabilities/spatial-variation@0.1/README.md).

## Cameras, lighting and optics

Resolve one pose each tick. Share rigid render packets when visibility and membership permit. Submit cameras, private layers, light setup and facing geometry per view. Treat the shadow pass, extra cameras and planar captures as additional costs. For a perspective view with quality lighting, call [optics setup](../capabilities/spatial-optics@0.1/README.md) before eligible draws. Keep a convincing raster fallback and a panorama for unseen surfaces. Advanced ray paths depend on adapter, geometry and budgets. Use `VXL_RAY_MIB=0` to check fallback. Compare [film](../capabilities/spatial-film@0.1/README.md) with [optics](../capabilities/spatial-optics@0.1/README.md).

## Scheduling and diagnostics

Use [replay](CONTROL.md) with the same input, dimensions and settings. Timings depend on the machine. Measure startup separately from play. Compare `preparation`, `capacity` and rendered `performance`, including late uploads, pipeline creation and per-view demand. Use `--render --gpu-passes` when supported. Worker timings overlap. `VXL_WORKERS` changes worker selection. Test the default before tuning. An empty-input first tick does not establish how a live game performs.

## Cache policy

`.\vxl.exe graphics-cache` shows the local store and shader inventory. The default path is `%LOCALAPPDATA%\VXL\render-v1`. Set `VXL_CACHE_DIR` to a private parent for isolated runs. Set `VXL_CACHE_MIB=0` to disable the local cache. `VXL_LOCAL_PRODUCTS=1` permits reuse of locally built products, so leave it unset for construction audits. Shipped prepared products take precedence. Keep driver blobs, local observations and caches off shared drives and out of releases. See [production plans](PRODUCTION.md).

# Production packages

## Covering more than the opening

In M0.33 train separate routes in the same production build. For example, from the preview root with a fresh output path use

```powershell
$v = '.\vxl.exe'
& $v pack games/bento-brawl route.vxl --production --warm-trace games/bento-brawl/tests/ring.json --warm-trace games/bento-brawl/tests/pair.json --warm-at 12,110,139,310
```

Baker runs once. Each trace starts in a fresh session VM. The same sorted, unique prefix and additional sample ticks apply to every trace. Each must reach the last selected tick. At most 16 traces, 768 total rendered samples and 32 pipeline bits are admitted. `training.passes` reports new demand then coverage after each merge. Check unmatched products after the bounded product list fills. Trim redundant samples or split incompatible content if necessary. `preparation.linking` counts native owners, references and pre-compression bytes avoided by production linking. Standalone Baker products remain self-contained.

Replay the **package** over additional routes with `--render`. Read `preparation.production.package_coverage` for demand outside the shipped plan, even when local history covers it. Inspect `post_start_builds` and individual build labels for actual additional work. Shadow and helper pipelines can still be created on demand. A cold local store can still benefit from driver caches. Use a fresh `VXL_CACHE_DIR` and separate first and repeat processes. Never delete a user's cache to run a comparison.

Use this path when a project repeatedly pays to load large prepared products or to set up the first spatial view. Keep editing the same directory, recipes and capability pins. The standard packer still produces compact archives. The production path favours launch time and keeps the editable files.

## Build

Run from the developer folder. Choose fresh outputs.

```powershell
$vxl = ".\vxl.exe"
& $vxl pack games/bento-brawl platter.vxl --production --warm-trace games/bento-brawl/tests/ring.json
& $vxl validate platter.vxl --prepared --first-tick
& $vxl play platter.vxl
```

* `--production` runs the existing project Baker in a bounded session VM (120 seconds), overlays the results in memory, resolves the usual embedded providers and atomically publishes a new archive. No Vulkan device is needed for this step alone. Use the separate `baker` command for individual products, cancellation or a custom deadline. Archive reuse and production compilation are mutually exclusive.
* `--warm-trace FILE` adds an offscreen Vulkan replay in a second, session-only VM at 3440 × 1440. This **does** run update and draw. It renders an opening prefix, one tick by default. Add --warm-at 270,810,1550,1940 to also render those zero-based ticks of the same trace. All intervening updates and checks run in order. Choose samples through tick 65535 with at most 768 rendered ticks total. Draw-dependent controllers and capture feedback can require contiguous training. Use `--warm-frames N` for 1–768 ticks within the trace. Check the pack report for `warm_plan`, product count, pipeline masks and mirror demand. Choose an opening representative of the actual first camera. Training is optional and requires a working adapter.
* Use the [isolated delivery check](../verification/toolkit/README.md#isolated-delivery) for repeatable builds. Direct packing preserves other mounted files including any unrelated earlier products. The check removes the old generated native subtree in a temporary copy and builds from source. It verifies the result against an empty library. Existing archives stay intact.

```powershell
python verification/toolkit/delivery.py check games/bento-brawl platter-check --tier first-tick --production --warm-trace games/bento-brawl/tests/ring.json --trace games/bento-brawl/tests/pair.json --capture
```

## What moves out of the first draw

1. **Mount.** The standard ZIP container stores native products and files of at least 256 KiB directly. Small scripts and metadata still use DEFLATE. Provider resolution, path, size and integrity checks remain in effect. This trades larger installed archives for much less decompression. A compressed outer ZIP is useful for transport. VXL still reads the complete project into memory.
2. **Geometry.** Baker mesh key version 2 uses a little-endian `MSH2` payload inside the existing hashed envelope. Two u32 counts precede the original 80-byte vertices and u16 triangle indices. At most 65,536 vertices fit exactly. Normals, UVs, skin, weights, corrections, colour and triangle order survive. The decoder checks lengths, attributes, index range and budgets and recomputes bounds. Valid aligned arrays borrow immutable mounted bytes. Mutation detaches a private array. Misaligned data uses a checked copy. The GPU packer copies native-width indices to padded page ranges. Old key/version 1 is read when the current key is absent, with range checks before narrowing. Rebuild for the target engine when publishing to an older runtime.
3. **Materials.** Existing prepared colour and paired material mip chains already have uploadable representations and shared backing. The same surface admission rules, cached finish identities and texture arrays handle prefetch and misses. No lossy transcode, additional material variants or extra texture cache is required.
4. **Pipeline demand.** VXL creates only requested colour pipelines using the actual shading path, material and depth or transparency state. A versioned ZIP comment (`VXL-WARM-6`) records the union of observed colour variants, mirror demand and up to 960 sorted resident prepared mesh-level and surface keys in hex at the end of training. The five base mask positions are general, packet sky, indexed persistent, open persistent and conventional lighting. For each shading path, bits 0 through 20 address full vertices and bits 21 through 41 address compact terrain. The reflected pair distinguishes general and open lighting. The hybrid mask serves advanced features. V6 adds five raster_only masks for the ordinary alternatives to observed query variants. Raster devices and the zero ray budget use these alternatives. V5 keeps its original combined base masks. All share the same bit numbering. Versions 1 through 4 infer reflection demand from the optical sheet path. Version 1 plans can only address the first range. V1 and V2 use a single general mask for several camera types. The loader predicts cheaper families from the optical and prepass bits. Draw always selects the actual type and compiles any miss. Plans over 32 colour variants are omitted. Mesh and surface selection requires a live prepared resource with the matching digest. Unrecognised, malformed or out-of-bounds plans are ignored. Change the plan version if the bit ordering changes. Repack after changing the opening view or source.
5. **Device work.** On a fresh spatial renderer a worker builds the selected pipelines from VXL's embedded shaders on the active device while the VM prepares resources. The renderer stages mapped geometry pages as soon as game preparation is ready. Play polls compilation between pumps. Replay waits at the readiness boundary. The renderer installs surfaces against the finished layouts and submits queued transfers. These operations still take time. No portable driver binaries are assumed. A warm renderer keeps its caches on project changes. Unseen variants, new cameras, new assets and evictions take the normal demand path. Loading the project never requires a hit.
6. **Play scheduling.** With a plan, Play can advance up to 64 preparation callbacks per event pump, checking a 5 ms slice between callbacks. An individual callback can take longer. Existing per-call, cumulative and step limits still apply. Update waits for readiness. Progress drawing may see fewer intermediate steps. Preparation must work without intermediate draws, as it does in Baker and replay. Workbench replacement keeps its existing schedule.

## Diagnose a build

In replay JSON, compare `preparation.project_load_cpu_ms`, `game_boot_cpu_ms`, `resource_prepare_ms`, `renderer_init_cpu_ms`, `cooked` and `production`. Read `production.warmup.worker_ms` as overlapping time. Add only `wait_ms` and `stage_ms` to the serial phases. Staging measures CPU work through submission, excluding completion on the GPU. Check `mesh_bytes`, `surface_bytes`, `fallback` and the first frame's upload counters. The observed plan reports counts and masks. Logical retained mesh and surface bytes can alias the mounted file allocations. Do not add those figures to estimate process memory.

Play IPC `perf.preparation` includes `warmup` and `ready_submission_ms` from the start of project loading to the first successful submission after preparation. Earlier submissions can contain loading visuals. Presentation and display latency are separate. Set `VXL_SKIP_WARMUP=1` before launch to disable both advance staging and the Play scheduling change. Remove the variable to re-enable them.

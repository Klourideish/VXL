# Choosing capacity for a VXL game

Use `vxl resources GAME` before raising limits. M0.33 reports `project.active_pools` and `regional_pools` from the resolved graph. Transitive requirements count. Unselected spatial, surface and physics ceilings no longer inflate all host admission estimates. A world stream can still decode geometry and surfaces. An estimate sizes a conservative admission check and is separate from process working set and GPU residency. Device limits still apply to active pools. See [profiles and examples](FOUNDATION.md).

VXL keeps rigid geometry in larger pages to reduce binding changes across indirect runs. Measure actual GPU mesh capacity, including the shared zero motion stream. Share camera rows explicitly for a common animated pose. The ray scene is shared only for equivalent membership and hit data. See [execution](FOUNDATION.md) for work admission, startup and memory measurements.

VXL allocates a separate packed buffer for eligible optical views. VXL_RAY_MIB sets the payload limit, default 128 MiB. Budget separately for driver acceleration structures and scratch. Use replay --gpu-passes, performance.transport and [hybrid diagnostics](FOUNDATION.md) to check admission, rebuilds and fallback.

[Adaptive meshes](FOUNDATION.md) charge source plus retained index and fetch streams against cpu_mesh_mib. Each demanded level is a separate entry under gpu_mesh_mib. Allow room for multiple eye distances and shadow masters. Measure gpu_mesh_capacity_bytes, gpu_sheet_texel_payload_bytes and preparation.cooked.retained_mesh_bytes separately. Packets use retained_parts and each submitted view still spends its own part allowance.

Local rendering caches default to a 1 GiB disk allowance independent of game limits. Set VXL_CACHE_MIB for the host, inspect with vxl graphics-cache and read [the storage policy](FOUNDATION.md). GPU mesh admission uses conservative logical page sizes. Reported allocation counts the physical motion stream once when multiple rigid pages share it. The CPU product stays intact.

Run `vxl resources` for the machine-readable key list, ranges, units and complete profile expansions. Run `vxl resources games/bento-brawl` or `vxl resources path/to/game.vxl` for a project's requested settings, resolved plan and host estimate. Neither command starts a game. The same runtime accepts every profile.

## Start small

`vxl new` creates a schema 3 project. Add the following to its `game.vxl.toml` after the top-level game settings. Put any `[[assets]]` tables after the capacity section. Keep provider declarations at the top level.

```toml
[capacity]
version = 1
profile = "town"

[capacity.render]
parts_per_view = 48000
parts_per_frame = 96000
retained_parts = 150000

[capacity.simulation]
script_mib = 80
bodies = 1536

[capacity.persistence]
save_kib = 128
```

The resolver starts with the profile and applies individual overrides. Omit `[capacity]` for the small defaults. An explicit request requires `version = 1`. Unknown keys, unknown profiles, negative values, unsupported ranges, and a frame smaller than one view fail during project loading. A capacity setting never selects a provider. For example, using physics still requires a physics capability, and streaming requires [world-stream](../capabilities/world-stream@0.1/README.md).

| Profile | Parts per view | Parts per frame | Retained parts | Static MiB | Stream MiB | Play VM MiB | Bodies |
|---|---:|---:|---:|---:|---:|---:|---:|
| small | 8,192 | 65,536 | 32,768 | 64 | 256 | 40 | 1,024 |
| town | 32,768 | 65,536 | 131,072 | 128 | 256 | 64 | 1,024 |
| world | 65,536 | 131,072 | 262,144 | 128 | 384 | 96 | 2,048 |
| survey | 320,000 | 320,000 | 320,000 | 256 | 512 | 64 | 1,024 |

Choose **town** for a compact level kept resident, **world** for traversal through a bounded neighbourhood and **survey** for a dense simultaneous view. These values are admission ceilings. Increasing them does not populate a scene, start a streaming worker or allocate the corresponding GPU buffers. A larger valid request may still exceed the available host or device allowance.

## What each group controls

Every heading below is relative to `[capacity]`. Memory settings use binary MiB or KiB. The table gives the small defaults.

| Group | Keys and scope |
|---|---|
| `render` | `parts_per_view`, `parts_per_frame` and `retained_parts` count mesh submissions or retained parts. One logical object can have many parts. Views share the frame ceiling before renderer culling. `views = 64`, `scenes = 256`, `palette_matrices = 1048576`. |
| `render` | `cpu_mesh_mib = 192`, `gpu_mesh_mib = 128`, `static_mib = 64`, `stream_mib = 256`. Prepared and generated meshes share the VM geometry budget. An attached region or hidden row costs one retained entry. Templates and optional complete CPU views charge static bytes. CPU static data, GPU geometry pages and dynamic GPU streams have separate limits. |
| `render` | `assembly_entries = 131072`, `effect_packets = 8192`, `placement_rows = 8192`. `pose_mib = 32` covers pose graphs and actor workspaces. Topology, actors and placement data consume retained entries. Placement rows include target envelopes. An effects batch leases its requested packet count and grows its vectors on demand. |
| `surfaces` | `cpu_surface_mib = 96` covers generated and prepared mip payloads together. `surface_cache_mib = 32` is contained in this pool. `coverage_cache_mib = 16` is separate. `gpu_surface_mib = 64` covers the union used by simultaneous views. Zero disables the corresponding cache. The older `[resources]` table is accepted separately. Use only one surface table. |
| `simulation` | `script_mib = 40` controls Luau memory. The 40 ms update and draw watchdogs remain independent. `bodies = 1024`, `joints = 2048`, `colliders = 24576` cover the combined 2D and 3D worlds in a VM, including sleeping bodies and physical character joints. A multi-part body consumes several collider slots. |
| `preparation` | `steps = 8192` bounds preparation callbacks. `script_mib = 256` is the separate Baker VM allowance. `products = 1024`, `output_mib = 160` limit Baker output. The separate trace-based cook command keeps its own limits. |
| `package` | `files = 2048`, `expanded_mib = 256` bound eager project contents. Mounted files and packaged provider declarations count. The individual file ceiling is 64 MiB. A Baker product has a separate 16 MiB payload ceiling. Allow room for the resulting products in the final package. |
| `persistence` | `save_kib = 64` bounds the UTF-8 save slot and JSON encoded size. JSON structure limits remain in effect. Session validation and replay use memory-only slots. Persistent writes use staged replacement. |
| `world` | `decoded_mib = 32`, `prefetch_mib = 8`, `pending_reads = 32`, `commits_per_tick = 12`, `journal_mib = 16`. The world profile raises these to 128, 64, 64, 16 and 64 respectively. Add `tracked`, `advance_limit` and `prime_kib` for the [simulation calendar and geometry hints](WORLD.md). Defaults are 16,384 / 4,096 / 2,048 and the world profile uses 131,072 / 16,384 / 4,096. Host admission allows 512 bytes per tracked identity for an enabled world. Keep headroom for the directory, old and new required pages and the largest decode scratch area. The region journal has a separate identity and limit from the regular game save. |

Schema 3 separates archive and preparation limits from surface policy. Changing only a texture allowance does not enlarge the package. Schema 1 and 2 cannot request `[capacity]`. Capacity settings do not change a prepared mesh or finish recipe key. The complete project identity still reflects the manifest bytes.

## Inspect actual demand

```powershell
.\vxl.exe resources games/bento-brawl
.\vxl.exe validate games/bento-brawl --prepared --first-tick
.\vxl.exe pack games/bento-brawl .\bots.vxl
.\vxl.exe validate .\bots.vxl --prepared --first-tick
```

Read `capacity.requested`, `capacity.resolved`, `capacity.usage` and `capacity.surfaces` in validation or replay JSON. Baker includes the report under `preparation.capacity`. Validation exercises CPU admission. Use a rendered replay on the target adapter to exercise device checks and see GPU streams. The Luau call below returns a read-only snapshot of the plan and observed counters. Take it occasionally for diagnostics.

```luau
local report = vxl.resources()
local frames = report.usage["render.parts_per_frame"]
if frames then
    print(frames.peak_used, report.resolved.render.parts_per_frame)
end
```

Counters appear when observed. Missing entries indicate an unobserved resource. Each meter records `used`, `allocated`, `peak_used`, `peak_allocated` and `refusals`. Most byte counters end in `_bytes` or `.bytes`. `world.bytes_read` reports cumulative I/O. For streams and vectors, allocated capacity includes unused storage. For leases and solver counts, allocation is the charged count. `device.storage_rows` and `device.storage_bytes` compare the request with the effective binding ceiling. These counters do not measure process RSS or total VRAM. Surface backing and mounted prepared payloads can overlap. Never sum all meters to estimate memory. Script usage is sampled. Activation counts describe the solver's active dynamic set.

When a view fails, check submitted parts before occlusion, including split-screen cameras and additional geometry passes. Fewer draw calls can leave part counts unchanged. When resident objects fail, remove distant registrations or change the residency window. Hiding registered objects leaves their leases live. When a save or world transaction fails, preserve the previous state and surface the reported error.

## Safety and deployment

- Host admission estimates simultaneous demand, including old and new allocations during growth, scripting, package data, physics, static data and working buffers. On Windows it uses 60% of the smallest available physical, process address and commit headrooms, capped at 6 GiB. A host without memory telemetry falls back to 2 GiB. These are planning estimates. Driver allocation and contact-heavy simulation remain workload dependent.
- Attaching or resizing a renderer checks storage binding and buffer ranges, texture dimensions, render target dimensions and samples. The device allowance applies a conservative 3 GiB ceiling bounded by host headroom. Direct driver free-VRAM telemetry is unavailable here. GPU row storage uses 112 bytes per selected part, plus separate palette and other streams. Growing streams must fit the rounded allocation and replacement overlap. The renderer can reject a frame whose simultaneous working set exceeds a pool.
- The engine keeps representation limits such as 65,536 local mesh vertices and 24 authored collider parts per body. Raising game resource settings cannot alter an index format, bypass a watchdog or enable an undeclared capability.
- For streamed games, distribute the game and its matching .vxw file together when it uses world-stream. The source sidecar is `world.vxw` beside `game.vxl.toml`, with `assets/world.json` embedded in the game. Pack, import and extract verify page hashes with bounded scratch. Pack publishes the archive last and refuses to overwrite an unrelated sidecar. Use a new output name for a changed world. Runtime loading verifies the directory and checks individual pages as they arrive.


## volume and water requests

A project must select the provider separately. Put the applicable groups below the profile declaration in schema 3. This sample selects the world profile without region streaming.

```toml
[capacity.voxel]
storage_mib = 384
workers = 6
jobs = 48
changes = 180000

[capacity.hydraulics]
basins = 16384
links = 65536
wheels = 4

[capacity.render]
cpu_mesh_mib = 576
gpu_mesh_mib = 320

[capacity.persistence]
save_kib = 4096
```

| Key | Default | Allowed | Charge |
|---|---:|---:|---|
| voxel.storage_mib | 256 | 1 to 4,096 | Loaded storage and staging checks in MiB |
| voxel.workers | 4 | 1 to 32 | Effective worker count also respects available parallelism and job limit |
| voxel.jobs | 64 | 1 to 512 | Outstanding sections and bounded completions |
| voxel.changes | 500,000 | 1 to 16,000,000 | Cells differing from the sealed baseline |
| hydraulics.basins | 4,096 | 1 to 524,288 | All live basin and patch nodes |
| hydraulics.links | 16,384 | 1 to 2,097,152 | Directed and signed connections |
| hydraulics.wheels | 32 | 1 to 8,192 | Loaded shafts |

Host admission adds voxel storage, 18 MiB per configured worker up to the job count, 64 KiB per job and 128 bytes per change. Hydraulic pools add 256 bytes per basin, 192 per link and 256 per shaft to the estimate. Both sets are conditional on provider selection. These values plan overlap. Buffers grow on use. The game plan's resolved host estimate is 3,817,836,544 bytes on the reference run. Measured use is reported separately.

CPU and GPU mesh requests now accept 1 to 2,048 MiB and 1 to 1,536 MiB respectively. General defaults stay at 192 and 128. Each GPU page contains one vertex layout and is bounded by the device buffer limit and 64 MiB paging target. Device pool admission still counts replacement overlap, streams, textures and attachments. The largest individual setting can therefore exceed the safe combined plan. Inspect the diagnostic before increasing any other pool.

Inspect `capacity.usage`, `grid:stats()`, `network:stats()` and `performance.resources` together. For a refused edit, reduce batch size or increase the named pool. For a GPU refusal, check simultaneous view demand, CPU grouping size and replacement overlap. For a save refusal, reduce serialized state or partition a larger world's cold data. A budget for working cells does not imply that an arbitrary set of edits fits a single save slot.

[Volume provider](../capabilities/voxel-world@0.1/README.md) - [Hydraulic provider](../capabilities/world-hydraulics@0.1/README.md)
## geographical requests

The native survey adds four discoverable fields under `[capacity.geography]`. The manifest selects providers independently. The host plan charges the geographical pool only when world-geography is selected.

| Field | Default | Allowed | Illustrative request |
|---|---:|---:|---:|
| resident_mib | 320 | 32–1536 | 384 |
| plates | 13 | 1–13 | 13 |
| stamps | 16 | 0–128 | 16 |
| horizon_m | 1408 | 256–4096 | 1408 |

One active survey and one comparison can be retained. A generation job reserves a 500 × 500 array of native districts, 4,000,000 bytes per requested layer and 96 MiB for working data. The outgoing comparison must be releasable. The old visible survey stays charged during generation. Storage is allocated on demand. The geography.resident_bytes counter reports an estimate with allowances, including the outstanding reservation while a worker runs. Its peak allocation can exceed the retained result. The horizon has a separate distance request. Its mesh handles draw on the same CPU and GPU allowances as the local pages.

An undersized pool reports the old use, new requirement, limit in bytes and the setting to change. A complete survey needs all 13 plates. With a different UI, request only the prefix of layers that you use. Reducing the allowed plate count alone does not reduce a request for an explicit larger set. Depth controls the lower Y bound. Signed-height runs skip unchanged rock between exposed interfaces.

A map viewer can retain one 4 MB display surface and one 4 MB working buffer across layer changes. For other map viewers, replace an existing retained image with `image:replace(rgba)` outside draw. Immutable copies are only needed for simultaneously visible or independently changing displays.

[Geography provider](../capabilities/world-geography@0.1/README.md) · [Terrain paging](PAGING.md)

# Vector assembly 0.1

Pin `vector-assembly@0.1` in a runtime 0.4 project. This native provider exposes `vector.assembly@1`. Compile one local-space layer per set of paths that share a transform and clip. Each submission occupies one frame command, interleaved normally with text, other drawings, retained canvases and spatial views.

```lua
local Vector = require("vector-assembly")
local shell = "M0 0H84Q100 0 100 16V48H0Z"
local panel = Vector.compile({
    {path=shell, color="#222F39B0",
        gradient={x1=0, y1=0, x2=100, y2=48, color="#85959E70"}},
    {path=shell, color="#CEE4DD", width=2},
})

local function draw()
    vxl.push()
    vxl.translate(240, 160)
    vxl.clip(0, 0, 90, 60)
    panel:draw()
    vxl.pop()
end
```

`compile(ops)` copies a dense, ordered array of records and returns an immutable handle. Each record takes SVG path data, a `#RRGGBB` or `#RRGGBBAA` colour and an optional positive stroke width. A zero or omitted width fills using the nonzero winding rule. Strokes use round caps and joins. A fill may set a linear `gradient` with local endpoints and its second stop colour. Identical endpoints use the second stop. Give an outlined gradient two consecutive records, fill first and stroke second. Partially transparent operations composite individually in authored order.

`handle:draw()` uses the current affine transform and rectangular clip. Call it in 2D drawing scope inside `draw`. Compile at load, update or first use, then keep the handle. Changing source records after compilation leaves that handle immutable. Recompile the edited layer and replace its handle. Handles become collectible when the game releases them.

The compiler accepts up to 2,048 operations and 1 MiB of aggregate SVG source in one call. Existing per-path coordinate, path size and segment bounds apply. Each game has a 64 MiB live budget for assembly records and referenced curve elements. Each draw counts its individual operations against the existing 16,384-command frame limit. A layer that would cross the limit is omitted as a unit. Native allocation and tessellation contribute to first-use work. Split unrelated editable layers to avoid rebuilding neighbours.

Lyon prepares a local mesh per handle and screen-scale bucket, with the same tessellation tolerance and gradient coordinates as immediate paths. Repeated draws append precomputed paint vertices and indices under the current transform. Adjacent compatible scissor runs still merge. Each renderer keeps a 64 MiB / 4,096-entry bounded cache. It checks for released handles every 60 prepared frames. Vello traverses the retained path records with its native curve renderer. Both backends remain resolution-independent.

On Lyon, replay and Play performance JSON include a `vector` group. `stream_upload_bytes` measures the full 2D vertex/index payload submitted that frame. `retained_mesh_bytes` measures cached local vertex/index array payload on the CPU, excluding handle metadata, parsed paths, allocator overhead and immediate path caches. `draw_runs` counts merged Lyon draw runs. `assembly_cache_hits` and `assembly_cache_misses` count submitted layers. These counters are separate from spatial GPU telemetry. The current renderer streams projected vertices for both modes. Vello-only frames have no Lyon samples.

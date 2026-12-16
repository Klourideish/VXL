# Ground-level terrain paging

The survey is immutable while exploring it. The geographical model supplies a column sampler to [voxel-world](../capabilities/voxel-world@0.1/README.md). Only the requested neighbourhood has detailed collision and scene geometry. A different survey, a new seed or an authored change needs a new grid. An ordinary editable grid keeps its own construction and checkpoint path.

## Use from Luau

Select `world-geography@0.1`, `voxel-world@0.1` and compatible spatial providers. With a ready survey, supply the game's material definitions in its geographical material order. Reserve slot 24 for water. The following pattern assumes the game owns a retained scene and its binding and removal functions.

```luau
local grid = survey:terrain({id="survey", cell=.25, materials=materials})
local radius = 56
local handles = {}

local function updateGround(x, z)
    grid:focus(x, z, radius)
    local updates, pending = grid:pump(8, false)
    for _, row in updates do
        for _, id in handles[row.id] or {} do scene:remove(id) end
        handles[row.id] = nil
        if not row.removed then
            local ids = {}
            for _, part in row.parts do
                local mesh = bindSurface(part.mesh, part.material)
                table.insert(ids, scene:add(mesh, {x=row.x, y=row.y, z=row.z}))
            end
            handles[row.id] = ids
        end
    end
    return grid:resident(x,z), pending
end
```

Focus, ground queries, actor movement and ray casts use metres. Cell queries use signed integer coordinates. A page comprises 32 × 32 columns. At 25 cm it spans 8 m with an origin at `(8*px,8*pz)`. The page containing the focus receives a square radius of `ceil(radius / page_width)` pages. For example, 56 m requests 15 × 15 pages or 120 m across. The horizontal footprint is 230,400 columns. A one-page axial shift can reuse 210 pages and requires 15 new ones. These counts describe demand, independent of measured throughput.

Use `focus` in update. Repeating a focus inside the same page is cheap. The method returns the number of additions and removals still needed. Its radius ranges from zero to 32 pages. The grid initially requests the nearest pages first. Workers finish out of order. Page IDs, materials and geometry are stable across a revisit to the same survey. Index retained handles by `row.id` and use the supplied metre origin including Y. The revision records the original request. A page started under an earlier focus remains usable if its key still belongs to the same immutable survey and is in demand.

Poll `pump(maximum, false)` for nonblocking presentation. It processes at most the specified number of retirements and worker responses. A nonzero pending count includes work both queued and running. Zero means the current demand is satisfied. Cancelled responses can still drain later. The optional blocking form is useful for deterministic preparation checks. Keep update limits modest so the game can accept input during landing. Wait for the player footprint to be resident before spawning. Movement refuses horizontal substeps over unpublished page edges.

An update with `removed=true` releases the previous page. Also dispose of page-owned trees, decals and other conventional instances. When leaving exploration, release all retained scene entries, material wrappers and mesh references and call `grid:close()`. That cancels work, joins the worker pool and releases the VM slot for another grid. A closed grid cannot resume streaming.

## Geometry, water and collision

The native extractor samples 36 × 36 column centres per page. The two-cell halo supplies neighbouring cap shapes independently of the order in which adjacent pages load. Quantized tops are exclusive. Each shared corner uses the lowest of four meeting columns to choose a one-cell contour. Parallel ramps (3–6) merge along the contour, exterior corners (7–10) meet interior bends (11–14), and the same convex shapes drive collision. Multi-cell drops, opposite-corner saddles and isolated raised cells retain flat caps. Material runs follow sorted formation thresholds. Overlapping cave intervals merge, and an opening through the top lowers the solid surface at that point. A survey's configured depth limits the lower extent. Unbroken buried volume requires no dense sections.

The extractor visits cap faces, cave floors, ceilings and the vertical intervals where solid borders air. A continuous cliff or shaft wall uses a single strip per material run per column, even at kilometre depth. Greedy masks merge complete cell faces. The clipping tables, material-relative UV phase, normal packing and immutable mesh admission apply to the result. Each page groups its geometry by material.

Water uses a separate visible surface in slot 24 with 5 cm level quantization, merged flat patches and vertical skirts. Shallow wet beds drop below the rounded waterline where necessary. Water does not become a solid collider. This representation conveys surveyed levels and leaves dynamic local water to the existing hydraulics capability.

Collision uses the same quantized surface, layers and holes as the mesh. The resident page contains contiguous signed-height and material/shape runs with one offset table. `ground(x,z)` selects the highest exposed surface. `ground(x,z,ceiling)` can select a lower cave floor. Use a ray or footprint clearance check for the roof before placing an actor underground. The mover uses a feet-centred box. It tests the highest occupied point in its footprint, vertical headroom and step height. Streaming is read-only. Preserve the survey parameters and overrides, not the resulting page meshes. The independently selectable resident `V.new` path supports cell edits and delta saves.

## Memory, admission and diagnostics

- `capacity.voxel.workers` and `jobs` bound the shared worker implementation. Cancellation is checked between rows. Foreground publication stages all accepted results before committing resident collision. Obsolete work cannot appear in the new neighbourhood.
- `capacity.voxel.storage_mib` admits the rolling collision and demand records. Each column permits up to 32 cave intervals and 32 layer entries. The worker guards its temporary geometry with 8,192 masks and 65,536 emitted vertices per page. For unusually intricate samples, simplify small surface fluctuations or layer boundaries.
- Rendering uses the normal CPU and GPU mesh allowances. Mesh creation requires space for both outgoing and incoming handles until old references are collected. Grid bytes exclude meshes, geography and illustrated surfaces. `stats()` reports resident pages, requested pages, resident columns, retirements, inflight work, reused pages, evictions, stale results, storage and its peak. Mesh counts refer to published geometry. Worker milliseconds accumulate across threads and publication milliseconds exclude scene binding and GPU upload.
- The GPU geometry cache packs terrain into 32-byte vertices and local 16-bit indices. A weak reference tracks each mesh. After the last strong reference disappears, the next render preparation or idle pass releases the live payload. Unseen live entries expire after 600 frames. Shared buffer pages can retain free space until empty, under pressure, or below half occupancy for 180 frames. Submitted commands may keep buffers alive until GPU completion. Compare payload, allocation and observed process memory separately.

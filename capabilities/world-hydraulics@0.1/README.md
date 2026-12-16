# world-hydraulics@0.1

Optional native provider of `world.hydraulics@1` for VXL 0.4. It advances a local free surface and simple loaded shafts in SI units. Pure networks need no terrain, renderer, rigid-body world or background service. The optional `patch` method accepts a `voxel-world@0.1` grid if that capability is also selected.

```luau
local H = require("world-hydraulics")
local h = H.new()
local pool = h:basin(1.5, 192, 288)          -- bed m, area m², water m³
local lip = h:basin(2.25, 1)
h:source(pool, 0.8)                          -- constant external supply in m³/s
local gate = h:link(pool, lip, 2.25, 1, 4, 0.35, true)
local fall = h:link(lip, 0, 2.25, 1)        -- 0 denotes an external discharge
local wheel = h:wheel(fall, 0.12, 0.52, 1.45, 4000, 980)

local function update(dt)
    h:gate(gate, 1)
    h:step(dt)
    local shaft = h:shaft(wheel)
    -- shaft.work_j is cumulative mechanical work delivered to the load.
end
```

## Volumes and connections

Basin, link and shaft handles are one-based integers local to a network. Allocate the graph once in stable order. `shape(id,bed,area)` changes a basin without removing water. `bed`, `level` and `volume` read it. `link(a,b,sill,width,length?,opening?,oneway?)` connects free surfaces. Defaults are one metre, fully open and bidirectional. `flow(link)` is mean signed m³/s during the last call to `step`. `aperture(link,sill,width)` changes its geometry and clears old momentum on change. `gate(link,fraction)` controls the open fraction of the width, from 0 to 1. `source(id,rate)` supplies a nonnegative external flow.

Use a fixed update tick. Networks subdivide steps of up to 100 ms into intervals of at most 1/120 s. Each interval predicts local inertial discharge from the free-surface gradient with Manning drag (n = 0.030), contraction losses at partial openings (Cd = 0.62) and bounded velocity over dry steps. Free outlets use a broad-crested approximation Q = 0.54 b h √(g h). If withdrawals exceed the donor volume, all outgoing faces get the same scale factor. Each transferred volume is credited once. A downstream basin can drive backflow through a bidirectional link.

`stats()` reports live counts, elapsed seconds, stored volume, accumulated external input and output and the signed balance residual `error_m3`. The residual includes the initial contents of every basin. External discharge leaves this local domain. Route it to another basin instead of endpoint zero if downstream backwater matters.

## Terrain patches

`local first,drains = h:patch(world,x0,z0,nx,nz,minY,maxY)` creates one control volume per horizontal cell and shared faces to each neighbour. All arguments after world use integer voxel coordinates or counts. The height band is inclusive and at most 128 layers. Index local cell (i,j) by `k = j*nx+i`, with node `first+k` and outfall link `drains+k`. The outer perimeter is closed except for explicitly added connections. A column with no bed in the band opens a drain to the lower domain. The maximum number of new links is exactly `3*nx*nz - nx - nz`.

Call `h:refresh(world)` after authoritative terrain edits, before stepping or saving. Refresh resamples all registered patches and preserves their current volumes. It does not wait for visual mesh jobs. The highest occupied cell supplies an equivalent bed from its solid volume. Common face opening determines the equivalent rectangular sill. A top slab seals the cavity underneath. Slopes give correct fully submerged storage, with approximate partial wetting. This single-layer scheme cannot resolve pressurised pipes, overlapping tunnels, breaking waves or entrained air. Check convergence when using finer cells, short links or very deep water. Conservative volume limiting alone cannot guarantee accurate wave speeds.

`fields()` copies two little-endian float32 buffers for presentation. The first interleaves bed and depth at byte offsets `8*(id-1)` and `8*(id-1)+4`. The second stores mean discharge at `4*(link-1)`. Cache samples for repeated cameras. The authoritative calculation remains float64.

## Useful power

`wheel(link,tailwater,efficiency,radius,inertia,loadNm)` accepts one shaft per link. Use a dedicated drop. The head is the upstream level minus the greater of the tailwater and any receiving basin level. Positive flow supplies η ρ g Q H watts at best efficiency. An idealised linear drive torque curve falls from stall to zero at √(2 g H) / radius rad/s. Implicit integration accounts for inertia, drag and resisting torque. `load(wheel,torque)` changes that resistance. A stalled or disengaged load does no useful work. An already moving unloaded wheel can later deliver stored kinetic energy.

`shaft(id)` exposes positive radians modulo one revolution, rpm, flow, head, available watts, drive torque, instantaneous load power and integrated load work. For multi-interval updates, instantaneous readings refer to the last interval. Use differences of `work_j` for production. Wheel torque does not feed back into the hydraulic opening. It is an energy takeoff at a free drop.

## Saving and budgets

`snapshot()` returns a versioned ASCII checkpoint of exact floating-point state. Save it with the corresponding terrain and inventory. Recreate the same graph and terrain geometry, then call `restore(text)`. A digest binds the payload to the static dimensions and indexed topology. A mismatch rejects the entire restore. The game controls storage and checkpoint cadence. Drawing callbacks cannot mutate hydraulics.

`capacity.hydraulics.basins`, `links` and `wheels` bound the total live resources across a VM. Allocation is incremental and a patch checks the combined request before changing the graph. Release obsolete handles to permit collection. `vxl resources` describes the allowed ranges.

# Editable terrain · voxel-world 0.1

Select `voxel-world@0.1` and a compatible spatial renderer in the game manifest. The module provides `voxel.world@1` and uses `spatial.mesh@1`, `spatial.view@1` and `spatial.draw@1`. The returned meshes accept ordinary VXL surface bindings. The native grid does not depend on a particular game, hydraulic model or camera. See [the signatures](module.toml), [Luau types](../../docs/luau.d.luau)

## Establish a baseline

Create one authoritative grid per game VM. Give every player and simulation the same grid. Advance edits and publish mesh replacements during preparation or update. Draw all cameras from the same retained scene.

```luau
local V = require("voxel-world")
local w = V.new({
    id = "garden", revision = 1, cell = .25, min_y = -16,
    materials = {
        {density = 1380, tile = 2, side = 2},
        {density = 1710, tile = 2},
    },
})
w:fill(-16,-4,-16, 32,4,32, 2)
w:fill(-16,0,-16, 32,1,32, 1)
w:seal()
-- Load a saved delta here, before edits or rendering.
local changed, netCubicMetres = w:edit({{0,0,0,0}, {1,0,0,1,3}})
```

Cell addresses are signed integers in X,Y,Z order with +Y up. Address `i` covers `[i*cell,(i+1)*cell)` metres. Floor division applies at negative coordinates. X and Z range from −4,194,304 to 4,194,303 and Y from −32,768 to 32,767. The default spacing is 0.25 m, configurable from 0.01 to 4 m. Use stable integer addresses in persistent systems. Each 32³ chunk contains eight 16³ rebuild sections. Empty chunks are absent. A section is a single uniform value or an immutable 8 KiB array of 4,096 16-bit cells. Mesh positions are section local.

Material 0 is air. Define 1–255 material slots by array order. Each slot has a density in kg/m³ (default 1000), a texture repeat length in metres (`tile`, default 2), and an optional `side` material ID for vertical faces and undersides. The owning material determines mass. Its side override only selects a surface. For physical cost multiply `w:shape(s).volume * cell^3` by `w:material(m).density`.

- `heightmap(x,z,nx,nz,data)` is a pre-seal bulk write. Supply a Luau buffer, X varying fastest, with a signed little-endian i16 exclusive top, u8 surface material, u8 lower material and optionally u8 surface shape per column. All records in one call use the same stride. Columns write from `min_y` through `top-1`. A zero-height column writes nothing. Use `fill` with air to carve. Tile large generators across preparation calls. Limits are 4096 cells on an axis, 1,048,576 columns and 16,777,216 cell writes per call.
- `fill(x,y,z,nx,ny,nz,material,shape?)` writes a positive extent of at most 1,048,576 cells. `edit({{x,y,z,material,shape?}, ...})` accepts up to 65,536 rows. The last row for a cell wins. Both return changed cell count and signed volume change in m³. Validate inventory and support in the game, submit one atomic batch, then consume materials on success.
- `seal()` fixes the baseline once and marks occupied sections for preparation. Further edits track only differences from this baseline. `get(x,y,z)` returns the material and shape, both zero for air.

## Shapes, contact and water

All shapes use the same local unit cube intersected with plane inequalities. In the following table `x,y,z` are fractional cell coordinates. Contact uses the area lying exactly on the shared cell boundary.

| ID | Solid | Volume fraction |
|---|---|---|
| 0 | Entire cell | 1 |
| 1, 2 | Lower half, upper half | 1/2 |
| 3, 4 | Below x, below 1−x | 1/2 |
| 5, 6 | Below z, below 1−z | 1/2 |
| 7, 8, 9, 10 | Below the minimum of two ramps with high corner (+X,+Z), (+X,−Z), (−X,+Z), (−X,−Z) | 1/3 |
| 11, 12, 13, 14 | Inside bend with low corner (−X,−Z), (−X,+Z), (+X,−Z), (+X,+Z). The incline reaches the full top on the opposite half of the cell. | 5/6 |

`shape(id)` returns `volume`, `top` and `bottom` fractions. A lower slab has no top contact at y=1. `floor(x,y,z,fx,fz)` returns the upper solid elevation in that cell from 0 to 1, including 0 for air. An upper slab has free space underneath.

Directions 0 through 5 mean +X, −X, +Y, −Y, +Z and −Z. `contact(x,y,z,dir)` reports common solid area. `opening(x,y,z,dir,level?)` integrates common free area through the given fractional waterline, default 1. `free_volume(x,y,z,level)` returns unoccupied volume below that line. Multiply areas by cell² and volumes by cell³. The same clipping rules that hide internal faces provide the contact and aperture tables. For example, opposing linear ramps across Z share ¼ solid and ¼ open area, with no shared opening below half height.

## Query and collide

The following operations use metres, including their results except where a cell is identified. Collision reads the current cell data immediately after a successful edit, independently of worker completion. It creates no physics body per terrain cell.

- `ground(x,z,ceiling?)` returns the highest solid surface at or below the elevation and its material, or `nil,0`. It samples the exact slope at the query point.
- `ray(x,y,z,dx,dy,dz,length)` traverses up to 65,536 cell lengths and intersects each convex solid. Direction is normalized. A hit provides position, unit normal, distance, material, shape and integer coordinates `cx,cy,cz`. A miss returns nil.
- `move(x,y,z,dx,dy,dz,radius,height,step)` moves a feet-centred upright box by a displacement and returns X,Y,Z plus grounded status. Radius is the horizontal half-width. Step is maximum ascent during a horizontal substep. Limits are 8 cells for radius and step, 32 for height and displacement per axis. Substeps are at most a quarter-cell per axis. The mover checks solid extrema over its footprint and roof clearance. Supply gravity and player input in game update. Start outside solids and check character overlap before placing a block. Conventional object collision and dynamic rigid bodies remain independent.

## Prepare and publish

Call `local updates, pending = w:pump(maximum, wait)`. The default is four completions without waiting, with an upper bound of 512. Passing zero dispatches jobs. Waiting can be useful during preparation. Poll without waiting during play. Pending includes in-flight sections and any results discarded because newer edits superseded them.

Each update carries a stable section `id`, `revision`, metre origin `x,y,z` and `parts`. Replace **all** retained handles for that ID with the new parts. An empty list clears the section. Each part has a material slot and an immutable spatial mesh. Apply a repeating surface, position it once at the supplied origin and reuse the instance across views. UVs use world phase and scale across section boundaries and merged rectangles. Ramp caps project onto XZ. Vertical faces use the horizontal tangent axis and negative Y.

Workers own immutable snapshots of the section and six axial neighbours. Boundary edits invalidate only the affected axial neighbours. Whole exposed faces merge by orientation, slice and material. Slopes and clipped fragments preserve their geometric boundaries. Uniform solids only visit their six outer planes. Outputs are checked against the latest affected revision before publication. Large edits can become visible across several updates. Publication is atomic per section. Only the compact voxel data drives collision while a visual refresh is pending.

### Optional visual batching

Group section parts by material and a nearby shared origin. Call `V.batch({{mesh=part.mesh, x=section.x-ox, y=section.y-oy, z=section.z-oz}, ...})` during preparation or update. The result is an array of immutable spatial mesh handles. Bind the shared finish to each result and draw at `(ox,oy,oz)`. Offsets are metres. Translation preserves normals and the original world-aligned texture coordinates. Empty input produces an empty array. Inputs must be immutable voxel meshes from this VM. A call accepts up to 65,536 parts and splits at complete input boundaries before either 65,536 vertices or 196,608 indices would be exceeded.

Keep the original handles for edit updates. Rebuild only the groups touching replaced sections. The CPU mesh budget must accommodate original, previous and new handles during replacement. Larger batches reduce draw calls at the cost of coarser visibility selection and more geometry to replace per edit. Collision and save data always use the grid. Grid statistics continue to count section geometry.

## Save and reopen

Call `w:save()` and store the resulting UTF-8 string in the same game checkpoint as inventory, players and water. Restore into a newly generated and sealed grid using `w:load(payload)`, which returns the number of changed cells. It rejects incompatible headers, damaged data, invalid runs, excess edits and loading over existing changes. Restoring a cell to its original state removes its delta.

The format stores `VX01`, a SHA-256 identity over ID, generator revision, spacing, minimum Y and material definitions, ordered section keys, runs of changed cells, then SHA-256 over the record. Hex encoding keeps binary data safe in the text save slot. Update the revision whenever generator behaviour changes. The identity relies on the caller's revision and does not hash the generated cells. The string uses 136 bytes plus 28 per changed section and 12 per same-value contiguous run. Budget `capacity.persistence.save_kib` for the complete checkpoint. The runtime's change count and encoded save size are separate constraints.

For repeatable disk tests, use the same explicit `vxl replay GAME INPUT --checkpoint-dir DIR` directory for two runs. The game must write its own save. Replay defaults to an isolated in-memory slot. This option scopes the normal game save slot to DIR and leaves world-stream journals session-local. The ordinary player save folder is rejected.

## Capacity and counters

| Capacity under `[capacity.voxel]` | Default | Range | Accounting |
|---|---|---|---|
| `storage_mib` | 256 | 1–4096 | Live sections, chunk index, dirty and published section records, edit staging and growth |
| `jobs` | 64 | 1–512 | Outstanding section snapshots, 64 KiB host allowance each |
| `workers` | 4 | 1–32 | Bounded by jobs and available parallelism, 18 MiB allowance per configured worker up to the job limit |
| `changes` | 500000 | 1–16000000 | Distinct cells differing from baseline, 128 bytes host allowance each |

The resolver budgets these terms separately when the capability is selected. The limits do not immediately allocate the requested memory. Worker threads start with the first dispatch. A bounded completion queue limits temporary geometry. CPU and GPU mesh residency use the render capacities. Keep room for old and replacement mesh handles during publication.

`stats()` provides resident chunks and occupied sections, uniform sections, storage bytes, estimated change bytes, worker and snapshot planning allowance (`reserve_bytes`), changes, revision, pending, dirty, inflight, completed and stale jobs. `visible_sections` counts published sections containing geometry, independently of camera visibility. Triangles, vertices and quads count current published geometry. `exposed_faces` counts exposed source faces before merging. Worker and publication milliseconds are cumulative with per-section peaks. Worker times can overlap and exclude queue delay, GPU upload and scene integration.

## Rolling geographical grids

VXL accepts a read-only grid from `survey:terrain(options)` when `world-geography@0.1` is selected. See [terrain paging](../../docs/PAGING.md) for an integration example and limits. Editable grids created by `V.new` keep the established resident section model.

On a survey grid, use `focus(x,z,radius)` in metres, then call `pump` to receive additions and removals. Each page carries `px`, `pz` and `removed` alongside the usual mesh update fields. Replace all scene entries for its ID, releasing the old handles. Check `resident(x,z)` before using collision or ground samples. Call `close()` to release a survey grid before choosing another generation. The same movement, shape, contact and ray queries work with either storage model. Edits and delta saves apply to grids created with `V.new`.

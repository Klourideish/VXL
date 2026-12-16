# Perforated and recessed profiles

Pin [spatial-construction@0.1](../capabilities/spatial-construction@0.1/README.md). During preparation, describe the material left in an XY section. The native operation triangulates the faces, joins the boundaries along +Z and supplies a table for inspection, editing and retention.

```luau
local C = require("spatial-construction")
local plate = {-2,-1, 2,-1, 2,1, -2,1}
local vent = {-1.65,-.55, -.65,-.55, -.65,.55, -1.65,.55}
local panel = {.15,-.7, 1.8,-.7, 1.8,.7, .15,.7}
local opening = C.inset({panel}, .08)[1]
local d = C.extrude({
    contours = {plate, vent},
    pockets = {{contour=opening, depth=.12}},
    z0 = -.15, z1 = .15, bevel = .04, segments = 3,
    color = "#33566D",
    colors = {rim="#E8BF73", floor="#1D3344", reveal="#223C50"},
})
local report = C.inspect(d, {solid=true, check_uv=true, intersections=true})
if not report.ok then
    local issue = report.issues[1]
    error(if issue then issue.code .. " in " .. issue.region else "Incomplete plate inspection")
end
local mesh = C.mesh(d)
```

## Shape controls

* Each contour is a flat list of XY pairs in local units. Closure is implicit. The first point sets the perimeter UV seam. Supply separate contours for disconnected solids, holes and islands in any order and winding. Crossing a boundary toggles fill. Keep all contours simple and strictly separated.
* `C.inset(contours, width)` moves each edge into the solid by the signed distance. Positive widths shrink outer loops and expand holes. Negative widths expand the solid. The result keeps the input loop order and starting landmarks, winding outer boundaries counterclockwise and holes clockwise. Recompute landmark indices after a winding reversal.
* `z0` and `z1` default to 0 and 1. A pocket removes material from the front at `z1` to a flat floor at `z1-depth`. Its depth must exceed the bevel and stay below the plate thickness. Each pocket must fit inside material and have an uninterrupted floor. Use a through contour for a drilled opening.
* `bevel` defaults to 0. Choose a width below half the thickness with room for the offset on both sides of each gap. It rounds both ends of through walls and the opening of each recess. The floor joint stays sharp. `segments=1` gives a straight 45° chamfer. Values from 2 to 16 sample a quarter-circle in cross section. Plan-view corners remain mitered. Sample rounded XY corners in the input contour when needed.
* `smooth_angle` defaults to 0. Adjacent wall and rim edges with a direction change up to this angle in radians share shading across the corner. For example, .5 smooths a regular 16-sided opening while preserving 90° corners. The maximum is π/2.
* `color` defaults to white. `colors` can override each of `front`, `back`, `wall` (outer sides), `reveal` (inside openings), `rim` and `floor`. Supply `#RRGGBB` or `#RRGGBBAA`.

## Data and inspection

The returned `p`, `i`, `c`, `uv` and `normals` follow spatial-builder arrays. Indices start at one. UVs on caps and floors are XY, so the back reads mirrored when viewed from behind. Along the sides, U is cumulative length on the unshifted perimeter and V follows the wall and bevel chords from the lowest station. Multiply both coordinates by `uv_scale` (default 1). Charts can overlap. Use them for repeatable mapped materials or assign your own atlas before `C.mesh`. Recover explicit retained coordinates with `C.mapping(mesh)`.

`regions` names contiguous runs of triangles with one-based `first` and `count`. Names can repeat. Side, rim and floor runs also carry `contour`, counting through loops first and then pockets. Identify a particular reveal by matching both fields. Each render vertex has a `topology` ID shared with corresponding copies across chart, paint and normal splits. Apply the same intended movement to those copies when adding deformation. Keep the table for region and logical-topology checks before retention. Mesh handles alone do not carry these recipe labels.

## Limits and provenance

Keep the combined input within 64 loops and 960 vertices. Use finite local coordinates within ±1,000,000. The construction checks crossing or touching edges, reversals, changed nesting, collapsed offsets and miters longer than eight widths. It rejects triangles that collapse or turn over at render precision. Reduce the bevel or widen the affected gap when an offset fails. Inspect the resulting solid and check poses again after deformation. The standard spatial limits of 65,536 render vertices and 65,536 triangles apply.

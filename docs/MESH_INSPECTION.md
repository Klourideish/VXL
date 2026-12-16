# Mesh inspection and posed clearance

The native inspector reports derived_levels with estimated local error, vertices and triangles. The measurements and issue lists describe the master. Keep a linked production mesh beside its owner when extracting it. Compare views separately using [the detail controls](FOUNDATION.md).

Use [spatial-construction@0.1](../capabilities/spatial-construction@0.1/) at authoring time. It accepts construction buffers, a retained spatial mesh or a mapped material sheet. Run these checks during preparation or in a headless verification recipe. Save only the findings needed for the check. Rebuilds and per-frame queries can be expensive.

## Check the source and the prepared result

This example checks a small plate with a named lip and an attachment point. Use the same calls with the output of a profile, field or builder.

```luau
local C = require("spatial-construction")
local plate = {
    p = {0,0,0,  2,0,0,  2,1,0,  0,1,0},
    i = {1,2,3, 1,3,4},
    uv = {0,0, 1,0, 1,1, 0,1},
    regions = {{name="face", first=1, count=2}},
    anchors = {hinge=1},
    boundaries = {lip={kind="protected", indices={2,3}}},
}
local r = C.inspect(plate, {check_uv=true, intersections=true})
if not r.ok then
    local e = r.issues[1]
    error(string.format("%s / %s / triangle %d / %s / %g at (%g, %g, %g)",
        r.pose, e.region, e.triangle, e.code, e.value, table.unpack(e.point)))
end
local mesh = C.mesh(plate)
local metadata = {regions=plate.regions, anchors=plate.anchors,
    boundaries=plate.boundaries, check_uv=true}
local retained = C.inspect(mesh, metadata)
assert(retained.ok and retained.boundaries.lip.length == 1)
```

Keep metadata alongside the editable recipe. Retained and prepared geometry stores mapping, positions and animation channels. Supply the matching metadata again on a retained handle when you need logical connectivity or labels. Options override same-named buffer fields. Leave the `uv` override out when verifying the actual retained mapping.

For a standalone cooked mesh, run from the repository or distribution root.

```powershell
.\vxl.exe baker prepared-bots --project games/bento-brawl
$file = Get-ChildItem prepared-bots -Recurse -Filter 'mesh-*.vxc' | Select-Object -First 1
$report = .\vxl.exe inspect-mesh $file.FullName | ConvertFrom-Json
$report | Select-Object vertices, triangles, retained_bytes, components, boundary_edges
$report.issues
```

Use `.\vxl.exe` in the distribution. The command checks the cooked envelope, length, payload digest, standard mesh filename key and native decoder limits. It reads the bind pose without loading a game or drawing a frame. It has no recipe metadata. Render splits can appear as open edges. Inspect the JSON `ok` field for geometry findings. A malformed product raises a command error. Use [prepared validation](PREPARED_ASSETS.md) on the project to check input freshness.

## Interpret an audit

* `p` holds flat XYZ triples. `i` contains one-based render indices in triples and can be omitted for triangle soup. Optional colors, normals, skin weights, joints and corrections use the spatial mesh format. Invalid channel sizes, out-of-range indices and nonfinite inputs raise errors.
* `topology` assigns one positive integer per render vertex. Repeat an ID across an intentional UV, normal or material split to test that seam as one logical vertex. Without IDs, each render vertex is distinct. Coincident positions alone never connect components. `seam_gaps` counts referenced copies farther than the tolerance from their first referenced representative. `max_seam_gap` measures the largest such separation.
* `regions` use one-based triangle ranges. Later overlapping ranges win. Repeated names aggregate in the output counts. `anchors` map names to one-based render vertices and return sampled XYZ triples. Each named boundary gives `kind`, `vertices`, `length`, `start` and `end` for its supplied polyline. Repeat the first index to include a closing segment. Labels have 1–128 bytes. Each metadata group accepts up to 4,096 entries.
* `vertices` counts all render vertices. `logical_vertices` counts referenced logical IDs. `components` uses edge connectivity. `euler` equals referenced logical vertices minus undirected edges plus triangles. A disconnected vertex fan can be nonmanifold even if all edge counts look normal. `retained_bytes` is the native vertex and index payload size. It excludes the file envelope, allocator overhead, renderer resources and materials.
* `ok` requires a completed check with no duplicate logical triangles, degenerate triangles, inconsistent edge winding, nonmanifold edges or vertices, seam gaps, quantization collapses, pose flips or requested intersection findings. `issues` gives up to 24 witnesses, including a one-based triangle, region, position, measured value and sometimes a second triangle in `other`. Aggregate counts cover the whole sample unless `verified` is false.
* Open surfaces are allowed by default. Set `solid=true` to require closed edges and appreciable signed volume. Interpret the sign only for consistently oriented closed shells. Inward winding gives negative volume. A shell with reversed global winding can pass. Check the expected sign separately where it matters.
* `check_uv=true` requires explicit UVs and nonzero UV triangle area. `uv_mirrored` counts negative determinants, which can be intentional. This check does not measure atlas overlap or distortion.
* The default absolute `tolerance` is 10⁻⁹ times the sample bounding-box diagonal. Override it in scene units for very small features. Triangles at or below that altitude, or with repeated logical vertices, count as degenerate. Raw buffers also report `quantized_collapses` when a nonzero triangle vanishes on conversion to the renderer's f32 positions. The audit never welds or deletes vertices. A coincident edge with different joints, weights or corrections contributes to `motion_splits`. Inspect the intended poses before deciding how to treat it.
* Enable `intersections=true` for non-neighbour self-contact within tolerance. Pairs sharing any logical vertex are skipped. Adjacent folds, connected coplanar overlaps and intersections between sampled poses need separate checks.

## Compare parts in motion

```luau
local raised = {pose="raised", model={z=0.25}, regions=plate.regions}
local d = C.clearance(mesh, mesh, {
    a={pose="fixed", regions=plate.regions}, b=raised, gap=0.3,
})
assert(d.verified and d.kind == "near" and d.distance == 0.25)
assert(not d.ok and d.region_b == "face")
```

For an articulated part pass the draw `model`, `morph` and either `palette` or `dual_palette` in the pose options. Use these fields directly with `inspect` or under `a` and `b` for `clearance`. Include labels via `pose`. Missing palettes sample the bind pose. With a supplied palette every weighted joint must be covered. Check both extremes and important in-between poses. Matrix skinning adds correction after the blend. Dual quaternion skinning rotates the corrected point. Calculations use f64 over validated render data. Small GPU rounding differences are possible. A `pose_flip` flags a negative dot product between the sampled face normal and the summed transformed rest area normals. This is a local orientation heuristic for deformation review.

The distance report gives surface `distance`, closest `point_a` and `point_b`, corresponding triangle numbers, regions and pose labels. The default tolerance uses the larger sample diagonal.

| Kind | Interpretation |
| --- | --- |
| `clear` | Separated surfaces meet the requested minimum gap. |
| `near` | Positive separation exceeds tolerance yet falls below the gap. |
| `contact` | Surface distance is within tolerance, including coplanar contact. The gap test still applies. |
| `intersection` | A triangle edge crosses the strict interior of the other triangle. |
| `contained` | With `solid=true`, a separated component lies inside the other solid. Distance remains the positive surface gap. |
| `unverified` | Work budget exhausted or a requested solid failed its audit. Check `reason`. |

`ok` accepts clear separation and contact that meets `gap` (default zero). Use a positive gap to reject exact contact. When the distinction matters, require `kind == "clear"` explicitly. A contact witness alone cannot exclude interior overlap. Solid containment assumes valid consistently oriented, non-self-intersecting shells. Inspect each shell first. These discrete diagnostics do not compute penetration depth or continuous collision.

Both intersection modes build a median-split bounding-box tree for the sampled positions. The default `budget` is 250,000 leaf triangle pairs, adjustable from 1 to 2,000,000. Containment consumes additional work from the same allowance per triangle tested. `pairs` reports leaf pairs visited. A partial distance is an upper bound. A partial self-contact count is a lower bound. Both return `verified=false` and `ok=false` on budget exhaustion. The ordinary callback deadline still applies.

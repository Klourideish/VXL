# Spatial construction 0.1

Pin `spatial-construction@0.1` in a runtime 0.4 project. Require `spatial-construction` during preparation. Pair with [spatial-surface](../spatial-surface@0.1/README.md) for Luau geometry or work directly with indexed arrays.
| Task | Operation |
| --- | --- |
| Cut holes, inset an outline or recess a dial | [extrude and inset](../../docs/PROFILES.md) |
| Check closure, winding, UVs, collapsed faces, poses, gaps or intersections | [inspect and clearance](../../docs/MESH_INSPECTION.md) |
| Build softly blended shapes | `field` below |
| Retain or recover explicit coordinates | `mesh` and `mapping` below |

## Field extraction

```luau
local C = require("spatial-construction")
local body = C.field{
    lobes={{0,0,0,1,1,1},{0,.8,0,.6,.8,.6}},
    step=.12, blend=.25, color="#1C968A",
}
local report = C.inspect(body,{solid=true,intersections=true})
assert(report.verified and report.ok)
local mesh = C.mesh(body)
```

Each lobe gives x, y, z, rx, ry and rz. Bounds grow automatically. The algebraic field is the norm of the scaled offset minus one, times the smallest radius. A polynomial smooth minimum combines lobes in order. This approximates distance on anisotropic ellipsoids. Reserve clearance using the extracted surface. Step is a local grid spacing, default 0.05. Blend defaults to the step. Both must be positive and every radius must be at least one step. Refinement roughly multiplies grid work by eight per halving of the step.

One vertex averages the sign-changing edge crossings in a cell. Central differences give smooth normals. Each crossing joins its four incident cells along the shorter diagonal. Disconnected corner sets, domain clipping, float conversion inversions and budget failures stop construction. Narrow features and unresolved cavities can be missed, even if the result is closed. Inspect at two resolutions and under motion. Limits are 32 lobes, 256 samples per axis, 1.2 million grid points, 8 million grid point and lobe combinations, and the renderer's mesh limits. Use `samples` for profiling. The field returns a single named region, vertex colours and normals. Add your own UV chart or use procedural colouring.

## Retain geometry

`C.mesh(data)` accepts flat positions `p`, one-based triangles `i`, vertex colours `c`, optional pairs `uv`, `normals`, `joints`, `weights` and `correction`. Smoothing defaults on when normals are absent. For authored split seams call `builder:shade()` first. The existing spatial mesh validates the array sizes, finite range, indices, skin and CPU budget. Inspect topology separately. Mapping is stored on the mesh before [preparation](../../docs/PREPARED_ASSETS.md). `C.mapping(mesh)` returns explicit pairs in render order and rejects an unmapped mesh. Bind a material without overriding these coordinates. A replacement geometry needs its own mapping.

Regions, topology IDs, protected indices and landmarks belong to the editable recipe. Pass metadata back to the inspector on a prepared hit where logical connectivity matters. Never infer a weld from equal positions. Use the same pose inputs for diagnosis and drawing. Use `vxl inspect-mesh FILE.vxc` to inspect standalone prepared buffers. The CLI cannot infer semantic seams or validate source freshness.

All operations are independent VXL implementations.

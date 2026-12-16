# Retained articulated assemblies

Pin `spatial-assembly@0.1` alongside a provider of `spatial.mesh@1`, `spatial.view@1`, `spatial.draw@1` and `spatial.quality@1`. The provider exports `spatial.assembly@1` on game API 0.4. A template shares mesh revisions, hierarchy, material defaults and draw order. Each actor holds its own root transform, local node transforms, appearance and skin state.

```luau
local Assemblies = require("spatial-assembly")
local Spatial = require("spatial-render")

-- All geometry handles are ordinary spatial meshes or surface sheets.
local template = Assemblies.new({
    nodes = {{}, {parent=1, model={y=.4}}},
    materials = {{light=.9, roughness=.7}, {light=.85, emissive=.3}},
    parts = {
        {node=1, material=1, geometry=chassisMesh, skin=1},
        {node=2, material=2, geometry=lampMesh},
    },
})
local actor = template:instance()
actor:prepare({z=2}, {[2]={y=.4, yaw=.2}}, {[1]=palette}, {[2]={color="#BFE6CC"}})

-- Prepare once per changed pose before submitting any of its camera views.
-- Draw captures the current packet values in the destination view.
Spatial.view(0, 0, width, height, camera, function()
    actor:draw()
end)
```

`new(definition)` takes a dense array for each of `nodes`, `materials` and `parts`. Indices are one-based. A node can name an earlier parent and can supply a bind-local `model`. Root nodes inherit the actor placement. A missing bind defaults to identity. Parts retain the exact supplied mesh or sheet revision. Build a new template to adopt edited geometry. Each part names one node and material. Weighted meshes also name a skin slot. Different nodes may share a mesh, skin or material.

`template:instance(measure?)` creates independent state. `actor:prepare(root?, locals?, skins?, materials?)` snapshots the current pose. Omit any argument to preserve that previously committed channel. Maps can be sparse. A supplied local transform replaces the entire bind or previous local. Root/local transforms accept the spatial TRS table or a 16-value affine column-major matrix. Changing a node recomputes its descendants. The first preparation needs a palette for every used skin slot. Each palette is a native dual-quaternion palette or a table of 1–128 affine matrices with sufficient rows for the mesh weights. For an invalid pose, the preceding committed pose stays usable.

A supplied material slot uses the immutable template style as its base. Color is a multiplicative RGBA tint. `light`, `emissive`, `roughness`, `specular`, `transparent`, `morph` and `visible` accept the ordinary spatial ranges or booleans. Send an empty table for a slot to return to its template defaults. Optical shutters, moving meshes and alpha-blended layers keep their authored submission order before the renderer's existing per-camera pass ordering.

`actor:draw()` requires an active spatial view. It returns the number of visible parts copied into that view. Each view retains that snapshot even if the actor subsequently changes. GPU shading, skinning, clipping, opaque depth and alpha sorting run normally for each camera. Hosts decide which actors to submit, and can use their own spatial index. A rigid scene index remains appropriate for large groups of motionless objects.

`actor:stats()` returns node, total-part and visible-part counts, plus cumulative `prepares`, `nodes_resolved`, `draws`, `parts_submitted`, `material_updates` and `palette_updates`. With `template:instance(true)`, `prepare_cpu_ns` and `submit_cpu_ns` accumulate CPU wall-clock time inside those native methods. They are included in the caller's script callback timing. They exclude Luau pose evaluation, later renderer work and GPU execution. Both timers are zero for an uninstrumented actor.

A template accepts up to 512 nodes, 256 materials, 2,048 parts and 64 skin slots. Each VM can retain 131,072 charged entries across definitions, instances and palette rows. Ordinary garbage collection releases these reservations. View instance, mesh memory and frame palette limits apply equally to direct and assembly submissions. Pose validation and view capacity checks happen before their respective commits.

`material_updates` counts effective changes to normalized rows.
Submitting an identical colour or morph again leaves the cached row intact.
A changed tint alone keeps the visible list. Omitted slots keep their prior values.

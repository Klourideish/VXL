# Collision 0.1

Use `collision` to pick objects, measure separation, monitor sensors or find the first impact during motion. You supply poses and decide what happens. The world has no gravity, integrator, impulses or automatic separation.

Declare `collision@0.1` on runtime `0.4` and load the family name. Keep the native world in a local variable. Use the same length units for shapes, poses and queries.

```luau
local collision = require("collision")
local world = collision.world(2)
local prize = world:add({
    x=320, y=180, metadata="bell", parts={
        {shape="box", w=48, h=28},
        {shape="circle", y=20, radius=7, metadata="clapper", sensor=true},
    },
})
world:set_pose(prize, 340, 180, .12)
local hits = world:point({x=340, y=180})
assert(hits[1].id == prize and hits[1].part == 1)

-- This probe crosses the whole prop in one interval.
local first = world:cast({shape="circle", x=100, y=180, radius=3},
    {x=600}, {first=true})[1]
if first then
    print(first.metadata, first.toi, first.x, first.y, first.nx, first.ny)
end
```

## Register and move

`collision.world(2)` and `collision.world(3)` have matching methods. Each `add(options)` returns a stable, world-local integer. Call `remove(id)` to unregister it. IDs are never recycled. Give an object one shape or a dense `parts` array of 1–24 shapes with local offsets and rotations. Parts move together. A world holds up to 16,384 parts.

| Shape | Dimensions | Fields |
| --- | --- | --- |
| `circle` | 2 | `radius` |
| `ball` or `sphere` | 3 | `radius` |
| `capsule` | 2 or 3 | `radius`, `half_height` from centre to either cap centre along local Y |
| `box` | 2 or 3 | Full `w`, `h`, and in 3D `d`. Rotate the pose for an oriented box. |
| `convex` | 2 or 3 | `vertices` as flat XY pairs or XYZ triples. Computes a nondegenerate hull of up to 128 points. |
| `polygon` | 2 | One ordered contour in flat `vertices`, 3–128 points. Uses the physics even-odd tessellator for concave outlines. |
| `mesh` | 3 | Static scenery surface. Flat XYZ `vertices` and flat **one-based** triangle `indices`. Up to 65,536 points and 131,072 triangles. Supply clean, nondegenerate triangles. |

Primitive extents use the physics range of 0.001–10,000. Mesh triangles are surfaces. For solid interiors, point containment, or repeatedly moving objects, prefer simple convex parts. A mesh can be repositioned as a whole. Changing topology or scale requires a new registration.

- Named poses have `x,y,angle` in 2D and `x,y,z,yaw,pitch,roll` in 3D. Angles are radians. Missing fields default to zero. VXL spatial rotation order applies.
- `set_pose(id,x,y,angle?)` and `set_pose(id,x,y,z,qx?,qy?,qz?,qw?)` accept physics output directly. Omitted rotation means identity. Supply all four quaternion components together.
- `set_transform(id,pose)` accepts named poses. A 3D pose can also be a rigid column-major 16-number world matrix from a spatial assembly or character anchor. Scale, reflection and shear are rejected.
- `set_transforms({[id]=pose,...})` checks all entries before applying a batch. Reuse the table between ticks. Unchanged poses skip bounds updates. Leaving a pose alone makes its collider stationary.

Each part inherits the object's `metadata`, `sensor`, `layer` and `mask` unless it overrides them. Metadata is retained by reference. Use an application ID or small record and avoid references back to the native world. An active pair retains both identities through its exit event. Sensors are a gameplay label. All interactions are detection only.

## Query the current poses

Each call returns a fresh array, empty on a miss. One result represents one matching registered part. The optional final filter accepts `first=true` to return at most one, `exclude=id` to skip an object and `sensors=false` to skip triggers. Vectors use named components. Omitted axes are zero.

| Call | Ordering and information |
| --- | --- |
| `point(position, filter?)` | Containing parts in ID and part order. Returns the supplied position. |
| `ray(origin, direction, maxDistance, filter?)` | Nearest surface first. Normalizes direction. An origin inside a solid gives distance zero and may have no useful normal. |
| `overlap(shape, filter?)` | Touching or penetrating parts in ID and part order. Reports one representative contact per part. |
| `near(shape, maxGap, filter?)` | Increasing surface separation within the supplied distance. Overlaps have zero separation. |
| `cast(shape, displacement, filter?)` | First impact per part in increasing time order. The query shape translates from its supplied pose. Registered targets stay at their current poses. |

Query shapes are single shape descriptions including a pose. All hits identify `id,part,metadata,sensor`. Parts count from one. Equal ranks use ID then part. World coordinates are `x,y,z`. Where defined, `nx,ny,nz` point outward from the registered part, `distance` is ray travel or separation, and `depth` is nonnegative penetration. Z fields are absent in 2D. Contacts are representative points on the registered shape. A cast's `toi` is a fraction from zero to one. Multiply by the interval for elapsed seconds.

Layers follow physics conventions. `layer` is 1–32, default 1. `mask` is a 32-bit set, default all. Layer 3 corresponds to bit value 4. For pair events each mask must admit the other layer. Queries take these fields on the **filter**, independently of probe geometry. With no query layer, any layer accepted by the target suffices. A zero mask opts out of all interactions.

## Sample pairs and continuous motion

```luau
local world = require("collision").world(3)
local arm = world:add({roll=-1, parts={
    {shape="box", x=1.5, w=3, h=.1, d=.1, metadata="arm"},
}})
world:add({shape="sphere", x=2, radius=.15, sensor=true})
world:set_transform(arm, {roll=1})
local changes, impacts = world:events(1/60, true)
-- Clear at both endpoints. The rotating part passes through the sensor.
assert(#changes == 0 and #impacts == 1)
local hit = impacts[1]
print(hit.a.metadata, hit.toi, hit.x, hit.y, hit.vy)
```

Call `events(dt, sweep?)` once per observed interval. It commits the current poses as the next start. The initial start is the registration pose. Multiple writes in the interval contribute only the final pose. Queries do not advance this history.

1. The first array reports discrete `kind="enter"`, `"persist"` and `"exit"` at the current endpoint. Removal generates exit on the next sample. A transient crossing can leave this array empty.
2. Pass `true` for a second array of continuous `"impact"` results, sorted by earliest `toi`, for pairs with movement. Otherwise the second array is empty. A moving pair already touching at the start can report zero. Handle duplicates deliberately if consuming both arrays.

Each event includes `a` and `b` identities, ordered by object ID, and `sensor` if either part is a trigger. Parts of one registration never interact with each other. Exits carry identities only. Other contacts use the point and outward normal on **b**. Relative velocity `vx,vy,vz` estimates **a minus b** at that point, including rotation, in units per second using the supplied positive `dt`.

### Motion limits

A swept bounds tree accounts for both moving objects and rotating offsets. Translation uses Parry's relative linear shape cast. Angular motion uses its nonlinear rigid-motion cast around each registration's origin, broken into arcs of at most 15 degrees. The assumed path is linear pivot travel and constant shortest-arc rotation. A child offset follows that arc.

This is a numerical first-impact estimate. Very thin, grazing, rapidly changing or composite contacts can be missed or approximate. `status` exposes Parry's `Converged`, `PenetratingOrWithinTargetDist`, `OutOfIterations` or `Failed` on a returned cast. Treat the last two as estimates. Unsupported shape pairs reported by the dispatcher raise a Luau error. Prefer convex moving volumes against simple or static geometry. Subdivide input at meaningful animation samples, especially near half-turns, direction changes and multiple revolutions. Endpoints cannot encode a full turn. For teleports, reset the registration or sample the discontinuity with sweeps off. No solver advances or constrains the first-impact poses.

## Connect to existing providers

- [Physics](../physics@0.3/README.md) and [physics-3d](../physics-3d@0.3/README.md) own dynamic response, joints and impulses. Keep a solver body ID as metadata. After stepping, call `queries:set_pose(proxy, sim:pose(body))`. Apply any chosen response in the solver, for example `sim:impulse_at(body, ix, iy, hit.x, hit.y)` in 2D. Existing solver contacts and ray casting remain available.
- [Character pose](../character-pose@0.1/README.md) can return world-space rigid anchors. Compose the assembly root in the graph, then send `Pose.prepare(jobs)[1].tip` to `world:set_transform(tipId, anchor)`. Register independently animated joints separately with a shared actor ID in metadata. Use local parts to offset each joint's volumes. Query fixed-tick poses and interpolate the visual pose for drawing.
- [Spatial scenes](../spatial-scene@0.5/README.md) retain render bounds and detail levels. Supply the same world transform to a collision proxy independently of visual LOD, visibility and decorative deformation. For 2D artwork, [geometry](../geometry@0.1/README.md) can prepare outlines. Simple proxies are often sufficient.

The implementation shares Rapier's Parry shapes, geometry readers and layer conventions. It refits native bounding-volume trees lazily and builds the swept index only on request. Geometry persists across pose changes. One-off query descriptions are constructed per call, so register complex moving volumes once and use pair events for repeated interactions. Reuse pose batches and filter crowded scenes early. For broad candidate lists alone, [spatial](../spatial@0.2/README.md) provides a lightweight grid.

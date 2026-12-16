# Physics 3D 0.3

## Batched scene queries

Use this when many rays need the same world snapshot. Fill two reusable Luau buffers with zero-based byte offsets. Each input uses 28 bytes for seven f32 values in order, origin xyz, direction xyz and maximum distance in world units. Directions are normalised. Exclude one body id for the entire scan if needed. Sensors are skipped. The return value counts hits. Each 32-byte output starts with a u32 body id, followed by f32 distance, position xyz and normal xyz. A miss clears all 32 bytes. An invalid ray or insufficient space rejects the entire call before results change. The input and output can overlap. At most 8192 rays per call. Stop changing the world until the batch is complete.

```luau
local rays, hits = buffer.create(28 * 256), buffer.create(32 * 256)
for i=0,255 do
    local p=28*i
    buffer.writef32(rays,p,(i%16)*.25)
    buffer.writef32(rays,p+4,4)
    buffer.writef32(rays,p+8,math.floor(i/16)*.25)
    buffer.writef32(rays,p+16,-1)
    buffer.writef32(rays,p+24,8)
end
-- In update, after stepping the world
local count=world:scan(rays,hits,256)
local first=buffer.readu32(hits,0)
```

Use raycast for an occasional reading. Match scalar origins and directions at f32 precision for reproducible comparisons.

Select runtime `0.4` and pin `physics-3d@0.3` for authored collision. `World:add` accepts a `parts` array of 1–24 independent colliders with body-local position and Euler rotation. Each part accepts its own material, sensor flag and collision filter.

```luau
local physics = require("physics-3d")
local world = physics.world(0,-18,0)
local pad = world:add({mode="fixed", x=2, parts={
    {shape="box", w=2, h=.35, d=2, friction=.9},
    {shape="box", y=.45, w=2, h=.55, d=2, sensor=true, layer=2, mask=1},
}})
local token = world:add({mode="dynamic", y=3, mass=2.5, parts={
    {shape="convex", vertices={0,1,0, -.5,0,-.5, .5,0,-.5, 0,0,.5}, layer=1, mask=3},
}})
```

`box` uses full `w`, `h`, `d`. `ball` uses `radius`. `capsule` uses `radius` and `half_height`, measured from the centre to the centre of an end cap. `convex` computes a hull from 4–128 flat XYZ triples. Degenerate hulls and other shapes are errors. Compose a solid from multiple parts to preserve concavities.

`yaw`, `pitch` and `roll` use radians and the same axis order as VXL spatial transforms. `layer` selects 1–32, with layer 1 corresponding to bit value 1. `mask` is an unsigned set of allowed layers. Both parts must accept the other's layer to interact. Authored mass is distributed by volume across solid parts, or across all parts for a sensor-only body.

`contacts`, `touching` and `contact_impulse` report logical body pairs across all parts. Active solid and sensor contacts for the same bodies yield separate entries. Call `set_sensor` to toggle all parts of an authored body together.

## Body and joint controls

For a changing load such as liquid, `world:set_payload(id, kg, {x=0, y=-.1, z=0, w=.5, h=.2, d=.5})` replaces one additional mass without changing collision shapes or held grips. Coordinates give its local centre. Full dimensions describe the inertia of a uniform box. All six values default to zero, giving a point mass at the origin. Pass zero kilograms to unload. This takes effect immediately and preserves velocities. The caller owns any impulse from incoming or escaping material. In `body_properties`, `total_mass` includes all parts and payload, and `com_x/y/z` report the combined centre. The older `mass`, inertia and friction fields still describe the first collider.

Worlds default to gravity `(0, -9.81, 0)` and use the project clock unless an explicit step is supplied. Use `pose` for position and quaternion, `set_target` for position-based kinematics and `raycast` for spatial selection. A single collider can be declared directly on a body. On a single collider, `com_x`, `com_y`, `com_z` shift the centre of mass without moving the shape.

`pin`, `hinge` and `slider` take body-local anchors. Hinge and slider axes must be nonzero, with optional `min` and `max` limits. Hinge limits are in radians and slider limits in world units. Read anchors with `joint_points` and remove joints with `remove_joint`. `statistics` reports transient solver and controller diagnostics. [Physical characters](../physical-character@0.2/README.md)

### Reusing a contact list

The default `world:contacts()` returns an independent snapshot. For immediate consumers,
allocate `local rows = {}` once and call `world:contacts(rows)` after each step.
Use the returned array. Its order, combined impulses and sensor flags are unchanged.
Keep the scratch array private and unmodified. Each call overwrites rows and trims
the tail. Copy values before retaining them beyond the next call. Older runtimes
may ignore the argument and return a fresh array.

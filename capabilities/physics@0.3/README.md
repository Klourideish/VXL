# Physics 2D 0.3

Select runtime `0.4` and pin `physics@0.3` for per-part layers, sensors and filled polygons. `World:add` accepts one body with 1–24 independently filtered parts. Each part has a `shape`, body-local `x`, `y`, `angle`, and optional `sensor`, `layer`, `mask`, `friction` and `restitution`.

```luau
local physics = require("physics")
local world = physics.world(0, 600)
local gate = world:add({mode="fixed", x=500, y=370, parts={
    {shape="box", w=16, h=110, layer=1},
    {shape="circle", x=-80, radius=32, sensor=true, layer=2, mask=1},
}})
local player = world:add({mode="dynamic", x=280, y=370, mass=3, parts={
    {shape="polygon", vertices={-28,-12, 11,-12, 11,3, 28,3, 28,20, -28,20},
     layer=1, mask=3},
}})
```

`box` uses full `w` and `h`. `circle` uses `radius`. A `convex` part computes a hull over the supplied XY points. A `polygon` part tessellates its ordered closed contour using even-odd fill, preserving concavities. Supply 3–128 vertices as a flat array. A degenerate shape is an error.

Layer 1 corresponds to bit value 1, layer 2 to bit value 2, and so on through layer 32. Omitted masks accept all layers. Two parts interact when both masks include the other's layer. An authored mass is distributed by area across solid parts, or across all parts of a sensor-only body.

`world:contacts()` returns the active pairs after stepping as `{a, b, sensor, impulse}`. The IDs identify bodies. Overlapping sensor pairs report zero impulse, while active solid part contacts contribute to the summed normal impulse for the same body pair. `touching` and `contact_impulse` inspect all parts.

## Body and joint controls

Worlds default to gravity `(0, 9.81)` and use the project clock unless an explicit step is supplied. Advance them from the fixed update. Use `set_target` for position-based kinematic poses, `set_velocity` for velocity-based kinematics and `set_force` for a persistent dynamic force. `impulse_at` applies an instantaneous impulse at a world-space point. A single collider can be declared directly on a body with `shape`, `w`, `h`, `radius` or `vertices` as applicable.

Use `pin` or `spring` to join bodies at local anchors. Springs have optional `max_length` and `max_force`. `joint_points` reads the world-space endpoints. Set `contacts=false` to suppress solid collisions between linked bodies. Removing a body removes its attached joints. [Scene snapshots](../physics-scene@0.1/README.md)

### Reusing a contact list

The default `world:contacts()` returns an independent snapshot. For immediate consumers,
allocate `local rows = {}` once and call `world:contacts(rows)` after each step.
Use the returned array. Its order, combined impulses and sensor flags are unchanged.
Keep the scratch array private and unmodified. Each call overwrites rows and trims
the tail. Copy values before retaining them beyond the next call. Older runtimes
may ignore the argument and return a fresh array.

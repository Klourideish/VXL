# Pose snapshot 0.1

Pin `pose-snapshot@0.1`, `spatial-assembly@0.1` and `spatial-render@0.8`. Use [pose-kit](../pose-kit@0.1/README.md) for named requests.

```luau
local Snapshot=require("pose-snapshot")
local q={nodes={2},parts={3},points={{part=3,triangle=1,weights={.2,.3,.5}}}}
local s=Snapshot.read(actor,q)
```

Read after a successful assembly or graph commit. A failed commit leaves the prior generation available. Arrays are dense, one-based and returned in request order. A read copies the root and preparation generation plus at most 512 world node matrices, 64 effective part records and 1,024 XYZ points. A point requires a part index and either a vertex index or a triangle with three finite nonnegative weights summing to one within 0.000001. Optional mesh revision catches stale mappings. Triangles interpolate **after** posing each corner. Hidden parts remain queryable.

The CPU path shares [mesh inspection](../../docs/MESH_INSPECTION.md) mathematics with affine or dual-quaternion skinning, morph correction and the effective packet model. A part record carries model, optional palette or immutable dual_palette, morph, revision, visibility, numeric rgba and lighting parameters. Pass it to inspection with the corresponding geometry. A sparse read never establishes topology, clearance or visibility. Read only the parts you need. Copying a full matrix palette costs up to 128 matrices per part and a dual handle can keep an older palette alive. Retain points for history and release old full poses.

This is a visual snapshot. Resolve any authoritative gameplay samples explicitly during simulation and use the game's collision system.

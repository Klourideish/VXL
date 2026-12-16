# Character pose 0.1

Pin `character-pose@0.1`, `spatial-assembly@0.1` and a compatible renderer such as `spatial-render@0.8` on game API 0.4. The contract is `character.pose@1` and needs `spatial.assembly@1`. The separate placement selector is optional.

Use this when many actors repeat the same numerical formulas. Keep clocks, state, random choices, emotional responses, input and animation selection in Luau. Compile a graph once for a family of actors. Supply a dense numerical row for each distinct pose. Several actors can share the same program and assembly template.

## A hinged part with an attachment

Also pin [pose-kit@0.1](../pose-kit@0.1/README.md) for the supported graph builder. This example expects an assembly whose second node is the hinge, under an identity first node. The root stays at identity, so the attachment is in assembly space.

```luau
local Pose=require("character-pose")
local Kit=require("pose-kit")
local g=Kit.graph(1)
local hinge=g.transform({y=.5,roll=g.inputs[1]})
local tip=g.compose(hinge,g.transform({x=.7}))
local program=g.compile({locals={[2]=hinge},anchors={tip=tip}})
local jobs={{actor=template:instance(),program=program,inputs={0}}}

local function prepare(angle)
    jobs[1].inputs[1]=angle
    local tip=Pose.prepare(jobs)[1].tip
    return tip[13],tip[14],tip[15]
end
-- Call jobs[1].actor:draw() in each spatial view using this pose.
```

The graph builder overloads arithmetic during construction. Use ordinary Luau loops and conditions for fixed topology. Use `g.gt`, `g.ge` and `g.choose` for decisions that depend on a live input. Both branches execute. Keep denominators and square roots valid in both. Use `g.math` for supported functions, including clamp. Supply the world transform to the graph and compose it explicitly when world sockets are needed. An assembly root affects drawing and is never implicitly applied to returned anchors.

Larger graphs can combine finger channels, folding, two-link limb solves, expressions, skinning and contact points.

## Native interface

* `compile{inputs=N,ops=rows,locals=map,palette=rows,anchors=map}` freezes a forward-only graph. The last three fields are optional. Registers 1 through N are inputs. Each instruction appends one value, or 16 consecutive column-major values for a matrix. Operand numbers refer to earlier registers. Only the argument to `{"const", value}` is a literal.
* Scalar operations are unary `neg sin cos sqrt abs`, binary `add sub mul div atan2 min max gt ge` and ternary `select`. Use radians and atan2(y,x). Comparisons return 0 or 1. Select uses zero as false. Scalar expressions and affine `compose` (32 operands, left then right) use doubles. `transform` takes x, y, z, pitch, yaw, roll, sx, sy, sz and uses the existing spatial float transform. Keep the original order of arithmetic when adapting authored rigs.
* Each output row contains 16 references. Locals map node indices to affine matrices. Anchors map names to affine matrices. Palette rows are **rigid** frames in the same space and joint order as the mesh expects. Supply any required bind correction in the graph. The runtime converts rotation and translation to the existing dual-quaternion format for skin slot one. Use locals for scale or shear. For other palette layouts the original assembly interface remains available.
* `prepare(jobs)` takes a dense array of distinct assembly actors. A job contains `actor`, optional assembly `root`, sparse `locals` and `materials`, and optionally `program` with dense `inputs`. Ordinary local edits apply first, graph outputs last. Unspecified assembly fields retain their values. A job without a program stages ordinary rigid edits. Initialise all required skins before drawing. The result is an ordered array of independent anchor maps, available before return. A rejected batch publishes no assembly edits. Previously submitted views retain their original snapshots.
* Each actor caches its last numerical workspace. Identical program and bitwise identical inputs can reuse solved values, even when root or appearance changes. Returned tables are fresh. For genuinely unchanged poses, reuse your previous anchors and skip the whole call. Include all dependencies in that decision.
* `stats()` returns cumulative diagnostics for successful batches. Input includes reads and staging. Solve includes scheduling and joining. Commit includes validation, hierarchy, packet publication and result construction. These intervals exclude building the request tables in Luau. Body time sums overlapping task intervals. Dispatch and join are portions of solve. Times end in `_ns`. Helpers count scheduled tasks, pool_threads reports existing shared workers, and cached counts reused graph evaluations. Assembly actor prepare timers cover that actor's staging and publication, excluding shared solve time. Never use timings for gameplay.

## Bounds and scheduling

A graph allows 4,096 inputs, 16,384 instructions, 65,536 registers, 512 local outputs, 128 joints and 128 anchors with names of 1–96 bytes. A batch accepts 1–128 actors and at most 524,288 evaluated instructions. Compiled graphs and actor workspaces share `capacity.render.pose_mib` (32 MiB by default). The existing assembly and VM limits also apply. Budget large graph construction across loading steps.

Use dense sequences, unique positive integer indices in sparse edits and unique string names for anchors. Avoid keys that alias after numeric conversion. Palette axes must form a right-handed basis. Squared axis lengths and pairwise dot products allow 0.001 error. A rejected request may warm or replace private scratch, affecting later timings and counters. Retry with all intended edits, including changed material overrides.

Only numerical buffers enter the existing bounded worker pool. The coordinator handles VM reads, solves its own chunk, joins, validates and commits in request order. Camera planning happens later and reuses the pool. Single solves stay inline. Automatic dispatch needs **16,384 instructions** across changed graphs with at least **6,144 outside the largest graph**. These counts approximate work. A trigonometric operation and an addition have different costs.

`VXL_WORKERS` sets the shared ceiling. For experiments `VXL_POSE_WORKERS=0` forces inline solves and 1–3 request up to that many helpers even below the automatic threshold, subject to the shared ceiling. Restart between settings. There is no extra queued pose or input delay.

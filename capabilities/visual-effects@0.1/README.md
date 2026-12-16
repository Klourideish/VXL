# Visual effects 0.1

Use `visual-effects@0.1` for deterministic 2D or 3D presentation. A definition describes a sequence. A frame holds its sampled marks and light requests. A pool is optional, for particles that need interaction over time. Share definitions and prepared meshes. Give each independently advancing scene or actor its own mutable state.

Declare `spatial-render@0.8` when using the spatial adapter and `artwork@0.2` for baked canvas sprites. Canvas shapes work with the effects pin alone.

## Start with a burst

```luau
local FX = require("visual-effects")
local S = require("spatial-render")
local flash = FX.define({
    {kind="flash", life=.12, size=.25},
    {kind="light", life=.18, size=2, intensity=1.5},
})
local impact = FX.define({
    {effect=flash},
    {kind="shockwave", delay=.03, horizontal=true, life=.38, size=.85},
    {kind="sparks", count=14, life=.45, depth=.6, acceleration={0,-4,0}},
    {kind="smoke", interval=.035, count=5, velocity={0,.7,0}, life=.8,
        alpha={{0,0},{.2,.3},{1,0}}, color={{0,"#DE967B"},{1,"#A697A8"}}},
})
local fx = FX.frame({limit=96, transparent=72, lights=2})
local kit
local function prepare()
    kit = FX.geometry(S)
    return true
end
local function sample(now, hits)
    fx:reset()
    for _,hit in ipairs(hits) do
        fx:sample(impact, now-hit.time, {origin=hit.point, seed=hit.seed})
    end
end
local function drawView(camera, x, y, width, height)
    camera.lights = fx.lights -- this example has no persistent lights
    S.view(x,y,width,height,camera,function()
        fx:draw3d(S,kit,{forward=camera.forward, up=camera.up})
    end)
end
```

Use seconds and radians. Take the event time, resolved world position and a stable cosmetic seed from the event record. Keep a bounded list of relevant events, in priority order. Drop expired records after `impact.duration` and recover them from the event log when seeking back. Sample once at the desired presentation time before the views. Drawing reads the frame and never advances a clock or dispatches a cue.

## Sequence recipe

- `FX.define(layers)` copies and freezes the recipe. Each layer has `kind`, or a previously compiled `effect`, and an optional signed `delay`. Nested effects flatten with their delays added. `definition.cost` counts potential pieces including light requests and individual arc segments. Limits are 128 flattened layers and 8,192 pieces.
- `count` defaults to 1, up to 4,096. Birth `i` occurs at `delay + i*interval` counting from zero. Interval zero creates a burst. Each birth is active on `[birth, birth+life)`. Default life is .5 seconds. For looping rain, sample the current cycle and any overlapping previous cycles using their own seeds. Frame stepping, slow motion, reversal and pauses simply change the supplied age.
- `origin`, `current`, `target`, `velocity`, `offset` and `acceleration` use arrays of two or three numbers. Omitted Z is zero. Spatial units use Y up. Canvas units use Y down. Apply host placement before sampling, including reflection of any authored direction.
- Motion is ballistic. Add a seeded XY launch to `velocity` with `angle` measured from +X, full angular `spread` (default 2π) and `speed` scaled by a deterministic factor in [0.55, 1). `depth` sets symmetric random Z speed. Set `speed=0` for the exact authored velocity. Use `FX.random(seed,index,channel)` for additional independent [0,1) values. Inputs are unsigned 32-bit integers. Keep seed derivation independent of gameplay RNG, quality, visibility and camera order.
- `size`, `scale`, `rotation`, `color`, `alpha`, `light`, `emissive`, `roughness`, `specular`, `morph` and `intensity` accept constants or lists of 1–64 strictly increasing `{normalizedAge,value}` knots in [0,1]. Knots interpolate linearly, including encoded RGB bytes, holding end values. Use `#RRGGBB` for colours and [0,1] for opacity and material factors. `spin` adds radians per second. Default alpha fades to zero. A numeric size denotes peak size with the preset's scale envelope. An explicit size curve or scale overrides the envelope. The resulting size is size times scale.

| Kind | Meaning |
| --- | --- |
| `particle`, `flash`, `smoke`, `fire`, `embers`, `dust`, `debris` | Procedural discs or chips with distinct defaults. Size is radius or half width. Layer shapes for stylized plumes or weather. |
| `sparks` | Streak from the preceding `length` seconds of the trajectory. Size is full width. |
| `ring`, `shockwave` | Expanding annulus. Set `horizontal=true` for the XZ plane in 3D. |
| `beam`, `arc` | One connection to `context.target`. Arc uses 2–128 segments with seeded lateral displacement at 20 Hz. Here `spread` is displacement in scene units. Width is full width. |
| `mesh` | Supply a rigid `mesh` or surface, scaled in local XYZ and turned in XY. |
| `sprite` | Supply a canvas `sprite` from `artwork.image`, an XY card `mesh` for camera-facing 3D, or both. Canvas image draws preserve baked RGBA. Use a custom paint hook for alternate tint or fade frames. |
| `light` | One temporary, shadowless point request. Size gives range, intensity up to 4 scales by alpha. Merge requests with scene lights before opening the view. |

## Attachments and authored shapes

By default `context.origin` is a detached event-time position. With `follow=true`, supply `context.current` for the current resolved point. A layer with `socket="tip"` calls `context.at(name,relativeSeconds)` at each distinct birth time in that layer, or once at current age for a following layer. Resolve that relative time against the sequence start. Return nil for a missing point or a cut. Use a pure reader of retained [resolved poses](../pose-snapshot@0.1/module.toml) or cached procedural points. Group simultaneous queries before sampling. Keep host movement, constraint solving, collisions and audio decisions outside the reader.

Use `frame:trail(points,width,color,alpha?)` for a tapered ribbon in oldest-to-newest order. Pass `false` at gaps or teleports. Joins use a shared edge at bounded miter length. Up to 4,097 points fit one call. `frame:echo(mesh,models,color,alpha,style?)` adds up to 128 selected rigid afterimages with quadratic opacity by recency. Pass explicit world matrices from retained snapshots.

For bespoke procedural art, emit `frame:mesh(mesh,model,color,alpha,style?)`. This copies a 16-number column-major affine matrix immediately and rounds clamped alpha to a byte. Style controls `light`, `emissive`, `transparent`, `specular`, `roughness` and `morph`. Explicit `transparent=false` with opaque tint and opaque geometry permits the renderer's opaque path. For full skinned characters keep using the existing actor draw. `frame:light(position,color,intensity,range)` emits a separate request (intensity up to 16, range above .01).

For repeated camera draws of a frame containing only placed custom meshes, optionally declare [effect-batch@0.1](../effect-batch@0.1/module.toml). Construct `local batch = require("effect-batch").new(limit)` once. Call `batch:prepare(frame)` after all placements and `batch:draw()` in each spatial view. Keep camera-facing shapes, trails and per-view paint hooks on the ordinary frame adapter. Native reuse saves submission work while translucent geometry still incurs renderer draw and blending costs.

## Stateful particles

Use `FX.pool({limit=256,hz=120,floor=0,bounce=.36})` when simple visual rebounds matter. Omit `floor` for free motion. Call `pool:spawn({origin=point,velocity=v,acceleration=g,life=.7,size=.04,color="#FFE79B",spin=3})` on a fixed presentation tick. An optional `mesh` replaces the default disc. Full pools reject new births. `pool:step(ticks)` integrates velocity first, rebounds at the Y floor, compacts survivors in order and recycles expired rows. Maximum capacity is 4,096. Split large steps to stay within 4,096 ticks and 262,144 particle-ticks per call.

`pool:sample(frame,fraction?)` adds interpolated marks between the previous and current tick, defaulting to the current tick. Seek by restoring an in-memory `pool:snapshot()` with `pool:restore(saved)` and replaying the same births and steps from that checkpoint. Pool options must match. Keep checkpoint count bounded because each retains a copy of live rows and any mesh handles. For an external replay, reconstruct from the recorded event stream. Advance cosmetic time separately from physical simulation.

## Budgets and inspection

- `FX.frame()` defaults to 512 marks, the same limit on transparent marks, zero lights, and `max(256,4*limit)` analytic work units. Upper bounds are 8,192 marks, 32 lights and 65,536 work units per reset. Earlier emissions win. A work overrun stops that sample. Explicit mesh, trail and pool operations use the mark budgets directly. Inspect `count`, `peak`, `translucent`, `work`, `overflow`, `dropped` and `droppedLights`. Reset reuses mark storage and clears all counters except peak.
- `frame:each(visit)` exposes borrowed, read-only marks until reset. Inspect shape, position, size, rotation, colour, alpha and style. Only `placed` marks carry an authored model. Lines include `x2,y2,z2`. Never retain or mutate a mark. Effect admission, saturation and culling may only affect cosmetics.
- `frame:draw2d(view?)` and `frame:draw3d(S,kit?,view?)` return submitted marks, budget/visibility culls and measured cost. The spatial kit is needed for built-in shapes. View options accept `limit`, `visible(mark)`, `area` with `measure(mark)` for projected pixel or other nonnegative costs, and `paint(mark)` returning true to handle a custom shape. Incompatible shapes skip the adapter. Keep callbacks free of simulation side effects.
- Reserve space for scenery and all players. Default small spatial limits are 8,192 instances per view, 65,536 per frame, and 12 lights per ordinary view or 32 with quality lighting. Budget a separate call per translucent segment per camera, even with shared geometry. Limit overlapping smoke by projected area. Compare `spatial_instances`, `spatial_draw_calls`, `draw_script_ms`, retained geometry and GPU time using [rendered replay](../../docs/CONTROL.md). Preserve the same [motion event](../motion@0.1/module.toml) times for capture, audio and game consumers.

# Effect batch 0.1

Use with `visual-effects@0.1` and `spatial-render@0.8`. This native adapter accepts a [frame](../visual-effects@0.1/README.md) made entirely of placed rigid meshes, including selected rigid echoes.

```luau
local batch=require("effect-batch").new(128)
-- After frame:reset() and all frame:mesh(...) calls
local count=batch:prepare(frame)
-- In every chosen spatial view
batch:draw()
```

Prepare checks the accepted prefix, stages the model, geometry and material and atomically replaces the prior packets. An empty frame clears the batch. Reusing the input frame leaves the committed packets intact. Use ordinary `frame:draw3d` for billboard orientation, per-view filtering and procedural shapes. Keep camera-specific area budgets outside this adapter. Use a conservative shared budget for the whole batch.

Each batch reserves its requested share of `capacity.render.effect_packets` (8,192 by default). Its two vectors grow with demand. Geometry and material handles are shared. Drawing checks remaining spatial capacity and preserves packet order. It removes repeated language-boundary work across cameras. Transparency sorting, blending, overdraw and GPU draw counts still apply per view.

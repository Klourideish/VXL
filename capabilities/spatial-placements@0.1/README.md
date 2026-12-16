# Ordered placement selection

Pin `spatial-placements@0.1` with `spatial-assembly@0.1` and its spatial renderer on game API 0.4. This optional provider implements `spatial.placements@1`. It suits large fixed rooms with several upright perspective cameras, repeated views, or many separate assembly draws. A handful of unrestricted actors can call `:draw()` directly.

## Example

```luau
local P=require("spatial-placements")
local S=require("spatial-render")

-- cabinet is an assembly instance already prepared at its world placement.
local room=P.new({
    {actor=cabinet,x=2,y=1,z=6,rx=.8,ry=1.1,rz=.5},
}, {
    {x=0,y=1,z=7,rx=1,ry=1.2,rz=1}, -- swept character envelope
}, {
    {0,1.5,4,1,0,3.98,2.98}, -- known solid interior of one upright panel
})

local camera={eye={0,1,0},forward={0,0,1},near=.1,focal=420,width=800,height=450}
S.view(0,0,camera.width,camera.height,camera,function()
    local counts,visible=room:draw(camera)
    if visible[1] then character:draw() end
end)
```

## Authoring rules

* `new(items, targets?, walls?)` copies dense arrays in authored order. Each world box has a centre `x,y,z` and nonnegative half extents `rx,ry,rz`. Items also supply an assembly `actor` and optional unsigned `triangles` count for diagnostics. Targets only return flags. Use them for groups such as a character with separate contact geometry.
* Include every possible displaced vertex, pose, attachment and effect in the envelope. Set `always=true` to bypass all selection tests for an uncertain bound. Rebuild when replacing an actor handle, moving beyond a bound, or editing the fixed wall set. Material or pose changes within the bound need only the ordinary assembly preparation.
* Each span is `{x,y,z,ux,uz,width,height}`. Supply the centre, horizontal unit axis in XZ, full width and full vertical height. Inset all edges into demonstrably opaque geometry, including a margin for projection precision. Keep apertures, glazing, seams and gaps open. Use `room:moving(spans)` to replace the entire moving list when a door swings. Pass `{}` when none remain. The fixed index survives, and failed replacements preserve the preceding list.
* In a matching active spatial view, `room:draw(camera)` submits selected items in their original order. Supply the same `eye`, `forward`, positive `near`, viewport `width`, `height` and `focal` used by a centred perspective view with world +Y up. Forward needs a horizontal component. For roll, lens shift or orthographic views use direct submission or mark every row `always`.
* A placement first faces a loose horizontal sphere test. Each target uses horizontal side planes against its full box. A single opaque span must cover the entire box to reject it by occlusion. The test checks the least favourable depth endpoint for each edge, keeps ties visible and skips spans within the near plane's enclosing radius. Increase `nearPadding` for more clearance or `targetMargin` for looser target plane tests. Both are nonnegative and default to zero. Setting `cull=false` disables span rejection and returns all targets as visible. Ordinary item sphere tests still run.
* The first result counts `submitted`, `frustum`, `blocked`, `triangles` submitted and `blockedTriangles`. The second is a dense boolean array in target order. Normal renderer visibility and material handling still apply after submission. Keep collision, gameplay and complete shadow caster lists independent of these flags.

The index retains assembly handles and the last four camera selections. Each draw reads the current packets, including when a camera repeats. Moving span changes invalidate every selection. Only submitted packets are copied to the frame. Later changes cannot affect already submitted views.

A list needs at least one item. There are at most `capacity.render.placement_rows` items and targets together (8,192 by default) and 512 spans in each fixed or moving list. Per loaded module, live indices share the assembly budget (131,072 entries by default). Charge one per envelope plus one per span and one for every possible span/envelope pair. During replacement both moving lists briefly count. Normal garbage collection releases unreachable indices. Existing assembly, frame and palette limits still apply.

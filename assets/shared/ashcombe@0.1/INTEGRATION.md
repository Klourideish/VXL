# Using Ashcombe in a project

Keep this directory at `assets/shared/ashcombe@0.1` in the VXL root. Copy the seven `[[assets]]` blocks from the [room manifest](../../../development/ashcombe/game.vxl.toml) into the game manifest. Preserve the logical paths. All seven small Luau modules are required even for one piece. Pin `spatial-construction@0.1`, `spatial-material@0.4` and `spatial-render@0.8`. Only the demonstration uses `spatial-optics@0.1`.

### Place two pieces

Call `prepare` during project preparation. Reuse the same immutable handles for repeated placements. This example leaves the cabinet shelves empty and seats the TV on the top at 540 mm.

```luau
local S = require("spatial-render")
local A = require("./assets/ashcombe/collection")
local unit, tv, unitPose, tvPose

local function prepare()
    unit = A.prepare("tv_cabinet", {omit = {contents = true}})
    tv = A.prepare("tv")
    unitPose = A.pose(unit, 0, 0, -1, 0, {width = 1.72})
    tvPose = A.pose(tv, 0, unit.height, -1, 0)
    return true
end

local function draw()
    vxl.clear("#EDE8DD")
    S.view(0, 0, 1280, 720, {
        eye = {1.6, 1.32, 2.2}, forward = {-1.6, -.65, -3.2}, focal = 1210,
    }, function()
        A.draw(unit, unitPose, {oak = "#CF9D72"})
        A.draw(tv, tvPose)
    end)
end

return {prepare = prepare, draw = draw, update = function() end, state = {}}
```

### Adapt a piece

Each [slot](README.md) can be omitted, tinted or given a different finish. A tint replaces the slot's default draw colour and multiplies the existing vertex and material colours. Use `"#FFFFFF"` to see those colours directly. Prepare a new finish once if tint alone cannot give the required surface.

```luau
-- During prepare
local M = require("spatial-material")
local wool = M.bake({name = "Chalk wool", width = 32, height = 32,
    layers = {{color = "#E8DDD0", roughness = .88}}})
local chair = A.prepare("armchair", {finishes = {cloth = wool}, omit = {stripe = true}})
local left = A.pose(chair, -.88, 0, .2, .35)
local right = A.pose(chair, .88, 0, .2, -.35)

-- Inside the view, using the handles retained above
A.draw(chair, left, {cloth = "#FFFFFF"})
A.draw(chair, right, {cloth = "#9FB5B2"})
```

- `A.order` lists the twelve IDs. Each prepared object exposes `width`, `height`, `depth`, `vertices`, `triangles` and `parts`. Omitting a slot keeps the original placement dimensions. Omit `contents` on the bookcase or cabinet, and `accent` and `stripe` on the sofa for bare seats.
- Use metres, Y up and +Z facing the room. +X appears on the left when looking at the front. The origin is on the support plane near the centre of the footprint. The radiator and curtains have their origin at the wall/floor junction, centred horizontally. Rotate with yaw in radians. See [local bounds](DIMENSIONS.md) for asymmetric projections.
- `A.pose(asset, x, y, z, yaw, size)` accepts optional positive `width`, `height` and `depth` in metres. These scale the instance, including trim, patterns and hardware. Use modest changes. For substantial changes, edit the section dimensions and spacing in a project copy, update its placement dimensions and rebake. The returned pose holds the scale, so the prepared object remains reusable.
- The coffee table top is at 0.420 m. The side table's tray is at 0.557 m inside a 0.571 m rim. The rug's main surface is 0.012 m high. Multiply these heights by the support pose's `sy` when stacking. The default curtain rail axis is 2.392 m above the floor and 0.195 m out from the wall. Height includes the small floor gap. The radiator pipes finish at floor level.

### Ship only the products you use

Use [Baker](../../../docs/BAKER.md) on the project that uses the pieces. See the [showcase instructions](../../../development/ashcombe/README.md) for a complete example. Prepared meshes depend on the mounted parts and recipe files. Keep the paths and bytes stable for reuse. Changes to draw tint, size or pose reuse the products. A new material recipe needs its own bake. If you change the builder logic outside the declared inputs, revise the prepared mesh key. Keep shared stock unchanged and place gameplay, room lighting and any simple collision proxies in the host.

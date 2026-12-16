# Affine cameras

Declare `capabilities = ["camera@0.1"]` and load `require("camera")`. Draw the shared world through one view, or paint the same world through separate camera transforms. Screen coordinates in each view are local to the current canvas transform.

```luau
local camera = require("camera")
local left = {x = 0, y = 0, width = 636, height = 720, center_x = 160, center_y = 350}
local right = {x = 644, y = 0, width = 636, height = 720, center_x = 520, center_y = 350, zoom = 1.5}

local function drawWorld()
    vxl.rect(0, 360, 720, 100, "#29465B")
    vxl.circle(160, 330, 30, "#BDE46D")
    vxl.circle(520, 330, 30, "#8DAADE")
end

local function draw(_alpha)
    vxl.clear("#172233")
    camera.draw(left, drawWorld)
    camera.draw(right, drawWorld)
end
```

Update each view’s center from its player’s world position. Use `world_to_screen` for HUD markers and `screen_to_world` for cursor placement. Keep the clip and transform scopes balanced inside the callback. Clear the whole canvas before drawing the views.

`follow(view, targetX, targetY, dt, settings)` moves the center toward a world point with exponential smoothing and clamps it to `settings.left`, `top`, `right` and `bottom`. Pass elapsed simulation seconds as `dt`. Optional `dead_x` and `dead_y` hold the center steady within that distance of the target, in world units. Optional `response_x` and `response_y` control how quickly each axis catches up and default to 8 per second. Add gameplay-specific lead to the target before calling `follow`. If the viewport is wider or taller than the world along an axis, the camera centers that axis.

`bounds(view)` returns `left, top, right, bottom` in world units, enclosing the visible region at the current zoom and rotation. Use these for queries and expand them to allow for artwork that overhangs object bounds. In a fixed-tick game, interpolate the center before querying bounds and drawing.

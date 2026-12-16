# Spatial framing 0.1

Pin `spatial-framing@0.1` and load `require("spatial-framing")`. This Luau capability runs on VXL runtime 0.1 or later. It tracks XY bounds and computes a perspective camera distance for a side-view combat, traversal, or cooperative game.

Pass a bounds table with `left`, `right`, `bottom`, and `top` in Y-up world units. Include any padding, terrain, or velocity lead that should affect the framing. `track(state, bounds, dt, settings?)` accepts a previous tracking table or `nil` for the first tick. It moves its center `x/y` toward the bounds midpoint, keeps the previous center in `px/py` for draw interpolation, and expands each tracked edge immediately to keep new targets in view. Each edge contracts exponentially as targets converge. The optional `center_x`, `center_y`, `shrink_x`, and `shrink_y` response rates use inverse seconds and default to 6, 6, 3.6, and 3.6. Pass nonnegative elapsed seconds.

`distance(bounds, x, y, focal, half_width, half_height, pitch)` returns the minimum lens distance that projects those bounds inside the given viewport half-extents. `x/y` is the point on the XY plane at which the camera looks. A pitch of zero points along +Z and positive values pitch down. Pass pitch in radians and focal length plus half-extents in logical pixels. Use positive half-extents and focal length. Reserve margins by reducing the half-extents. Apply a minimum distance and clipping-plane policy in the game. For a camera interested in another depth plane, translate the returned camera eye along Z by the plane's Z.

```luau
local framing = require("spatial-framing")
local tracking
local pitch = 0.20

local function update(dt, targetBounds)
    tracking = framing.track(tracking, targetBounds, dt)
end

local function camera(width, height, alpha)
    local x = tracking.px + (tracking.x - tracking.px) * alpha
    local y = tracking.py + (tracking.y - tracking.py) * alpha
    local focal = height * 1.10
    local distance = math.max(12, framing.distance(tracking, x, y, focal,
        width * .44, height * .38, pitch))
    local s, c = math.sin(pitch), math.cos(pitch)
    return {eye={x,y+s*distance,-c*distance}, forward={0,-s,c}, up={0,c,s}, focal=focal}
end
```

Skybreak Circuit supplies its live fighters and a portion of the stage to the tracking bounds. Its camera keeps these targets in frame during recoveries and ring-outs and uses the tracked view for HUD projection.

# Continuous vector deformation

Add `"deform@0.1"` to a game manifest's `capabilities`. Each knot starts in rest coordinates and binds to any number of bones. The module normalizes positive weights and samples one connected closed contour. A correction callback can adjust the posed knots before interpolation, for example to preserve joint volume, tuck a collar, or reshape a landing pose.

```luau
local deform = require("deform")
local rig = require("rig") -- declare rig@0.2 as well
local model = rig.new({
    {name = "base"},
    {name = "tip", parent = "base", x = 38},
}, {})
local limb = deform.new({
    {x = -5, y = -10, influences = {{bone = 1, weight = 1}}},
    {x = 34, y = -9, influences = {{bone = 1, weight = 0.55}, {bone = 2, weight = 0.45}}},
    {x = 77, y = -4, influences = {{bone = 2, weight = 1}}},
    {x = 78, y = 5, influences = {{bone = 2, weight = 1}}},
    {x = 34, y = 10, influences = {{bone = 1, weight = 0.45}, {bone = 2, weight = 0.55}}},
    {x = -5, y = 10, influences = {{bone = 1, weight = 1}}},
}, 4)
local pose = rig.pose(model)
local bones, knots, outline = {}, {}, {}

local function padJoint(points)
    points[4] -= math.abs(pose.tip.angle) * 2
    points[10] += math.abs(pose.tip.angle) * 2
end

local function draw(x, y, bend)
    pose.tip.angle = bend
    rig.skin_transforms(model, pose, bones)
    deform.sample(limb, bones, outline, knots, padJoint)
    vxl.push()
    vxl.translate(x, y)
    vxl.polygon(outline, "#83D6B2")
    vxl.pop()
end
```

- Supply matrices from `rig.skin_transforms` or your own simulation. Each matrix maps `x' = a*x + c*y + tx` and `y' = b*x + d*y + ty`. Bone indices are 1-based.
- A correction receives a flat array of posed X/Y pairs in knot order. Edit coordinates in place and keep the array length and order. The output and knot scratch arrays are distinct and reusable across frames.
- With one sample per segment the output connects the knots directly. Higher values use a uniform closed Catmull–Rom spline. Keep outlines within 2,048 sampled points. Use extra knots or a corrective pose where sharp bends would otherwise overshoot or fold the contour. These are visual contours, so construct gameplay collision independently when it should stay stable.

## Ribbons and secondary motion

`ribbon(steps, edges, out?)` takes a callback that receives a fraction and a zero-based sample index. Return `ax, ay, bx, by` for the two edges at that cross-section. The function walks one edge forward and the other backward to form a filled, closed strip. The caller controls thickness and orientation, so a trail, lengthwise cloth streak, or strand of hair can use the same construction.

```luau
local cloth = {}
local time = 0
local function edgeAt(t)
    local x = -80 * t
    local y = 8 * t + deform.wave(t, time, 9, 11, 6)
    local half = 8 * (1 - t * 0.65)
    return x, y - half, x, y + half
end

-- Set time from simulation and draw at the desired attachment transform.
vxl.polygon(deform.ribbon(12, edgeAt, cloth), "#E5B985")
```

`wave` applies a travelling sine offset anchored at zero. Rate is radians per unit of time and lag is radians across the strip. Vary amplitude or the edge function with gameplay. Loomward uses the same contour and ribbon operations for its courier and scarf.

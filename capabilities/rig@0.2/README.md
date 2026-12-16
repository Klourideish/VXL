# Articulated vector rigs

Add `"rig@0.2"` to a game manifest's `capabilities` and call `require("rig")`. Construct the model and its clips once. Keep the working pose outside replay state and reuse it each frame.

```luau
local rig = require("rig")
local model = rig.new({
    {name = "body", y = -50},
    {name = "arm", parent = "body", x = 15, y = -25},
}, {
    {joint = "arm", path = "M0 -6 Q12 -10 38 -5 L38 5 Q14 9 0 6 Z", color = "#DC7750"},
    {joint = "body", path = "M-17 -34 Q0 -42 17 -34 L12 17 L-12 17 Z", color = "#25706B"},
})
local reach = rig.clip(model, {
    {time = 0, pose = {arm = {angle = 0.8}}},
    {time = 0.35, ease = "out", pose = {arm = {angle = -0.45}}},
    {time = 1, ease = "smooth", pose = {arm = {angle = 0.8}}},
}, true)
local pose = rig.pose(model)

local function drawCharacter(x, y, facing, scale, phase)
    rig.sample(reach, phase, pose)
    rig.draw(model, pose, x, y, facing, scale)
    local handX, handY = rig.point(model, pose, "arm", x, y, facing, scale, 38, 0)
    vxl.circle(handX, handY, 3 * scale, "#ECCDA1")
end
```

- Joint coordinates are parent-local. Pivot transforms apply scale, rotation in radians, then translation. Pose fields `x`, `y`, and `angle` default to `0`, and `sx` and `sy` default to `1`. Draw and attachment queries accept `1` for right-facing or `-1` for left-facing.
- Layer array order is paint order, so even a child joint can paint behind its parent. Leave `joint` unset for model-space artwork. Use `width` for a stroked path or provide a `draw(context)` callback for custom artwork. Custom transform and clip changes are scoped to that layer.
- Clip time begins at `0` and can use seconds or normalized phase. Omitted fields and joints use rest values at each key. `ease` on the destination key controls the preceding interval and accepts `linear`, `smooth`, `in`, `out`, and `step`. Angles interpolate through their written values, so use unwrapped angles for a continuous rotation. Looping clips wrap at the last key time. Repeat the first pose at the last key for a seamless loop.
- Model construction compiles the draw order and reuses the shared ancestor transform between consecutive layers. Stable local SVG path strings use VXL's existing path and mesh caches. Prefer them for paint that moves with the rig.

## Pose blending

```luau
local workingPose = rig.pose(model)
local idlePose = rig.pose(model)
local reachPose = rig.pose(model)
local upperBody = {mask = {arm = 1}, shortest_angle = true}
rig.sample(reach, time, reachPose)
rig.blend(model, idlePose, reachPose, aimWeight, workingPose, upperBody)
```

`blend` clamps the blend weight to 0–1. The optional mask gives each joint a multiplier in that range. With a mask, unlisted joints retain the first pose. Missing transform components use their rest values. Set `shortest_angle` for a crossfade across the angle wrap. Its default interpolates unwrapped angles, preserving authored turns.

## Two-bone inverse kinematics

```luau
local legOptions = {axis = "y", bend = -1, min_reach = 8, max_reach = 145}
local hipAngle, kneeAngle, reach = rig.solve_two_bone(footX - hipX, footY - hipY, 74, 73, legOptions)
pose.hip.angle = hipAngle
pose.knee.angle = kneeAngle
pose.boot.angle = desiredFootAngle - hipAngle - kneeAngle
```

Supply a target offset in the parent’s local coordinates. Use `axis = "x"` for segments pointing along +X at rest, or `axis = "y"` for +Y. The returned angles are rotations relative to each joint’s parent. The optional bend sign picks a side. The solver returns the reachable distance after clamping to the natural limb limits and any optional reach limits. An unreachable point keeps its direction. Solve mirrored characters in the model’s local coordinates before drawing.

## Connected silhouettes

`skin_transforms(model, pose, out?)` returns bind-to-posed affine matrices indexed in the original joint declaration order. They map points from the model’s rest coordinates to its current pose with neither screen placement nor mirroring baked in. Reuse the output array and pass it to [deform](../deform@0.1/README.md) to paint a continuous shape across several joints. Rigid layers can still be drawn over the same pose.

# Multiplayer camera compositor

Declare `camera-compositor` with game API `0.4`. Give it stable subject IDs and world bounds on each simulation update, then draw its ordered views with your chosen renderer. The example uses `spatial-render` and retained scenes from `spatial-scene`. Add both families to the manifest to use that setup. [Spatial rendering](../spatial-render@0.8/README.md) · [Retained scenes](../spatial-scene@0.5/README.md)

```luau
local cameras = require("camera-compositor")
local spatial = require("spatial-render")
local director = cameras.new()

-- Inside update(dt). Each entry describes the current world state.
local width, height = vxl.canvas_size()
director:update(dt, width, height, {
    {id=1, x=a.x, y=a.y, z=a.z, height=1.32, tint="#FF795F"},
    {id=2, x=b.x, y=b.y, z=b.z, height=1.32, tint="#66D4FB"},
})

-- Inside draw(alpha). Paint the background for each rectangle before its scene.
for _, view in director:views(alpha) do
    local x, y, width, height = view.x, view.y, view.width, view.height
    vxl.rect(x, y, width, height, "#263951")
    spatial.view(x, y, width, height, view.camera, function()
        world:draw()
        actors:draw()
    end)
end
```

## Subjects and views

- `id` is a unique integer from 1 to 8 and preserves the personal identity as groups change. `x,y,z` describe the subject's centre. Supply `height`, `radius` or separate `half_width` and `half_depth` for conservative world bounds. Defaults are 1.32 for height and .38 for horizontal radii.
- Optional `face_x,face_y,face_z` set the close-up centre in world coordinates. `face_yaw,face_pitch,face_span` set the dock's independent camera angle and world-space height. Assign `tint` to identify personal frames.
- `views(alpha)` uses the runtime draw interpolation fraction. Each view supplies `x,y,width,height,clip,camera,id,members,tint,role,blend`. `camera` is compatible with `spatial.view`, including its screen-space flag. `clip` describes the viewport in logical canvas coordinates. `id` identifies the player whose camera represents this viewport. `members` is the ordered list of subjects represented.
- `role` is `main`, `secondary`, `dock` or `continuity`. During a primary handoff the compositor emits a full-size continuity view behind the expanding primary. Draw its scene as you would draw the main view. A card changing from gameplay framing to a dock close-up can keep drawing world scenery until `blend` reaches zero. `blend` is zero in the dock and one in gameplay framing.
- `state()` returns a snapshot with `primary`, `primary_members`, `secondary` groups with `id` and `members`, `secondary_count`, `allocated_area`, `docked_count` and `handoff`. View membership and camera selection do not own the subjects or their gameplay state.

## Framing and allocation

The camera fits projected subject bounds with room around the group for traversal. It checks minimum projected subject size, the camera depth range and large subject overlaps across depth. Groups that share a view can remain together through a small margin before splitting. A short decision delay filters transient changes. When several groups fit, the main view prefers the largest coherent group and retains its prior identity on an equal-size tie when feasible.

The main view draws across the gameplay area and reframes in the unobscured portion as the secondary windows expand. It preserves the baseline projected subject size until fitting the group requires a wider shot. Allocation refers to target tile area before gutters. The player whose camera anchors a secondary brings their card out of its dock. Teammates sharing that viewport retain their individual live close-ups.

| Secondary views | Share of gameplay area |
| ---: | ---: |
| 0 | 0 |
| 1 | 1/12 |
| 2 | 1/6 |
| 3–4 | 1/3 |
| 5–6 | 1/2 |
| 7 | 1/2, with three windows in one row |

## Configuration

`new(options)` accepts these optional settings.

| Option | Default | Use |
| --- | ---: | --- |
| `strip` | .10 | Dock height as a fraction of the canvas |
| `gameplay_height` | 9.8 | Baseline main world-space frame height |
| `secondary_height` | 6.4 | Baseline secondary world-space frame height |
| `dock_height` | .98 | Baseline face framing world-space height |
| `min_main_size`, `min_secondary_size` | .075, .046 | Minimum projected subject height as a fraction of gameplay height for groups |
| `occlusion_depth`, `occlusion_overlap` | 2.8, .72 | World-space depth gap and proportional overlap that separate mutually obscured subjects |
| `classify_interval` | .045 | Seconds between group allocation checks |
| `group_delay`, `swap_delay` | .075, .16 | Seconds to hold a topology or primary identity change |
| `hysteresis` | .14 | Fractional framing tolerance for previously coherent groups |
| `response` | 11 | Camera and viewport interpolation response in inverse seconds |
| `handoff_time` | .52 | Seconds to support a primary expansion with a continuity view |
| `eye_distance`, `depth_range` | 21, 90 | Orthographic eye distance from target and visible depth to either side of target |
| `dock_order` | {4,5,3,6,2,7,1,8} | Screen column for each ID, arranged outwards from the centre as more players join |

Provide `orient(subjects, role)` to return a camera profile for a particular group or region. Its optional `yaw`, `pitch` and `roll` are in radians. Zero points the camera along +Z, and negative pitch looks down. `perspective` is the ratio of the projection plane's world-space height to the eye-to-target distance. Zero is orthographic and one gives a vertical field of view of approximately 53°. The compositor blends the profile with the existing track. Docks continue to use each subject's face angles. A default profile can also be set directly in the options.

World geometry occlusion depends on the game. Provide `visible(subject, camera, viewport, role)` for a relevant obstruction test against your shared scene or collision world. A failed test separates subjects when deciding group composition. A singleton view always remains available, and the game may choose a distinct camera profile for it. Use simple spatial queries here, since a classification pass can evaluate several potential groups.

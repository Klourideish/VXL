# Spatial rendering with coherent sky visibility

## Share an animated pose

Inside the first S.view, submit the geometry that every view can see. Call `common = S.capture_packet(common)` before adding private rows. Inside each subsequent S.view, call `S.draw_packet(common)` before adding that camera's private rows. A nil argument makes a handle. Refresh the same handle each time the common pose changes. Existing submissions keep the previous snapshot. Independent camera state and visibility selection are preserved.

Only the instance rows are captured. Submit lights, optics setup, camera state and overlays per observer. For optical content, run setup before all rows in each view. Film and ordered geometry cannot be captured. The retained packet consumes assembly capacity. Palette and instance limits still apply to each use. A private append may detach and copy rows. A static packet is cheaper for a fixed pose. Never put a private manifestation in a public packet, including when it starts outside the frustum. See [execution](../../docs/FOUNDATION.md).

VXL selects eligible prepared rigid detail per camera. Set `detail_px=0` in draw options for full precision, or choose an estimated tolerance through 2 physical pixels. The automatic value is 0.65. Use `local p=S.packet({{mesh,model,options}})` once for a fixed pose and `S.draw_packet(p)` in each relevant view. Include optics setup for optical finishes. Recapture on changes. Use a live assembly for joint palettes or morphs. See [adaptive geometry](../../docs/FOUNDATION.md).

VXL retains the same draw, lighting and camera contract. Quality views with eight or more lamps can use a conservative three-axis light grid. All overlapping lamps retain their individual range, cone and shadow tests. Unoccluded persistent rigs and conventional views select smaller shader paths. Inspect [rendering and resource diagnostics](../../docs/FOUNDATION.md).

Pin `spatial-render@0.8` in a game manifest. This native provider owns immediate mesh drawing, camera projection and picking. It supplies mesh, view, draw and quality contracts for the related material, scene and assembly providers.

```luau
local spatial = require("spatial-render")

local camera = {
    eye = {0, 3, -5}, forward = {0, -0.12, 1},
    lights = lights, occluders = combinedCasters,
    static_occluders = masonry, dynamic_occluders = doorsAndActors,
    lighting = {profile = "persistent", skyVisibility = 0.55, localVisibility = true},
}
spatial.view(0, 0, width, height, camera, drawDistrict)
```

When a quality-lit camera sets `lighting.localVisibility = true`, the fragment shader traces its four sky occlusion directions together through the authored box hierarchy. Each ray retains its original depth interval, soft edge, maximum distance and early termination. `reference`, `balanced` and `persistent` all support this setting. Meshes, material sheets, transparent blending, depth, fog and shadow atlas resources retain their existing contracts.

The setting defaults to false. A camera can change it between frames. Mixed viewports reuse the same scene and GPU resources. The first eligible view prepares additional colour pipelines. Quality lighting with zero sky visibility and basic unlit views use the ordinary shader. Graphics hardware only needs the renderer's existing Vulkan features for this path.

## Projection and shared draws

The `spatial.view` callback receives the projection descriptor for its actual mapped and clipped viewport. Use `view:project(x, y, z)` to obtain logical canvas coordinates, normalized depth and a frustum-and-clip visibility flag. Use `view:ray(x, y)` to pick within the clip. For a descriptor outside drawing, call `describe_view` with a viewport in absolute logical canvas coordinates. Perspective and orthographic views share these methods.

`spatial.draw` accepts rigid meshes, skinned meshes and bound material sheets. It takes a column-major affine matrix or named transform fields. Retained scenes share these geometries and material settings. [Retained scene](../spatial-scene@0.5/README.md) · [Layered materials](../spatial-material@0.4/README.md)

## Directional shading and authored normals

Set `camera.shading` for a single key light with a constant fill. The override replaces scene lights and quality lighting for that view. Omit it to restore the ordinary lighting path.

```luau
local camera = {
    eye = {0, 0, 5}, forward = {0, 0, -1},
    shading = "cel", light_dir = {0.45, 0.6, 0.8},
    light_color = "#fff6ef", light_intensity = 1,
}
spatial.view(0, 0, width, height, camera, function()
    spatial.draw(surface, nil, {light = 1})
    spatial.draw(ink, nil, {light = 0})
end)
```

`"cel"` gives warm, softly separated bands. `"conventional"` uses continuous diffuse shading. Both use a world-space direction towards the key, a white default colour and intensity from 0 to 4 (default 1). Set the draw's `light` response from 0 (default, constant colour) to 1 (full shading). `"unlit"` shows the albedo and tint without lighting or emission. All modes retain depth, transparency and camera fog.

Use `spatial.mesh(xyz, indices, colors, {normals = directions})` to supply one flat XYZ triple per vertex. Each direction must be nonzero. The renderer normalizes these directions, stores them in the existing packed vertex format and transforms them with the mesh. They take precedence over `smooth = true`. The same options work with `mesh:replace` and prepared meshes. Increment the prepared recipe revision when changing the normal generator.

Set `camera.wireframe = true` to overlay the visible triangle edges, or supply a line colour such as `"#291B3880"`. Omit the field or set it to `false` to switch it off. This diagnostic uses the view's opaque depth and the same vertex transforms, including skinning. Transparent parts do not hide edges behind them. The renderer prepares shared edge indices on demand within the existing retained geometry budget and adds one line draw per visible batch.

## Lighting profiles

Select `reference`, `balanced` or `persistent` in `camera.lighting.profile`. Keep a stable `static_occluders` handle for stationary scenery and use `dynamic_occluders` for moving bodies and doors. Supply the combined `occluders` set for sky, contact and local shadow fallback. Persistent lights can share shadow rows when effective caster sets agree. Use local light lists that include casters outside the camera when their shadows can reach visible surfaces.

### Normal and correction spaces

For a linear skin, position is the weighted matrix blend plus the correction vector in
post-skin object space. The shader transforms a smooth normal by the cofactor of
that blend's linear part and then by the object cofactor. This preserves orientation
under reflection and perpendicularity under nonuniform scale for locally constant
weights. A collapsed normal uses the face fallback. Varying weight and correction
gradients are approximated. Use face normals when the final triangle plane matters.
The dual-quaternion path applies the correction in bind space before rotating
position and normal. It requires rigid transforms.

## Geometry priming

After clear, call `S.prime(drawable,level)` in draw to suggest a likely next mesh, at most 1,024 calls per frame. Level 0 is the original and is the default. A positive index selects an existing adaptive level. The hint neither draws an instance nor changes culling. Submit in priority order and repeat while relevant. Required geometry wins and wireframe frames skip hints. The remaining mesh capacity and capacity.world.prime_kib govern acceptance. A deferred hint has no effect on simulation. See [world management](../../docs/WORLD.md) for practical limits.

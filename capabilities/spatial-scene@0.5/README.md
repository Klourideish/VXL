# Retained scenes and prepared regions

Use ordinary registrations for objects which change often. For repeated rigid construction, prepare a template once and attach as many translated copies as the residency window needs.

```luau
local Scene = require("spatial-scene")
local tile = Scene.new(8)
local sign = tile:add(signMesh, {x=3,z=7})
tile:add(floorMesh)
local packet = tile:prepare()
local n, bytes = packet:size()
local town = Scene.new(32)
local a = town:attach(packet, 32,0,0)
local b = town:attach(packet, 64,0,0, {proxy=distantPacket,distance=60,max_distance=180})
town:mask(a,sign,true) -- hide only this copy's sign
local nearby = town:query_regions(32,0,10)
town:move_region(a, 32,0,32)
-- Inside each spatial-render view
local parts = town:draw()
local report = town:statistics()
```

* `prepare()` copies visible, single-level, unrestricted rows into an immutable native packet. Pass actual mesh or sheet handles to the example. The source scene can change or be collected. Each packet retains geometry and material references and reports its own row and byte counts. Baker stores the underlying products. Compile the native arrangement once in the project preparation callback.
* `attach` returns a local occurrence ID. The optional proxy uses distance from the eye to the union centre. `mask` takes an original source row ID. Masked occurrences use fine geometry to avoid resurrecting removed parts in a proxy. Attach a mutable replacement with ordinary `add` or use a separate scene. Clear the mask with false. `detach(id)` releases the attachment and masks and returns whether it existed. Keep persistent IDs separately.
* A top-level group spans eight cells along X and Z. Selection tests group, occurrence, then pages of at most 64 equal-key rows. Only partial or masked pages need individual tests. A move refits affected groups. `query_regions` returns sorted occurrence IDs from conservative XZ disc/bounds intersections. `query` inspects only ordinary objects. Neither performs contact testing.
* Draw without options when attachments exist. Set materials before compiling. Transparent rows retain source tie order through depth sorting. `statistics()` returns regions, stored fine rows, masked rows, and last-view visible_regions, coarse_regions, submitted, pages visited and skipped_groups. These count region work before renderer selection. `lod_counts` includes both ordinary and attached parts. Each attachment or mask costs one retained entry, each compiled packet charges static bytes once. Each view still pays for every emitted row.

## Repeated complete views

For a dense aerial view with unconditional opaque rigid attachments and no overlays, enable `town:retain_full_view(true)`. Call `town:prime()` after attachment during preparation to compile the complete ordered CPU stream and return its row count. It requires sufficient static bytes, view slots and frame slots and raises an error if the stream cannot be retained. Otherwise the first eligible full draw can populate this cache opportunistically. Disable retention to release the additional CPU data. A partial view uses normal selection and leaves the complete cache intact. An edit invalidates it. Appending to shared rows may incur copy-on-write.

GPU reuse has a separate eligibility test. A complete single-view orthographic draw with stable opaque rigid geometry, compatible material layers and an unchanged revision can keep its uploaded instances through camera changes. Additional passes, variation, dynamic rows, masks, wireframe, lighting features, clipping or other views can require normal uploads. Use the [resource counters](../../docs/RESOURCES.md) to observe actual demand. Prefer bounded windows to full-view caching for streaming streets.

## Per-view screen-space detail

Pin `spatial-scene@0.5` with a provider of `spatial.mesh@1`, `spatial.view@1` and `spatial.draw@1`. The resolver supplies the current spatial renderer. Each object can use a single geometry or a chain selected by distance or projected size.

```luau
local scene = require("spatial-scene").new(8)
local id = scene:add({
    {geometry=detailed, min_pixels=96},
    {geometry=medium, min_pixels=32},
    {geometry=distant},
}, {x=2,z=3})

-- In each spatial.view callback.
scene:draw()
local counts = scene:lod_counts() -- visible registrations at each of four levels
```

Supply up to four ordered rigid mesh or colour sheet handles. Thresholds must be positive, finite and descending. Omit the threshold on the final fallback. Choose a single threshold unit per object. An object's optional `settings.distance` still limits its visibility.

VXL tests the world's transformed union of all level bounds against the camera. For a pixel-based chain it projects the eight corners and uses the longer screen dimension in **logical canvas pixels**. A near-plane intersection selects the finest level. The full projected bounds determine the level at the edges of the viewport and scissor. Zoom, perspective depth, orthographic scale and the size of each split view all affect the choice. A framebuffer with twice the output resolution displaying the same logical canvas uses the same thresholds.

Call `set_geometry` to replace a chain, and `lod_counts(existingTable)` immediately after a successful draw to inspect visible selections. The optional query counts submissions in that view. Rendering does no counter pass unless requested. Single-level objects skip the projection calculation. This provider consumes author-supplied mesh variants. Skin palettes remain owned by the articulated assembly or immediate draw provider.

## Retained registration

Use `scene:add(geometry, model, settings)` to capture a rigid mesh or material sheet, or a list of up to four levels. For distance LOD, supply `{geometry=handle, distance=metres}` in ascending order with an unqualified fallback. `model` uses the same affine matrix or named transform fields as direct drawing. Call `set_transform`, `set_visible`, `set_geometry` and `set_material` to update a registration. `set_geometry` captures the replacement revision and recalculates bounds.

`scene:draw(options?)` applies per-view material overrides. Tint multiplies the object's colour. The other supplied fields replace their corresponding object values. `query` returns render object IDs around an XZ point. Use your physics or gameplay world for contact tests.

Packed `update` accepts 40-byte rows with a little-endian `u32` object ID followed by nine `f32` values in order of XYZ translation, yaw, pitch, roll and XYZ scale. Packed `submit` accepts 48-byte rows with the same transform values followed by a `u32` `0xRRGGBBAA` tint and `f32` light and emissive. All fields are little-endian. For complete definitions use `vxl capabilities spatial-scene`.

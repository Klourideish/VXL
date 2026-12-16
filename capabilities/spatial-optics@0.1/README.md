# Spatial optics 0.1

## query controls

Each setup configures one camera. Quality 2 requests one reflection ray by default, quality 1 requests none. Set reflectionRays from 0 to 4. Use interfaces=0 for thin glass or 2 through 8 for closed, separate panes. Each entry and exit consumes one interface. Set ior from 1 to 3 and absorption to linear RGB extinction per world unit. Defaults are 1.49 and {3.4,.72,1.54}. Optional rayShadows=true tests direct visibility. bounceRays from 0 to 4 enables a one-bounce estimate when bounce is positive. Both default off. Set rayDistance between .01 and 10000, default 30.

Only rigid eligible submissions after setup in the same view can be hit, including offscreen ones. Draw option ray_mask=3 includes both colour and shadow paths. Use 1 for colour alone, 2 for shadow alone or 0 to exclude. Primary visibility and existing map casters are independent. Keep private meshes out of every other observer’s submissions. See [the transport guide](../../docs/FOUNDATION.md)

Use with spatial-render@0.8 and a perspective camera with quality lighting. For panoramic finishes add spatial-material@0.4. Spatial Film 0.1 can supply mirror, road or glazing planes in the same view.

```lua
local S = require("spatial-render")
local O = require("spatial-optics")
-- Prepare once. Seeds hold linear RGB energy, boxes come from S.occluders.
local indirect = O.bounce(seeds, boxes, .51)
camera.lighting = {profile="persistent", samples=4, indirect=indirect,
    sun={direction={.3,.5,1}, color="#FFEACC", intensity=3, radius=.025}}
S.view(0,0,1720,720,camera,function()
    O.setup({quality=2, contact=.86, bounce=.57, density=.012,
        key={0,1.5,0}, keySize={3.2,1.6,8}, softness=.48,
        origin={0,1,-2.5}, minimum={-3,-1,-2.5}, maximum={3,2,2.5}})
    S.draw(shell, nil, {light=1})
    O.draw(cabinet, pose, {finish="timber",light=1})
    O.draw(pot, potPose, {finish="metal",color="#FFA278",
        light=1,specular=.9,roughness=.14,emissive=.75})
end)
```

## Prepare and submit

- `bounce(source,geometry,amount)` returns another immutable irradiance grid with the same sample positions. Supply an S.probes grid, S.occluders handle and exchange fraction in [0,1]. The solver runs nine lossy exchanges on a six-neighbour stencil weighted by inverse squared spacing. A segment crossing a box blocks its link even if neither sample is inside the box. Seed it with surface colours and local source contributions. Supply separate daylight and lamp grids through the standard lighting controls. Cost belongs in preparation. This is a diffusion approximation. Trilinear lookup can still combine cells across a thin boundary.
- `setup(options)` runs once within S.view. It opts the whole view into the shader. Ordinary opaque geometry submitted **after** setup also casts onto the optional high quality projection, including off-camera objects. Place the exterior before setup to isolate a room. Transparent, emissive (at least .01) and compact terrain draws are excluded from that projection. Visible opaque terrain still participates in the contact field. A view without setup uses the legacy path.
- `draw(surface,model,options)` accepts normal instance options plus a required finish. Use ordinary meshes or bound sheets for **velvet**, **hide**, **glaze**, **timber** and **iron**. Use a plain panoramic colour sheet bound to a mesh with normals for **metal**, **brushed** and **glass**. No variation or compact terrain inputs. For the three panoramic finishes, emissive controls captured radiance, specular controls direct response, roughness controls spread and tint sets conductor colour. Author transparency in the glass vertices. The vertex normals follow the normal spatial transform.
- The panorama is equirectangular, +Y up, longitude atan2(x,z). Put one revolution in the centre half of the width with wrapped margins on both sides. The origin is in world space. Minimum and maximum are offsets in the probe axes and must bracket zero, default ±4 m. Yaw in radians gives the world direction of local +X as (cos yaw,0,sin yaw). Rotate the panorama and box together. Use a separate binding for each light state. The renderer corrects against one box per view. No camera-dependent UV upload is needed.

## Controls and cost

**Quality** is 1 or 2, default 2. Quality 1 uses a third-resolution field on each axis, ten contact taps and the existing shadow atlas. Quality 2 uses half resolution, 22 taps, an optional 1792 × 1536 depth projection, local contact tracing, reflected visible detail and local lamp scattering. Contact (default .75), bounce (.5), density (0) and softness (.48) are unit factors. Exposure is 0 to 4, default 1. Density zero disables scattering.

**Key** is optional. For sunlight place the key at the centre of the aperture plane, with the sun towards local +Z. KeySize holds half-width, half-height and depth in metres. For a pendant use the emitter position and its one-based index in the submitted lights as lamp. The cone points down. The first two keySize components are horizontal half-spans at unit distance. The third is range. Cache identity includes the projection, caster order, revisions, transforms and morph. Skinned casters invalidate the map. The fast shadow refinement applies to the persistent light path. Keep structural occluders for off-screen and secondary lights.

**Shaft** is an optional world point on a daylight opening. Aperture holds horizontal and vertical half-spans and reach along local −Z. Strength (0 to 6, default 0) and shaftColor control a bounded light volume sampled towards the visible surface. Quality 2 tests the solar depth map when available. Put a head-mounted spotlight last, within .18 m of the eye, to enable the torch contribution. The visible endpoint limits its length. Room lights are approximated by closest approach to the view segment.

**Residency** is per camera in submission order. The renderer may share the key depth image when the projection and complete ordered rigid caster set agree. A private caster or palette separates the maps. Colour and contact fields always stay local. A field costs 12 bytes per reduced pixel including depth, plus 10.5 MiB for an allocated key map. Inspect replay optical_bytes and optical_shadow_updates. Views share meshes, sheets, light atlases and prepared grids. Film retains its existing two-camera limit. The view image contains approximate lit vertex colour and depth. It omits translucent layers and sheet artwork. On the fallback path short reflected rays fall back to probes. Thin glass uses a parallel dielectric slab with default index 1.49. Its thickness estimate is the shortest scaled local bounds span, capped at 0.08 scene units. Model panes in local axes. A zero span transmits without displacement. Foreground hits and screen edges fall back to the destination colour. Thin mode estimates curved shells. Enable measured interfaces only for suitable closed volumes. Offscreen, very thin or partially transparent details are approximate.

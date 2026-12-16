# Layered surface materials

Use `M.bake(recipe, patch)` to add shallow geometry to a finish. The optional patch is a mesh in local XY. Topmost Z relative to the bottom contributes height, scaled by the greater XY span. Use a nonzero relief and a continuous boundary. This projection cannot preserve undercuts, moving parts, silhouette or collision. Keep those in geometry. See [surface preparation](../../docs/FOUNDATION.md#surface-preparation).

Pin `spatial-material@0.4` with game API `0.4` and a spatial renderer that provides `spatial.mesh@1`, `spatial.view@1`, `spatial.draw@1` and `spatial.quality@1`. The colour-sheet functions from 0.3 are still available.

```lua
local material = require("spatial-material")
local spatial = require("spatial-render")

local finish = material.bake({
    width = 128, height = 128, seed = 1907,
    layers = {
        { name = "Cast iron", color = "#353f43", roughness = 0.72 },
        { name = "Blue enamel", color = "#3597ae", roughness = 0.30, height = 0.18,
            mask = { kind = "noise", scale = 10, low = 0.23, high = 0.48 } },
        { name = "Safety stripe", color = "#f3c46b",
            art = { { path = "M8 104 H120 V112 H8 Z" } } },
    },
})
local panel = material.bind(nil, finish)
-- Inside spatial.view:
-- spatial.draw(panel, { x = 0, y = 1, z = 0, sx = 2, sz = 2 })
```

Save the same data as an independent JSON file and map it through `[[assets]]`. Pass the file contents to `material.bake`, which accepts a Luau table or a JSON string. Verify standalone JSON with `vxl validate-material PATH`.

## Recipe

| Field | Values |
| --- | --- |
| `name` | Optional label for the recipe or any layer. |
| `width`, `height` | Each from 1 to 512 texels. Both default to 256. Artwork positions use these coordinates with Y down. |
| `seed`, `relief` | An unsigned 32-bit seed and a relief strength from 0 to 4. Defaults are 0 and 1. |
| `layers` | 1 to 32 in back-to-front order. An opaque foundation supplies full coverage. |
| `enabled`, `color`, `opacity`, `blend` | Defaults are true, white, 1 and `normal`. Colours use `#RRGGBB`. Other blends are `multiply`, `screen` and `add`, evaluated in linear light. |
| `roughness`, `emission`, `height` | Optional values in 0–1, 0–4 and −1–1 respectively. Coverage mixes each supplied property into the current value. Omitted properties follow the underlying layers. The initial values are 0.7, 0 and 0. Height is a relative relief field. |
| `mask`, `masks` | One mask and up to four additional masks. Their coverage is multiplied with layer opacity and artwork coverage. |
| `art` | Ordered SVG path records with `path`, optional positive stroke `width`, optional `color`, and optional `opacity`. Omit `width` for a nonzero fill. Round caps and joins are used for strokes. Layers without `art` cover the tile. |

`mask.kind` can be `solid`, `noise`, `cells` or `edge`. Noise is periodic layered value noise. Cells use the distance difference between the two closest jittered points, giving dark boundaries and brighter cell centres. Edge is brightest along the tile boundary. `scale` and `scaleY` are integer cycles across each axis from 1 to 128. `octaves` selects 1 to 5 noise frequencies. A local `seed` varies the result independently of other masks. `low` and `high` remap the field using a smooth transition. Equal values make a hard threshold. `invert` flips procedural coverage. A mask's optional `art` multiplies that coverage by the path alpha.

SVG paths use VXL's path parser and tessellator. Convert letter outlines and complex signage to these editable path records. Preserve original drawing sources when importing them. A recipe has a 512 KiB input limit, up to 256 paths and a bounded raster workload.

## Mapping and reuse

`material.bind(mesh, finish, uv?)` returns a drawable shared by `spatial.draw`, `material.draw` and the retained scene. Supply a flat list of U/V pairs matching the mesh's source vertices. The unit square spans 0–1 and values outside repeat the tile. The default coordinates are local XZ plus 0.5. Passing `nil` for the mesh selects the built-in XZ plane. Use `spatial.draw` when the drawing options include skinning.

`finish` also accepts an ordinary colour sheet from `material.sheet` or `material.prepared_sheet`. The bound mesh shares the sheet's texels and mips. Use an opaque RGBA result from [artwork](../artwork@0.2/README.md) for illustrated albedo.

Use explicit cylindrical or box UVs for shaped meshes. Split vertices at UV seams wherever neighbouring faces need different coordinates. Use a periodic recipe across a repeating seam and face-local UVs for printed markings. Bind once per finish and mesh mapping, then reuse the handle over different transforms and views. Pass an already mapped layered drawable as the first argument to reuse its mapping with another finish. Put moving parts on their own transforms or use the mesh's existing joints and UVs. Rebind after replacing a mesh's geometry.

## Plain sheet filtering

`material.sheet(width, height, rgba, mip_filter?)` accepts opaque sRGB colour. Omitting the filter or choosing `"encoded"` keeps the original byte averages. Choose `"linear"` for a sign or high-contrast trim when it should retain its average light at a distance. Each smaller level decodes the preceding level's RGB, averages in linear light and encodes back to sRGB. Equal parts black and white give 188 instead of 128. Full-resolution pixels, storage, hardware sampling and layered recipes are unchanged. Check thin lines, seams and faces at their intended screen sizes before changing an existing asset.

For a prepared sheet, put the filter in the recipe parameters, along with any other variable inputs. The cache key is checked before the builder runs, so a filter change hidden inside the callback can reuse the old mips. Give variants that need to coexist distinct output paths. Rebuild the prepared product after changing the recipe. In this example `paintSign` reads the two declared project files.

```luau
local filter = "linear"
local function build()
    return material.sheet(256, 128, paintSign(), filter)
end
local sign = material.prepared_sheet("assets/cooked/sign.vxc", 2,
    "256x128;mip=" .. filter, {"assets/sign.luau", "assets/lettering.json"}, build)
```

## Updates and resources

`bake` returns an immutable finish. Repeating a recipe reuses its finish while an owning handle is live. Changing a colour, intensity or ordering recomposites the tile, with cached vector coverage and unchanged masks. Resizing the tile resamples its sources. Call `bake` when a relevant input changes and reuse the result across frames.

A baked tile has an albedo image and a packed image with normal XY, roughness and emission. Both have trilinear mip filtering and 4× anisotropic sampling. The runtime derives base normals from height gradients, then filters the normal field and increases roughness for unresolved slopes. Packed roughness controls quality-lit highlights. Draw specular still scales their strength and draw emission adds to the baked emission. Texture data is shared by every mesh bound to the same finish. At 256 × 256 one square tile uses about 683 KiB of texels including mips. At 512 × 512 it uses about 2.67 MiB. Choose resolution at the intended viewing distance.

Use an independently bound small surface for animation. Pulse draw emission for constant artwork, or swap a small reusable set of pre-baked frames for graphics that change. Start with live vector drawing for frequently changing artwork that needs vector precision or continual redrawing. Static housing and artwork can keep their original handles throughout the animation.

`material.stats()` returns cumulative `bakes`, `hits`, `maskBuilds`, `artBuilds` and `bakeMs` for the VM. `bytes` retains the legacy generated payload counter. Use `surfaces.total_bytes` for unique generated and prepared surfaces together. See [project budgets](../../docs/LUAU.md#surface-budgets). For repeated stock with local damage see [spatial-variation](../spatial-variation@0.1/README.md). `cacheBytes` measures retained source coverage data and keys. Use `gpu_sheet_texel_payload_bytes` in the replay report for GPU residency.

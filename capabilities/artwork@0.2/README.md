# Artwork 0.2

Declare `artwork@0.2` in a runtime `0.4` project and call `require("artwork")`. Supply editable SVG path data for silhouettes, contours and shadow regions. Order the marks from back to front and choose the medium independently for each. All positions, widths and distances use texel coordinates with Y down. Angles are clockwise degrees.

```luau
local Art = require("artwork")
local leaf = "M20 102Q38 16 121 18Q113 92 20 102Z"
local layers = {
    {kind="paper", color="#f7eddb", grain=.55},
    {kind="wash", path=leaf, color="#4f7d69", tint="#a4b983", edge=1.1},
    {kind="hatch", path="M20 102Q76 72 113 31Q101 94 20 102Z",
        color="#47665e", angle=-36, cross_angle=62, spacing=5, opacity=.46},
    {kind="ink", path="M18 108Q57 61 115 24", color="#263d39",
        width=3.4, pressure={.34,1,.8,.21}, taper=.21, pool=.91, boil=.35},
}
local pixels = Art.bake({width=144, height=128, seed=174, layers=layers})
local image = Art.image(144, 128, pixels)
-- In draw(alpha): image:draw(40, 32, 288, 256)
```

Keep brush settings in ordinary Luau tables. Clone a configuration and adjust its colour, scale or placement for each new mark. Use an explicit `seed` per layer to keep its variation stable across layer reorderings. With omitted seeds the layer position supplies the local salt. The recipe seed also anchors the shared paper tooth. An omitted `path` covers the whole tile except for `stroke`, `graphite` and `ink`, which require a centreline path. The recipe starts transparent. An initial `paper` or `fill` supplies an opaque background for a material sheet.

| Instrument | Main controls and defaults |
| --- | --- |
| `fill` | Clean silhouette. `roughness` and `wavelength` gently displace its contour when desired. `grain` can interrupt coverage. |
| `stroke` | Filled pressure ribbon on an SVG centreline. `width` 2.5, `pressure` `{.68,1,.8}`, `taper` .16, `roughness` 0, `wavelength` 14, `boil` 0. |
| `graphite` | Repeated offset pressure deposits on the same paper tooth. `passes` 2, `width` 1.9, `roughness` .55, `taper` .09, `grain` .52, `opacity` .72, multiply blending. |
| `ink` | Pressure ribbon, broken pigment, and pools at ends and sharp turns. `width` 2.8, `roughness` .35, `taper` .19, `pool` .74, `scale` 1.3. |
| `paint` | Two staggered fields of tapered directional bristle marks. `angle` −32°, `scale` 5, `length` 45, `coverage` .77. `tint` supplies a second pigment. |
| `wash` | Uneven transparent pigment, paper sediment and edge accumulation from silhouette distance. `edge` .82, `scale` 20, `coverage` .77, `opacity` .78, multiply blending. Layer overlapping washes for glazes. |
| `hatch` | Tapered, slightly bowed runs clipped to the path. `angle` −32°, optional `cross_angle`, `spacing` 5, `length` 45, `width` 1.05, `density` .78. |
| `stipple` | Jittered dots with varied size and spacing. `spacing` 5, `width` 1.05, `density` .78. |
| `paper` | Fibres and broad tonal variation. `scale` 1.3, `grain` .52, `variation` .56, colour `#f5edda`. |

All layers accept `color` in `#RRGGBB` or `#RRGGBBAA`, `opacity` and `blend` (`normal`, `multiply`, `screen`). Textured instruments accept `grain` and `variation` from 0 to 1. Mixed-pigment layers accept an RGB `tint`. Pressure samples are spaced evenly along each contour, interpolated smoothly and wrap for closed strokes. Use 1–16 pressure values from 0 to 2. `taper` is the fraction at each open end from 0 to .5. Hold `wavelength` above the mark width for restrained contour drift. `roughness` and `boil` are displacement amplitudes in texels.

## Vector artwork and animation

Call `Art.stroke_path(path, options)` to get SVG fill geometry using the same pressure, taper, contour, seed and boil controls. Submit the result as a fill to `vector-assembly.compile`, `vxl.path` or a layered spatial material's `art`. Keep the original centreline and configuration editable. For art that zooms widely, use this route for smooth pressure contours and reserve textures for media detail.

Prepare two to four frame variants with `frame = 0, 1, ...` on the bake recipe or stroke options. Set nonzero `boil` only on desired contours. Select the retained variant with `Art.boil_frame(time, frameCount, fps)`. It defaults to three frames held at seven changes per second. The recipe keeps paper and pigment placement stable across the cycle. Composite the small moving overlay over one static background and use ordinary pose transforms for character movement.

## Cook and reuse

```luau
local rgba = Art.prepared_rgba("assets/cooked/leaf.vxc", 1, "seed=174", {"leaf.luau"}, 144, 128,
    function() return Art.bake({width=144,height=128,seed=174,layers=layers}) end)
local image = Art.image(144, 128, rgba)
-- With spatial-material and spatial-render declared:
local Material = require("spatial-material")
local finish = Material.bind(mesh, Material.sheet(144, 128, rgba), uv)
```

Build in `prepare()` in bounded steps. `prepared_rgba` checks the native Baker store before invoking the builder and records misses during baking. Supply all source files and a canonical string for any construction parameters. A prepared product holds straight row-major RGBA8. `image` retains a GPU-uploadable 2D copy and supports alpha. `material.sheet` supplies mipmapped colour on the 3D path and expects opaque art. Bind it once per mapping. Use `material.bake` and vector artwork when you also need authored relief, roughness or emission.

Default target sizes of 128–512 texels work well for individual objects. The bake limit is 1024 texels per axis, 512 layers, 512 KiB of SVG and bounded raster work. Live 2D images have a 32 MiB texel limit per VM and use the existing Lyon paint compositing path with bilinear sampling. Preparation is CPU-side. Washes approximate deposition and glazing within authored contours. For tile seams, author matching colours and marks across the UV boundary.

## Replacing a retained image

Call `image:replace(rgba)` between frames to copy a new full RGBA buffer of the original dimensions into the same image. This marks every tile for upload, preserves the handle and shares the replacement with all its users. It also recalculates premultiplied alpha. A mismatched byte length is rejected before writing. Keep independent handles where an earlier edition must stay visible.

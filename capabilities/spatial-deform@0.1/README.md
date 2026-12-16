# Retained 2D deformation

Pin `spatial-deform@0.1` with `runtime = "0.4"`. This adapter connects existing `deform@0.1` weighted contours to a retained spatial surface. Keep the contour and the game’s collision data on the CPU. Create the mesh once, then draw it with a new palette, model transform, material, or correction amplitude.

```luau
local deform = require("deform")
local gpuDeform = require("spatial-deform")
local spatial = require("spatial-render")

local contour = deform.new({
    {x = -18, y = 10, influences = {{bone = 1, weight = 1}}},
    {x = 0, y = -24, influences = {{bone = 2, weight = 1}}},
    {x = 18, y = 10, influences = {{bone = 1, weight = 1}}},
}, 1)
local layer = gpuDeform.mesh(contour)
local palette = {}
local model = gpuDeform.matrix(1, 0, 0, 1, 0, 0)

local function drawSurface(bones)
    gpuDeform.palette(bones, palette)
    spatial.draw(layer, model, {palette = palette, color = "#E89571"})
end
```

Call `drawSurface` inside `spatial.view`. Pass bind-to-pose 2D affines, such as those returned by the rig capability. `matrix` returns a column-major affine with optional depth. Its `out` parameter and the palette output allow tables to be reused.

The spatial adapter supports weighted bone indices from 1 through 128, matching the `spatial-render` skin palette limit. The CPU-only `deform` sampler can use larger positive indices; `spatial-deform.mesh` rejects those before preparing a GPU mesh.

The mesh samples the bind contour with Deform’s cubic interpolation. Between knots it blends neighboring skin weights linearly, with up to four positive influences per sample. This gives a continuous GPU-skinned approximation of the CPU contour. Supply flat xy deltas in `correction_knots` to sample a corrective shape whose amplitude is selected by `morph` at draw time. Colors are optional and indexed by sampled vertex.

The default triangulator handles a simple contour up to 256 sampled vertices. An artist can provide a one-based triangle list in `indices` for larger contours or for a topology tested against widely changing poses. Choose a triangulation that preserves the surface during the intended movements. Keep the CPU contour sampler for collision, Boolean operations or poses that need its exact spline.

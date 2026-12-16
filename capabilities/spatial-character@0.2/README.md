# Procedural spatial characters

Pin `spatial-character@0.2` with `runtime = "0.4"` to use this builder with [spatial-render@0.8](../spatial-render@0.8/README.md). The capability combines colored geometry into retained static or rigid-bone meshes and turns planar vector illustrations into depth-tested surfaces.

```luau
local character = require("spatial-character")
local spatial = require("spatial-render")

local body = character.builder()
body:box(1, 0, .40, 0, .56, .70, .46, "#D96254", .05)
body:box(2, 0, 1.025, 0, .64, .55, .58, "#E5AD88", .04)
local shell = body:mesh()

local eyes = character.builder()
local face = eyes:surface(2, {0, 1.025, .293}, {1, 0, 0}, {0, 1, 0})
face:ellipse("#292437", -.13, .04, .04, .075)
face:ellipse("#292437", .13, .04, .04, .075)
face:stroke("#292437", {-.085,-.115, 0,-.145, .085,-.115}, .028)
local smile = eyes:mesh()

local rig = character.rig({{}, {parent = 1, y = .76}})
local palette = {}
local styles = {palette = palette, light = .28}

local function drawCharacter(time, transform)
    rig:palette({{}, {yaw = .30 * math.sin(time * 2)}}, palette)
    spatial.draw(shell, transform, styles)
    spatial.draw(smile, transform, styles)
end
```

## Preparing a procedural mesh

For expensive or widely reused geometry, use `spatial-render`'s prepared mesh cache. Put the whole builder recipe inside the callback so a cache hit skips both geometry generation and native mesh construction.

```luau
local character = require("spatial-character")
local spatial = require("spatial-render")

local function buildShell()
    local body = character.builder()
    body:box(1, 0, .40, 0, .56, .70, .46, "#D96254", .05)
    body:box(2, 0, 1.025, 0, .64, .55, .58, "#E5AD88", .04)
    return body:mesh()
end

local shell, triangleCount, vertexCount = spatial.prepared_mesh(
    "assets/cooked/characters/example-shell.vxc",
    1,
    "body=0.56x0.70x0.46;head=0.64x0.55x0.58;colours=#D96254,#E5AD88",
    {"main.luau"},
    buildShell
)
```

Use a stable label, increase the recipe revision when its generation rules change, include every source file that affects the model, and keep the parameters string canonical. The returned mesh is reusable across instances; transforms and rig palettes remain live per draw. See the [prepared mesh guide](../../docs/BAKER.md#prepared-resources-in-a-project) for product keys and fallback behavior.

Create builders and meshes outside the draw loop. A builder takes model-space geometry and a one-based joint number. Each vertex follows one joint, keeping painted seams and angled edges crisp.

- `builder:box(bone, x, y, z, w, h, d, colors, bevel?)` creates a centered cuboid. Supply a color string or a palette with a required `base` and optional `front` (+Z), `back`, `side`, `top`, `bottom`, and `edge` colors. The bevel clips the four upright edges.
- `builder:polygon(bone, color, points)` takes a flat array of at least three XYZ points in convex boundary order. Concave art can be split into convex pieces.
- `builder:mesh()` creates a rigid-bone mesh. Pass `true` to produce an unskinned mesh for scenery or props with the same geometry and colors. Use ordinary instance transforms to position static models.
- `builder:surface(bone, origin, right, up)` establishes a model-space drawing plane with two basis vectors. Unit orthogonal bases preserve the proportions of the artwork. Positive depth moves the illustration along the cross product of right and up. Give each overlapping color a small depth offset to keep it visible.
- `surface:polygon(color, points, depth?)` takes a convex boundary as flat XY pairs. `surface:ellipse(color, x, y, rx, ry, depth?, sides?)` uses a polygon with ten sides by default. `surface:stroke(color, points, width, depth?)` makes a rounded polyline from flat XY pairs.
- `rig(joints)` accepts up to 128 joints. Define each bind pivot with optional `x`, `y`, and `z` in model space. A joint can name an earlier parent by index.
- `rig:palette(poses, out?)` populates column-major bind-to-pose transformations. Each pose can set local translation, yaw, pitch, roll, and scale as in `spatial.transform`. Rotation and scale act around the model-space bind pivot. Missing poses use the bind position. Reuse the output array between draws to keep its matrix allocations.

For expressions, create several meshes with illustrations bound to the same head joint. Each draw selects the expression and passes the same rig palette to the shell and the selected art. The face follows the head pose and is occluded naturally when the character turns away.

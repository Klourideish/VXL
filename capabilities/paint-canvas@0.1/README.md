# Paint Canvas

Pin `paint-canvas@0.1` with game API `0.4` and load it with `require("paint-canvas")`. Each `new` call creates independent opaque paper from 1 to 1024 texels per axis. Use `#RRGGBB` for ink and the initial paper colour. Coordinates are local to the paper, with the origin at the top left and pixel centres at half-integer coordinates.

```luau
local paint = require("paint-canvas")
local paper = paint.new(320, 240, "#FFF8E8", 32)
paper:shape("ellipse", 40, 30, 220, 170, 4, "#30283C")
paper:fill(100, 100, "#F8A65B")

local function draw()
    paper:draw(100, 100, 640, 480)
end
```

Edit in initialization or update, and call `draw` in `draw(alpha)` outside a spatial view. A draw uses the current 2D transform and clip and composes in order with vector art and spatial views. Frames with paint use Lyon composition, including when Vello is selected. Linear sampling scales the same paper everywhere without affecting its editing resolution.

`stroke` joins two samples with a round capsule. Pass the previous and current cursor positions every update to keep fast movements continuous. Pass the same point twice to stamp a dot. `shape` takes two opposing bounds and can draw a line, rectangle, ellipse, triangle or diamond. Set `filled` to use a solid interior. `polygon` fills the even-odd interior of a contour with up to 960 vertices, using one flat array of alternating x and y coordinates. `fill` replaces an exact-colour four-connected region. Paint with the paper colour to erase. `clear` restores the initial paper colour.

Mutations report whether any pixels changed. Group mutations into one undo step by calling `begin()` before the first and `commit()` after the last. Begin is idempotent. Idle mutations each form one undo step. A new committed edit discards redo. Undo and redo commit any active group first and return whether they applied a history step. `reset` restores the paper and drops its history while reusing the surface. A canvas defaults to 32 steps and accepts 0–64. Use zero for images that do not need history. Together, canvases in one VM may reserve up to 128 MiB for their pixel data and worst-case history.

`pixels()` copies the current paper into a row-major RGBA8 buffer. `load` imports opaque pixels in the same format and participates in history. `size()` returns the width and height. Export on demand for scoring, persistence or interchange. Editing tracks changed tiles and only retains original tiles touched by an undoable operation. GPU textures persist between frames. Changed tiles determine the bounds of the next upload, and unchanged frames reuse the existing pixels. Canvas textures and uploads are included in the existing surface residency and upload counters.

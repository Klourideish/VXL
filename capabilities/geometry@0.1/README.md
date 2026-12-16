# Geometry 0.1

Declare `geometry@0.1` in `capabilities` and load it with `require("geometry")`. A polygon holds alternating `x` and `y` numbers. Return values from Boolean operations are arrays of contours, including any holes. Contour winding preserves those holes when drawn through `vxl.path`.

```lua
local geometry = require("geometry")
local field = geometry.flatten("M30 20H270V160H30Z")
local cutout = {{ 110, 70, 170, 70, 170, 110, 110, 110 }}
local floor = geometry.boolean("difference", field, cutout)
local drawable = geometry.to_svg(floor)

-- In update, test the same geometry used to draw the floor.
local overFloor = geometry.contains(floor, player.x, player.y)
-- In draw
vxl.path(drawable, "#55D2CA")
```

`contains` includes boundary points and uses even-odd filling. `signed_area` sums the oriented contours, and `bounds` returns `nil` for an empty shape. `flatten` requires closed paths and defaults to a tolerance of 0.5 logical units. Clipper2 operations quantize coordinates to 0.001 units. Each result supports up to 64 contours and 960 vertices.

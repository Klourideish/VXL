# Perspective vector views

Set `runtime = "0.2"` and `capabilities = ["perspective@0.1"]`, then load `require("perspective")`. This capability converts freely positioned vector surfaces into canvas polygons. It also supports screen picking, spatial markers, and lines that cross the near plane.

World axes are X right, Y up, and Z forward at the default orientation. Set `yaw` to turn toward positive X, `pitch` to look up, and `roll` to tilt the camera's right axis up. Angles use radians. The camera looks along its positive Z axis, and depth increases away from the camera. `fov_y` defaults to `math.pi / 3` and `near` to `0.5` world units. The projection center defaults to the viewport midpoint. Override `center_x` and `center_y` in canvas coordinates to frame a scene off-axis.

This example draws two faces of a bridge deck. Each face supplies a flat array of XYZ triples in winding order. A second viewport can maintain its own camera, projection buffers, and view settings while sharing the bridge's world coordinates.

```luau
local perspective = require("perspective")
local faces = {
    {world = {-8,0,20, 8,0,20, 8,0,38, -8,0,38}, fill = "#86B2A4", pixels = {}},
    {world = {-8,-2,20, 8,-2,20, 8,0,20, -8,0,20}, fill = "#436468", pixels = {}},
}
local cameraVertices = {}
local queue = {}
local view

local function draw(_alpha)
    vxl.clear("#172836")
    local width, height = vxl.canvas_size()
    view = perspective.camera({x = -4, y = 7, z = 2, width = width, height = height,
        yaw = 0.08, pitch = -0.1, near = 1}, view)

    table.clear(queue)
    for _, face in faces do
        for i = 1, #face.world, 3 do
            cameraVertices[i], cameraVertices[i + 1], cameraVertices[i + 2] =
                perspective.to_camera(view, face.world[i], face.world[i + 1], face.world[i + 2])
        end
        face.depth = perspective.project_polygon(view, cameraVertices, face.pixels)
        if face.depth then table.insert(queue, face) end
    end
    table.sort(queue, function(a, b) return a.depth > b.depth end)
    for _, face in queue do vxl.polygon(face.pixels, face.fill) end
end

return {update = function() end, draw = draw}
```

- `to_camera` and `to_world` transform a point between the two coordinate systems. `project` takes a world point. `project_camera` takes a camera-space point. Points behind the near plane return `nil, nil, depth`. Visible points return canvas X, canvas Y, and depth, including points outside the viewport.
- `project_polygon` takes a camera-space contour and writes flat XY pairs to the supplied array. It clips against the near plane and the viewport, retaining winding order for convex faces. Prefer convex faces or split a concave shape into simpler pieces, since clipping a concave face may create disconnected regions. The function clears the output and returns `nil` for a culled face. A visible face returns mean depth after near clipping and before viewport clipping. Draw non-intersecting faces far to near. Split interacting surfaces where the average-depth order becomes ambiguous.
- `clip_segment` returns camera-space XYZ endpoints after clipping against the near plane, or a `nil` first value when both endpoints are behind that plane. Project them with `project_camera`. Use `vxl.clip` for viewport clipping of lines and other canvas drawing.
- `screen_ray` returns a normalized world-space direction originating from the camera position. Intersect it with the surfaces of interest for picking.
- Pass a previously allocated camera back to `camera` to update it in place. Keep one camera per view and reuse dense input and output arrays. The camera owns polygon clipping scratch storage. If you share a transform buffer between faces with different vertex counts, clear it before each face.

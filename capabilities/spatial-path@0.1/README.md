# Spatial paths 0.1

Pin `spatial-path@0.1` and use `require("spatial-path")`. This Luau capability works on VXL runtime 0.1 and later.

`new(points, resolution?)` constructs a centripetal Catmull–Rom spline through ordered `{x, y, z}` points. Use at least two finite points with distinct neighbours. The path has a `length` in world units. Construction bakes a distance lookup table with 24 subdivisions per control span by default. Use an integer from 4 through 128 to tune the precision and construction cost. Build a path once and share it between the simulation, camera and retained mesh construction.

`sample(path, distance)` returns `x, y, z, tx, ty, tz`. Distance is clamped to the path endpoints. The last three results are a unit tangent in the direction of increasing distance. Sampling uses a binary search and evaluates the spline without allocating tables. Distance and speed are approximate because the lookup table measures short chords along the curve.

`project(path, x, y, z, start_distance?, end_distance?)` returns the estimated nearest distance along the path and the separation in world units. It considers the baked chords inside the supplied range. The range defaults to the whole path and is clamped to its endpoints. Keep the range near the last known distance when following a route that crosses or doubles back on itself.

```luau
local path = require("spatial-path")

local rail = path.new({{0, 2, 0}, {14, 2, 4}, {24, 6, 15}, {36, 6, 12}})
local station = 0

local function advance(dt)
    station = math.min(rail.length, station + 12 * dt)
    local x, y, z, tx, ty, tz = path.sample(rail, station)
    return x, y, z, math.atan2(tx, tz), math.asin(ty)
end

local function recover(x, y, z)
    local nearest, gap = path.project(rail, x, y, z, station - 4, station + 4)
    if gap <= 2 then station = nearest end
end
```

Route junctions, branch selection, collision and surface orientation can use the same distances. Their rules belong to the game.

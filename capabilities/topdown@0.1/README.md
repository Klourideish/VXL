# Top-down collision 0.1

Declare `topdown` in your manifest and load it with `require("topdown")`. The provider requires game API `0.2` or later. Each solid is an axis-aligned rectangle with a top-left `x` and `y`, positive `w` and `h`, and an optional `enabled` flag. Values returned as hits are the original entries, so they can carry authored tags.

```luau
local topdown = require("topdown")
local walls = {{x = 260, y = 80, w = 28, h = 320}}
local x, y = topdown.move(220, 200, 60, 20, 12, 10, walls)
local fraction, wall = topdown.cast(x, y, 200, -40, walls)
local impactX, impactY = x + fraction * 200, y - fraction * 40
```

`move` sweeps a centered box along X and then Y to slide along walls. Its third and fourth results identify the collider hit on each axis. Start the body clear of solids. Resolve room bounds, dynamic pushing and contact policy in the game. With many solids, `spatial` can narrow down the candidates first. [Spatial queries](../spatial@0.2/README.md)

`cast` returns the first hit fraction from 0 to 1, and the hit collider. A miss returns `1, nil`, and an origin inside a solid returns fraction 0. Optional nonnegative padding expands each side of every solid for a thicker cast. The padding uses square corners. Share the solid list between movement and casts when they follow the same collision rules.

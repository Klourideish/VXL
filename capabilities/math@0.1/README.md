# Scalar math

Pin `math@0.1` and use `require("math")` for reusable scalar movement and interpolation.

```luau
local scalar = require("math")
local targetX = scalar.clamp(pointerX, 40, 1240)
local x = scalar.approach(previousX, targetX, 360 * dt)
local displayedX = scalar.lerp(previousX, x, alpha)
```

`approach` moves toward the target by at most the supplied nonnegative amount. `lerp` accepts a fraction outside `[0, 1]` for extrapolation.

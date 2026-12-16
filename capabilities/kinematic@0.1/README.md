# Kinematic platform movement

Declare `kinematic@0.1` and use `require("kinematic")`. The character origin is the midpoint of its feet, with increasing y pointing down. Collider coordinates describe the top-left corner. A collider with `h > 0` is solid unless `one_way` is true. A collider without height acts as a one-way top. `enabled = false` skips the collider, so gates and platforms can change without rebuilding the list.

```luau
local motion = require("kinematic")
local assist = {coyote = .1, buffer = .12}
local platforms = {{x = 40, y = 420, w = 400}, {x = 650, y = 200, w = 30, h = 300}}
local p = {x = 120, y = 420, vx = 0, vy = 0, coyote = 0, buffer = 0, grounded = true}
local support = nil

local function update(dt)
    p.x, p.y = motion.carry(p.x, p.y, support)
    p.coyote, p.buffer = motion.jump_timers(
        p.coyote, p.buffer, p.grounded, vxl.pressed(1, "a"), dt, assist)
    if p.coyote > 0 and p.buffer > 0 then
        p.vy, p.coyote, p.buffer = -650, 0, 0
    end
    p.vx = vxl.axis(1, "x") * 300
    p.vy = math.min(720, p.vy + 1800 * dt)
    local nextX, wall = motion.sweep_x(p.x, p.y, p.x + p.vx * dt, 12, 34, platforms)
    local nextY, contact, ceiling = motion.sweep_y(nextX, p.y, p.y + p.vy * dt, 12, 34, platforms, nil, support)
    p.x, p.y = nextX, nextY
    if wall then p.vx = 0 end
    if contact then p.vy = 0 end
    p.grounded = contact ~= nil and not ceiling
    support = if p.grounded then contact else nil
end
```

`sweep_x` checks solid sides at the supplied height. `sweep_y` checks top and ceiling contacts at the resolved horizontal position. Both return the resolved axis and the original collider entry, including any game fields. The vertical result also includes a ceiling flag. Set a small `skin` when contact rounding needs tolerance. Edge-only overlap has no support. Sweeps expect a valid starting position and rectangles of stable dimensions.

For moving platforms, sample their previous and current positions into `previous_x`, `previous_y`, `x`, and `y` before stepping the character. Carry preserves the rider’s local offset while the previous support remains enabled. The vertical sweep uses relative vertical motion so a rising platform can catch a character. Pass the support to `sweep_y` as `carried` if its displacement was already applied to the feet. Sweep carry displacement against nearby walls when levels allow platforms to push riders into them.

The caller owns velocity, world queries, stable support IDs for reload, and policies such as drop-through, springs, gliding, or dash. For short hops, call `cut_jump(vy, held, can_cut, release_speed)` while a jump can still be shortened. It returns the new velocity and whether the cut remains available.

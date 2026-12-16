# Emission

Declare `emission@0.1` in a project with `runtime = "0.2"`. The vectors and timing can be shared while hit shapes, damage, projectile motion and artwork stay with the game.

```luau
local emission = require("emission")

emission.fan(aimAngle, 5, 0.18, function(angle)
    spawnProjectile(muzzleX, muzzleY, angle)
end)

local function eventTime(event) return event.time end
cursor = emission.due(events, cursor, elapsed, eventTime, spawnWave)
```

Angles are radians. A fan is centred on its aim, including even counts. A ring starts at its phase. Both callbacks receive a zero-based index for pattern gaps or alternating payloads. Schedules are ordered by time and take a one-based cursor. Keep the cursor in game state. Omit the limit to catch up on all due events, or set it to one to space overdue events across ticks.

`burst` appends particles with position, velocity, remaining life and initial duration. Supply a seeded random function for replay, and optionally a decorator that returns the particle with game fields such as colour. `limit` caps the destination count. Speed and duration floors are multipliers in `[0, 1]` and default to one. `advance` swap-removes expired particles, integrates surviving positions, and multiplies their velocity by the optional per-step retention. Keep ordered particles in a separate list if paint order is part of their visual design.

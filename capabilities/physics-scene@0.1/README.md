# Reloadable physics scenes

Declare `physics-scene@0.1` and runtime `0.4`. The capability resolves `physics@0.3`. Assign stable string tags to bodies and constraints. A native numeric handle belongs to its current world.

```luau
local physicsScene = require("physics-scene")
local game = state or {}
local scene
if game.physics then
    scene = physicsScene.restore(game.physics)
else
    scene = physicsScene.new({gravity_y = 700})
    physicsScene.add_body(scene, "post", {shape = "circle", mode = "fixed", x = 320, y = 180, radius = 8})
    physicsScene.add_body(scene, "cargo", {shape = "box", x = 400, y = 240, w = 32, h = 28})
    physicsScene.add_joint(scene, "strap", {
        kind = "spring", a = "post", b = "cargo", length = 60, stiffness = 120, damping = 14,
        options = {bx = -12, max_length = 120},
    })
end

local function update()
    scene.world:step()
    if vxl.pressed(1, "a") then
        game.physics = physicsScene.capture(scene)
    end
end
```

- Cache handles for game objects or use `body(scene, tag)` and `joint(scene, tag)` to look them up. Use `scene.world` for fixed steps, queries, forces, and motion.
- Add and remove scene bodies and joints through the capability so its tag registry stays current. Removing a body also removes attached joint tags. A pin takes body-local `ax`, `ay`, `bx`, and `by`, defaulting to zero. A spring takes the native spring options.
- `capture` saves world options, body definitions, current poses and velocities, and joint definitions in creation order as plain data. `restore` creates a fresh native world with fresh handles. Forces, pending kinematic targets, sleep and solver contact state are transient. Reapply gameplay forces and targets on update.
- Capture at a checkpoint, immediately before a deliberate reload, or wherever the game exports its current state. If the game already tracks its own poses and attachments, rebuild through `add_body` and `add_joint` from that data, as Slackwater does.

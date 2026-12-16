# Combat timing

Declare `combat-clock@0.1` and use `require("combat-clock")`. All values are seconds. Store timers and buffered action data in ordinary game state to preserve them across reloads. The game decides where to apply hitstop, how to prioritise actions, what grants a cancel, and which update systems keep ticking while the match is frozen.

```luau
local clock = require("combat-clock")
local state = {freeze = 0, buffer = 0, age = 0, queued = nil, canCancel = false}
local first, last, total = .08, .16, .35

local function update(dt, requestedAction)
    state.buffer = clock.update_buffer(state.buffer, requestedAction ~= nil, .12, dt)
    if requestedAction then state.queued = requestedAction end
    local frozen
    state.freeze, frozen = clock.hitstop(state.freeze, dt)
    if frozen then return end

    local previous = state.age
    state.age += dt
    local phase = clock.phase(state.age, first, last, total)
    if state.canCancel and clock.cancel_ready(state.age, last, total, state.buffer) then
        beginAction(state.queued)
        state.age, state.buffer, state.canCancel = 0, 0, false
    elseif phase == "active" then
        if clock.crossed(previous, state.age, first) then playSwingCue() end
        local hit = testContact()
        if hit then
            state.canCancel = true
            state.freeze = math.max(state.freeze, hit.pause)
        end
    end
end
```

Action presses refresh the requested buffer duration. A consume clears that timer. The default active interval includes its start and excludes its end. Pass `true` to `phase` to include the end when it precedes the move’s total duration. A cancel window always includes its start and excludes its end. Hitstop returns a freeze flag for the entire tick if the previous timer was positive, including the last tick that reduced it to zero.

# Progress

Declare `progress@0.1` in a project with `runtime = "0.2"`. Keep rules about when to save, reward or unlock a stage in the game. The module works with plain data suitable for inspection or reload.

```luau
local progress = require("progress")
local codec = progress.json(1)
local saved, errorMessage = progress.read({cleared = {}, camps = {}, items = 0}, codec)

local function lightCamp(ordinal)
    if progress.checkpoint(saved.camps, "grove", ordinal) then
        return progress.write(saved, codec) -- call from update
    end
    return true
end

local function unlockSummit()
    return progress.unlocked(saved.cleared, {"grove", "quarry"})
end
```

Pass a migration and validation callback to `json` when older or player-edited saves need cleanup. It receives the decoded data and saved schema and returns usable data, or `nil` with an error. Supply a custom `{decode, encode}` codec to keep an existing file format. Loomward retains its original text save format this way.

`checkpoint` advances a named stage to a larger ordinal and reports a change. `has`, `collect`, and `count` track up to 32 stable collectible slots per mask. `charge` takes a normalized current value, whether the interaction is active, elapsed seconds, seconds to charge, and inactive decay per second. It reports the next value and a rising completion edge. The caller chooses whether to latch or reset it.

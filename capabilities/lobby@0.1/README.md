# Local lobby and team roster

Declare `lobby@0.1` with runtime `0.2` or later. Keep the dense boolean membership array in game state. A slot is a VXL player identity. The platform handles physical devices and remapping.

```luau
local lobby = require("lobby")
local joined = lobby.new(8, 1)
local controls = {locked_slot = 1}
local teams = {teams = 2, minimum_per_team = 2}

local function updateLobby()
    local starter = lobby.poll(joined, vxl.pressed, controls, function(slot, active)
        if active then vxl.sound(400 + 30 * slot, 0.1) end
    end)
    if starter then
        local roster = lobby.roster(joined, teams)
        -- Use member.team and member.lane to pick game-owned starting positions.
        return roster
    end
end
```

- `new(slots, initial_slot?)` allocates 1–8 slots and can prejoin one. `locked_slot` in `poll` prevents that slot from leaving.
- `poll` uses `a`, `b`, and `start` by default. Override them with `join`, `leave`, and `start`. Membership changes run in ascending slot order, before Start is checked. The first joined slot pressing Start is returned. Your game decides when to enter or leave the lobby.
- `roster` assigns humans in ascending slot order, rotating through teams. Bots fill the per-team minimum, and by default complete the last row for equal team sizes. Set `fill_even = false` to leave an incomplete row. Each member has `slot`, `team`, `lane` and `bot`. Bot slots are `0`. Keep that roster for the duration of the match.

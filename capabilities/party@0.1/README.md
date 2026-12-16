# Party

Pin `party@0.1` with `runtime = "0.2"`. Party depends on `lobby@0.1`, which handles collecting local join presses. All Party records are plain Luau data and can live in the game's exported state.

```luau
local lobby = require("lobby")
local party = require("party")

local joined = lobby.new(8, 1)
-- Poll joined in a setup screen, then lock the roster for this session.
local session = party.new(party.allocate(joined, 4), 516)
party.schedule(session, {"boat-race", "sign-puzzle", "ring-toss"}, 3)
local id = assert(party.next_event(session))
local round = party.begin_round(session, id, 25, "ffa")

-- Advance once per fixed tick. Initialize and draw the scene through game code.
local phase = party.advance(round, 1 / 120, true)
-- When phase is "playing", update your scene and decide when and how it finishes.
-- party.settle(session, {10, 8, 8, 3})
```

- `allocate` preserves one-based player identities and physical human slots. It grows the requested field up to the highest active slot and fills holes with CPU participants. A CPU has `slot = 0`.
- `schedule` uses a seeded shuffle without repeats within a deal. Longer schedules redeal the full set and avoid adjacent duplicates when there is more than one ID. `shuffle` returns a copy for other uses.
- `begin_round` assigns roles while preserving participants and totals. The `team` format has two numbered crews and alternates partnerships. The `asymmetric` format rotates a single lead in team 1 against the field in team 2. Games may author different role assignments.
- `advance` accepts readiness for the introduction, runs a three-second countdown by default, and clamps elapsed play to the duration. Pass a custom countdown, including zero, to `begin_round`. The scene can finish early.
- `rank` ranks higher values first and preserves shared placements for ties. `settle` records the placements, awards points atomically and produces results only once per round. Its optional award callback receives the placement, format, field size and whether the entire field tied. A round winner earns a win unless the entire field tied.

Games decide how they display, enter, pause and leave scenes. Keep local controls, physics, assets, scoring units and persistence policies with each game. For a team score, supply the same value for each member of that team.

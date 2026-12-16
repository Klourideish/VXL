# Rhythm chart

Pin `rhythm-chart@0.1` (Luau, `runtime = "0.3"`, depends on [beatmap](../beatmap@0.1/README.md)). It turns a musical analysis, usually from [music-library](../music-library@0.1/README.md), into choreography for any lane vocabulary: arrows, drum pads, dance moves or physical gestures. The game describes its lanes and what it costs a player to move between them; the module decides when notes fall and which lane each uses. It never plays audio and never judges input.

```luau
local Chart = require("rhythm-chart")
local result = Chart.generate(analysis, {
    lanes = {{id = 1, accent = .4, mirror = 2}, {id = 2, accent = .4, mirror = 1}, {id = 3, accent = .9, level = .5}},
    transition = function(previous, nextLane, gap, difficulty)
        if previous.id == nextLane.id and gap < .5 then return nil end   -- forbidden
        return if previous.id == nextLane.id then .5 else 0              -- cost
    end,
    difficulty = .5, hold = {lane = 9, count = 2, minBeats = 4, maxBeats = 8},
    pause = function() end,   -- optional cooperative yield point
})
local text = Chart.encode(result)                      -- VXLCHART text for caching
local again = Chart.decode(text, 9, analysis.duration, 9, analysis.period)
```

`generate(analysis, options)` returns `{notes = {{t, lane, beat, accent}}, holds = {{t0, t1, lane, pulses}}, stats}`.

- **Rhythm.** Bars are filled from beats, then off-beats on harder settings, weighted by beat strength and the section's energy. `density` (notes per beat at full energy), `minGap` (seconds) and `halves` override the defaults derived from `difficulty` 0–1. Quiet sections thin out; choruses and drops fill in. Repeated sections reuse the same rhythm.
- **Lanes.** A per-phrase beam search picks lanes, minimising the game's `transition(previous, next, gap, difficulty)` cost (return `nil` to forbid a move in that gap) plus penalties for monotony, accent mismatch (`accent` 0–1 is how emphatic the lane feels) and lane `weight`. Lanes whose `level` exceeds the difficulty are left out, so new moves can be introduced gradually. Repeated phrases keep their choreography, and the third bar of a phrase favours mirroring the first (`mirror` names the opposite lane).
- **Holds.** With `hold = {lane, minBeats, maxBeats, count, prepare}` the chart reserves sustained sequences, preferring the lift into a chorus or drop, with `prepare` beats of clear space before each. `pulses` are the beats inside, for per-beat scoring.
- **Determinism.** The same analysis, options and `seed` give the same chart.
- **Long songs.** Generation takes tens to a few hundred milliseconds. Run it inside a coroutine and yield from `pause` when your frame slice is spent, as Beat Reflex does, to stay within the per-update script budget.
- **Cache.** `encode` writes notes and hold pulses as `VXLCHART` lane rows; `decode(text, laneCount, duration, holdLane, period)` regroups the hold lane's rows into holds. Store the text with `music-library.store`.

# Beatmaps

Pin `beatmap@0.1` with `runtime = "0.3"`. Times are integer milliseconds of source audio in the text formats and seconds in Luau. Paths, catalog structure, difficulty, lane meaning, judgement and visuals belong to the game.

### Lane chart

Use UTF-8 text with tabs between fields. `VXLCHART` and `1` form the first row. Each following row contains time and a one-based lane. Order by time, then lane. A chord uses several rows at the same time. The parser rejects duplicate notes, out-of-range lanes and notes outside the supplied duration. Files may use LF or CRLF. A header by itself is a blank chart. The maximum is 10,000 notes per chart.

```text
VXLCHART	1
750	2
1250	1
1250	4
```

### Beat and section grid

`VXLBEAT` and `1` form the first row. `B` rows contain the beat time and a strength from 0 to 1. `S` rows contain the section start time and a display label. Keep each marker kind in strictly increasing order. The two kinds may be interleaved and may share a time. Actual beat timestamps can reflect tempo changes and measured drift.

```text
VXLBEAT	1
S	250	Intro
B	250	0.40
B	750	0.92
B	1250	0.61
```

```luau
local map = require("beatmap")
local notes = assert(map.chart(vxl.asset_text("assets/set.chart"), 4, 120))
local grid = assert(map.grid(vxl.asset_text("assets/set.beat"), 120))
local phase, strength, beatIndex = map.phase(grid.beats, 1.1, 0.5)
local firstVisible = map.lower_bound(notes, 1.1)
local editedText = map.encode(notes)
```

`phase` returns the fractional progress to the next beat, the last beat strength, and a one-based beat index inside the array. It extrapolates using the supplied fallback period at either end and can return an index outside the array there. `lower_bound` returns the first index at or after a time, or array length plus one. Pass sorted, unique notes to `encode`.

# Spatial queries

Use `require("spatial")` for local point and rectangular queries on any two axes. A point has zero width and height. The query includes touching boundaries and returns each matching entry once. Call `clear` to rebuild a grid while keeping the same reference.

```lua
local Spatial = require("spatial")
local grid = Spatial.new(32)
Spatial.insert(grid, 12, 8, 0, 0, "collectible")
Spatial.insert(grid, 40, 4, 16, 12, "door")
local nearby = Spatial.query(grid, 0, 0, 32, 32)
```

Pass a result table when reusing query storage. Query order depends on the cells visited. Sort the result if a rule needs a specific order. Choose a cell size near the scale of typical entries and queries. Each entry may span up to 65,536 cells.

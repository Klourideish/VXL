# Level regions 0.1

Pin `level-regions@0.1` with runtime 0.2 or later. Pass ordered definitions with `length`, optional `rise`, and optional `checkpoint` to `compile`. It returns continuous world boundaries and a separate index of checkpoint regions. `locate(level, x)` finds the owning region in logarithmic time and clamps positions beyond the route to its first or last region. A position exactly on an interior boundary belongs to the next region.

Use one `signals()` bus per logical level. `write` returns whether a value changed. `read` defaults to false for an unknown channel, and `snapshot` returns plain data you can save or pass back to `signals` when restoring a level. Simulation can tick producers and consumers at arbitrary distances. Neither operation takes a camera or visibility state.

Collective Nonsense compiles its terrain, collision, machinery, props, checkpoint spawns and clocked activities from the same region list. The game's systems own simulation order, rules and content. The capability never loads, discards or stops updating the game objects in a region.

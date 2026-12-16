# world-stream@0.1

With M0.33, `W.window` accepts an optional `forecast` on each observer. Supply an absolute one-based cell in the same grid as `region`. Only the centre of that observer's `prefetch` square changes. All other radii still follow the real cell and pins remain authoritative. Omit the field for the original centred policy. Start with one cell of forward anticipation, clamp x and y independently before flattening and invalidate a prediction on reversal or teleport. Reissue demand when it changes. Compare `world.bytes_read`, `world.late` and `world.wait_us` over identical routes. A narrower forecast can save reads and still miss a sharp turn. Keep the resident set adequate for interaction.

Optional native provider of `world.regions@1` for runtime 0.4. Pair a small embedded directory descriptor with a seekable immutable sidecar. Use one stream per VM, with separate visible, resident, gameplay, physics, handover and lookahead sets. Keep authoritative state changes in update.

```luau
local W = require("world-stream")
local s = W.open()
s:plan({visible={1,2}, gameplay={1}, physics={1}, prefetch={3}})
local changes = s:commit()
for _,id in changes.entered do
    local payload = s:page(id)
    -- Read game-defined fields and attach shared prepared resources here.
end
```

The commit barrier waits only for required data and returns sorted transitions. Never branch gameplay on worker status. Explicitly checkpoint sparse edits and flush when durable acknowledgement matters.

See [Streaming worlds](../../docs/STREAMING.md) for authoring, capacities, group handover, coordinates and persistence. The [pack author](../../tools/world_pack.py) uses only Python’s standard library.

## Scheduled simulation and streamed resources

VXL adds W.window, absolute plan deadlines, track, members, wake, restore_clock and advance on the same stream. Full simulation follows physics or explicit urgency, intermittent simulation follows gameplay and a sleeping ID can still receive its alarm. Each due row contains stable ID, elapsed ticks, tier and alarm flag in order. Apply changes once in update. patch preflights dense edits. try_checkpoint defers if the previous disk writer is busy.

Grouped sidecars expose page, mesh and finish slots. Use the spatial providers for binding and drawing. Only committed IDs can issue handles. Drop actor and scene references when no longer needed. See [World scale and simulation](../../docs/WORLD.md) for examples and lifetimes.

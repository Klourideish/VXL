# Paint Stream

Use `paint-stream@0.1` with retained Paint Canvas and the [Pocket inking transport](../companion@0.3/README.md). Each stream belongs to a single private surface. The stream receives batches validated against the scene dimensions and palette by Companion.

```luau
local strokes = require("paint-stream")
local stream = strokes.new(canvas, "#FFF7E6", palette)
local accepted, sealed = stream:apply(event.seq, event.ops)
room:ink_ack(event.player_id, event.surface, accepted)
```

`apply` accepts the next one-based sequence and returns the last applied sequence. Duplicates leave the canvas unchanged. Submit closes an open brush action and seals edits. `seal()` freezes a stream at a host-controlled deadline. `after(sequence)` returns consecutive edits in one response, its final sequence and a flag indicating the end of the journal. Route the response only to the same authenticated owner.

The stream groups one continuous brush gesture into one undo step. Send the end of a stroke before another kind of edit. A batch that breaks this order is refused as a whole. The packed journal is bounded to 9,000 messages and 32,000 operations per surface. Start a new stream with a new surface ID when beginning another drawing. The host can keep the old canvas to reveal it later.

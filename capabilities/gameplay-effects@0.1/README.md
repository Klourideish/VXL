# Gameplay effects 0.1

Pin `gameplay-effects@0.1` on game API 0.4 and load it with `require("gameplay-effects")`. Each engine owns a status registry and effects clock for game-provided targets. The game supplies events, validates actions, updates its own resources and chooses the presentation. The module can run independently of Deckcraft, card games, the renderer and Character Emotion.

```luau
local Effects = require("gameplay-effects")

local function newStatusEngine(restore)
    return Effects.new({
        regeneration = {
            duration = 4, period = 1, stacking = "add", cap = 3,
            triggers = {
                tick = function(ctx)
                    restore(ctx.effect.target, 2 * ctx.effect.stacks)
                end,
            },
        },
        ward = {
            duration = 2, charges = 1, priority = 10,
            modifiers = {guard = {add = 7}},
            triggers = {
                hit = {consume = 1, act = function(ctx)
                    ctx.emit(ctx.effect.target, "ward-spent", {source = ctx.effect.source})
                end},
            },
        },
    })
end
```

| Function | Contract |
| --- | --- |
| `new(definitions, options?)` | Accepts a table keyed by stable effect ID. Options include `maxEffects`, `budget`, `maxDepth` and `resistance(target, id, options)`. |
| `apply(engine, target, id, options?)` | Returns a snapshot or failure reason, followed by the work report. A target is a stable string or number. Options can override `duration`, `charges`, `stacks`, `power`, `source` and `resistance`. |
| `remove(engine, target, id, reason?)` | Returns whether the active row was removed, followed by an empty error slot and the work report. |
| `event(engine, target, name, payload?)` | Dispatches a game event to the selected target. Pass nil to dispatch to all active targets. Returns the work report. |
| `step(engine, ticks)` | Advances the integer clock. Positive ticks represent any authoritative unit the game defines, such as a fixed update or encounter beat. Returns the work report. |
| `list(engine, target?)` | Reads ordered copies of active rows. Snapshots include ID, target, source, stacks, power, remaining charges, expiration tick and insertion serial. |
| `stat(engine, target, key, base, context?)` | Aggregates the active modifiers for a game-owned statistic. |

## Stacking and resistance

Each target has one active row per effect ID. Reapplication refreshes its expiry with the supplied duration. An omitted duration runs until the game removes or spends the effect.

| Policy | Reapplication |
| --- | --- |
| `refresh` | Preserves the higher potency and charge count. Leaves the periodic phase in place. |
| `replace` | Replaces potency, stacks, source and charges. Restarts the periodic phase. |
| `add` | Adds stacks up to `cap`, uses the higher potency and adds charges up to 128. |
| `multiply` | Uses the same bounded stacking as `add`. For multiplicative modifiers, each active stack contributes its factor independently. |

Resistance between 0 and 1 attenuates potency. A resistance of 1 vetoes the application. A definition can also supply `when(target, options)` as an admission condition. The game can evaluate immunity, relationships and affinity in that condition or in the engine resistance callback.

For `stat`, the highest-priority `replace` establishes a base when present. The engine sums `add` terms and applies the product of `multiply` factors to the result. Potency scales additive terms and scales each factor's distance from 1. The engine intersects compatible `min` and `max` bounds in priority order. Conditional modifiers accept `when(effectSnapshot, context)`. Read the modifier before spending its charge if a defence or action needs the current value.

## Ordering and limits

At a given dispatch, higher `priority` runs first. Rows with equal priority use original insertion order. Periodic and expiry deadlines advance in chronological order. At a row's expiration deadline, its `expire` callback takes precedence over its periodic callback. The periodic cadence uses `period` and the reserved event `tick`. Other reserved events are `apply`, `remove` and `expire`.

A trigger is a callback or a record with `act(ctx)`, optional `when(ctx)` and optional `consume`. A successful trigger spends its configured charge count. Reaching zero removes the row unless `retainWhenSpent` is enabled. `ctx.effect` is a copy, `ctx.tick` is the clock and `ctx.payload` is game-owned event data.

Inside a trigger, schedule further work through `ctx.emit(target, name, payload)`, `ctx.apply(target, id, options)` and `ctx.remove(target, id, reason)`. These commands are processed FIFO after the current dispatch. The engine refuses reentrant commands on the engine itself. Work, depth and active-row caps keep nested combinations bounded. Each operation reports `handled`, `dropped` and `tick`. Large clock advances can skip overdue callbacks when the work cap is exhausted. The clock and expirations still advance to the requested tick. Keep authoritative updates on fixed simulation ticks for replay consistency.

The active registry describes rules. Map effects or events to vector glyphs, sound, particles and Character Emotion responses in the presentation layer. Hosts can render the same effect on a card, object, projected 3D anchor or interface element.

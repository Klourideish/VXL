# Character Emotion 0.2

A seeded presentation actor for characters that notice their surroundings, remember a scare, shift their weight, look at a companion or let relief interrupt an anxious fidget. The actor supplies expression weights, attention and gesture envelopes. The character rig assigns the movements and the host owns input, contacts, locomotion and queries.

Declare `character-emotion` or `character-emotion@0.2` and require `character-emotion`. The module has no asset or native dependencies.

```luau
local Emotion = require("character-emotion")
local actor = Emotion.new({temperament="determined", frequency=.85, duration=1.15}, 21)

-- A game can scan on a slower clock than the expression update.
local context = {moving=0, load=0, uncertainty=.13, intensity=1}
local function update(dt, observer, visibleCandidates, attentionTargets)
    context.observer = observer
    context.candidates = visibleCandidates
    context.targets = attentionTargets
    local s = Emotion.step(actor, dt, context)
    local shift = s.actions.shift * s.actionSides.shift
    local tremor = s.actions.shiver * math.sin(s.actionPhases.shiver * 44)
    return s.weights, s.gazeX, s.gazeY, s.gazeZ, shift, tremor
end
```

### What enters the actor

| Input | Meaning |
| --- | --- |
| `context.observer` | World position `x/y/z`, optional velocity `vx/vy/vz`, forward `fx/fy/fz` (defaults to +Z), `sight` in metres and full `fov` in radians. Optional `visible(target)` performs host line-of-sight testing. |
| `context.targets` | Dense ordered list of nearby potential interests. Each has a stable string or numeric `id`, world `x/y/z`, and optional `kind` (`companion`, `object`, `hazard` or `scenery`), `interest` from 0–1, `visible` and `perceived`. Positions use metres. |
| Perceived companion | Set `kind="companion"`. Optional `distress` and `excitement` are visible social cues from 0–1, supplied by the host. For example, transmit a visible panic posture through `distress`. The actor has no access to another actor's private state. |
| `context.candidates` | Nearby moving bodies considered for trajectory, contact urgency and near-miss prediction. Supply a stable `id`, world position and velocity, and optional radius, mass, `visible` and `perceived` flags. A false flag withdraws a body before its coordinates are read. |
| `load`, `tension`, `fall`, `acceleration`, `moving`, `uncertainty` | Continuous self-perception from 0–1. Heavy carrying and locomotion suppress actions that require idle hands. Sustained load builds fatigue. |
| `context.intensity` | Smoothed live presentation gain from 0–2, multiplied by the actor's intensity. Perception can continue as the presentation grows quieter. |
| `context.activity=false` | Mutes automatic gesture envelopes. A directed gesture can still play. Useful with an expression override when isolating a pose. |
| `context.embodied=false` | Bypasses attention, appraisal and gesture scheduling. The original expression, gaze, brace, flinch and blink evaluator continues. Use the same traits and seed for comparisons. The 0.2 default personality differs from the 0.1 default. |

Range, field of view and the host's visibility callback determine which interest can be seen. An explicit `visible=false` or `perceived=false` vetoes an attention target. The strongest perceived target wins, with a short preference for the current target to avoid flicker. List order breaks exact ties. A supplied empty list reports that the scan found nothing. Omit the list between scans. An unrefreshed observation loses visible status after 0.20 seconds. The actor briefly remembers its last seen position, then releases it by 0.84 seconds. During this interval it can turn toward that remembered point as the observer moves. Hidden motion and changes in a hidden companion's state do not update memory.

For a game-authorized all-direction projectile sensor, set `observer.omniscient=true`. This widens the projectile field of view to 360 degrees. Range and occlusion continue to apply. A candidate marked `visible=false` or `perceived=false`, or rejected by `observer.visible(candidate)`, cannot start or continue a threat track. Withdrawing a tracked body also cancels its automatic near-miss detection.

### Emotion, attention and action outputs

`step(actor, dt, context?)` advances once per simulation tick in seconds. `sample(actor)` returns the latest actor-owned table for any number of cameras. Read it immediately or copy the fields required for a history. All 20 original expression weights remain normalized, including across a flinch, an authored preview or an interrupted reaction.

| Sample field | Use |
| --- | --- |
| `weights`, `expression`, `from`, `blend`, `age`, `weight` | Expression mixture, target, transition and intensity. Compatible facial controls can keep reading these fields. |
| `attention` | Nil or an observed interest with `id, kind, x, y, z, weight, visible, age, distress, excitement`. Here `x/y/z` form a **world-space unit direction** from the observer. Age measures seconds since selecting this interest. Weight fades as the observation becomes stale. |
| `gazeX/Y/Z`, `threat`, `brace`, `flinch`, `recovery`, `blink` | Smoothed gaze and immediate physical anticipation. A projectile takes priority over ordinary attention. Convert the world-space gaze to the rig's local coordinates. |
| `mood` | Seven independent 0–1 values named `stress, fatigue, confidence, interest, excitement, embarrassment, relief`. Their rise and decay continue across short facial events. An impact can leave the character frightened through a stance change. Recovery can layer relief over that stress. |
| `actions[name]` | Smoothed 0–1 intensity for each gesture. Several can overlap. Use the envelope directly as a pose weight. |
| `actionSides[name]` and `actionPhases[name]` | Signed side (−1/+1) chosen at the onset of this individual gesture and normalized progress through it. Successive finger fidgets alternate sides. Each action retains its side while an independent gesture starts. |
| `actionSerials[name]`, `actionSerial`, `actionSide` | Per-name and aggregate onset counters for cues, tracing or animation choice. `actionSide` follows the strongest active envelope. Use the per-name side for simultaneous poses. |

The ordered `Emotion.gestures` list contains the following actions.

| Action | Condition or purpose |
| --- | --- |
| `glance`, `tilt`, `listen` | Spontaneous changes of attention with independent timing. Curiosity and uncertainty affect their relative prominence. |
| `shift`, `fidget`, `settle` | Weight transfer, hand/limb fidget and resting posture. Locomotion, load and falling reduce their contribution. |
| `inspect`, `check` | Inspect a visible object or check on a visible companion. A perceived companion impact can start a check immediately. |
| `celebrate`, `startle`, `shiver`, `exhale` | Respond to success, surprise, fear and relief. These have distinct attacks and releases. Shivering can recur while stress remains elevated. |

### Control and persistence

- `new(traits?, seed?)` creates an independent actor. Given the same seed, ordered scans, inputs and fixed time steps, it reproduces the same events, gesture sides, phases and timing. Choose different seeds for different performers.
- `personality(actor, changes)` updates supplied traits in place. Temperaments are `determined` (default), `warm`, `wary`, `cocky` and `grumpy`. The default has boldness .56, sensitivity .68, expressiveness .78, empathy .69 and recovery .48. These values range from 0–1. Individual projects may supply complete trait presets for more distinct performers.
- `frequency` (0–2) controls spontaneous performance rate, with 0 disabling autonomous idle onsets. `intensity` (0–2) scales expressive output. `duration` (.15–2) scales gesture length, reaction time and mood retention. The default for all three is 1. `variation` (0–1, default .78) controls timing and amplitude spread. `recovery` affects reaction and mood settling. Active gestures retain their selected duration and side.
- Optional per-gesture `behaviours` settings can multiply frequency, intensity and duration independently. A gesture's `variation` (0–1) overrides the actor's variation and its `recovery` (0–1) sets how quickly its envelope releases. For example, `Emotion.personality(actor,{behaviours={fidget={frequency=.35,intensity=.8},check={duration=1.4}}})` makes the hands quieter and gives companion checks more time.
- `event(actor, kind, strength?, relativeSource?)` submits a physical or **already perceived** event. Supported kinds are `impact, near_miss, land, launch, jump, recovery, lift, throw, catch, explosion, ally_impact, surprise, cooperate, fail, victory, defeat`. Returns whether priorities and cooldowns accepted it. Relative source uses a stable `id` and an observer-to-event vector. Explicit `perceived=false` rejects it.
- `notice(actor, observer, worldTarget, kind, strength?)` first checks range, cone and visibility, then sends the event and remembers the target if accepted. Use this for a nearby companion being struck.
- `override(actor, expression?, strength?, seconds?)` previews a face. Nil clears it. `gesture(actor, name, strength?, seconds?, side?)` explicitly starts or replaces one gesture while other slots continue. Omitted seconds select the duration from the performer's traits. An explicit side chooses −1 or +1.
- `snapshot(actor)` returns a detached, JSON-compatible versioned table. `restore(saved)` reconstructs a performer including its seeded streams, mood, look target, pending actions and active reaction. Snapshot the actor together with the game's simulation state to resume the same performance.

The actor samples supplied observations and linear motion. Actual visibility geometry, gesture-specific limb constraints, attachment management and clearance checks belong to the host or the rig. Keep perception samples bounded to nearby entities and reuse the presentation sample for all views.

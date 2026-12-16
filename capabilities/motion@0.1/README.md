# Motion 0.1

Pin `"motion@0.1"` on runtime 0.4 and use `local M=require("motion")`.
This Luau module has no provider dependencies, hidden clocks or random draws.
Share tracks and banks. Give each actor its own clocks, transitions, contact
state, springs and output tables.

## Start with a movement

Choose local units once. A workshop can use animation ticks directly. In a
60 Hz simulation a 120 Hz clip advances by two local ticks per simulation tick.

```luau
local M=require("motion")
local strike=M.track({
    {0, 0, 1}, {9, -.4, .8}, {12, 1.2, 1.22}, {16, .8, .88}, {28, 0, 1}
},{names={"reach","stretch"}})
local cues={{12,"rush",.45,"dust",{socket="wrist"}}}
local bank=M.bank({rush="assets/sounds/rush.wav"})
local function newActor(id,serial)
    return {
        clock=M.clock(28,cues,{actor=id,clip="strike",generation=serial}),
        idle={reach=0,stretch=1}, moving={}, pose={},
    }
end

-- In prepare call bank.prepare() once. In update after accepting a strike
local function advance(actor,tick,emitDust)
    local c=actor.clock
    c:advance(2,tick)
    c:read("audio",bank.dispatch)
    c:read("effects",emitDust)
end

-- For one presentation instant, before solving attachments for all views
local function sample(actor,alpha,weight)
    local t=actor.clock:sample(alpha)
    local pose=strike:sample(t,actor.moving)
    pose.reach+=.15*M.ring(t,12,6,4)
    return M.layer(actor.idle,pose,weight,nil,actor.pose)
end
```

Keep the gameplay tick, collision queries, support selection, damage decisions
and root position in the game. A gameplay marker may request a hit check.
Confirm it using the authoritative state. Attach dust to the resolved event
pose using the event's local time and host placement at its crossing fraction.
For a detached effect save the result. For a following effect request the
current resolved attachment. Render the same sampled pose across cameras.
Drawing and culling must never call advance, read, dispatch or a random source.

## Curves and control poses

* `M.track(rows,options?)` copies and freezes dense rows of
  `{time,value1,value2,...}` with strictly increasing finite times. Use one
  to 4096 keys, one to 128 channels and at most 65536 values. The optional
  `names` array gives unique channel names. By default channels start at 1.
  `track:sample(t,out?)` clamps to endpoints and writes only those channels.
  The binary key search also works after jumps backwards.
* Set `mode` for all channels or `modes` in channel order. Default `shape`
  uses the studies' cubic with harmonic slopes across monotone keys and zero
  slope at ends and reversals. `hermite` takes explicit derivatives in
  `slopes[key][channel]` per local time unit, allowing overshoot. Other modes
  are `step` (switch at key), `linear`, `smooth` (cubic ease), quadratic
  `in` and `out`, and `angle` (shortest arc in radians). Use scalar channels
  for authored multiple turns. An exact half-turn takes the negative arc.
* For small trusted rows built inside an artistic recipe,
  `local x,y=M.curve(t,rows)` returns the shape samples as multiple numbers
  without retaining a compiled track. Validate static data with `track`.
* `ease(t,a,b)` is a clamped smooth step. `hold(t,a,b,c,d)` rises over a–b
  and releases over c–d. `arc(t,a,b)` peaks at one halfway. Use nonzero
  intervals. `ring(t,start,period,decay)` is a damped sine, zero before
  start. Scale and combine these to art-direct anticipation, squash, impact,
  recoil and recovery.
* `phase(current,distance,stride,offset?)` wraps to [0,1). Advance by
  signed distance actually travelled divided by positive stride. Apply a
  limb's phase offset at sample time so it does not accumulate.
* `spring(state,goal,omega,damping,dt)` updates `{x=position,v=velocity}`
  and returns x. Use a positive angular frequency per time unit, damping
  ratio of zero or more and nonnegative dt. One is critical damping.
  The solution is exact for a constant goal over the step. Integrate in
  update and restore the state or replay fixed steps when seeking.

`M.layer(base,overlay,weight,options?,out?)` works on flat numeric control
poses, including non-skeletal controls. It copies the base and applies only
overlay channels. The optional output can be the base. A supplied `mask`
enables only listed channels. Weight and mask values each clamp to [0,1].
For effective weight u, ordinary channels use `base + u*(overlay-reference)`.
The reference defaults to base. Supply `reference` to add offsets from a
chosen rest pose. Every enabled channel needs base, overlay and reference
values. Set `angles={yaw=true}` for shortest deltas or
`scales={width=true}` for positive multiplicative ratios
`base*(overlay/reference)^u`. Keep reflections separate. For independent
quaternion rotations use `M.slerp(q1,q2,weight)` with nonzero XYZW arrays.

`local blend=M.transition(initial)` retains a per-actor control pose.
`blend:start(target,duration,options?)` starts a smooth transition from
the current result, including after interruption. Zero duration snaps.
Use layer options, keeping masks and references immutable for its duration.
`blend:advance(dt,updatedTarget?)` returns the reused `blend.pose`. Pass a
freshly sampled moving destination when needed. To recover, start another
transition to the current locomotion pose. Snapshot returned controls before
retaining them as history.

## Clock and event rules

Construct independent `M.clock(duration,cues?,options?)` instances for
simulation markers, animation and presentation as needed. Use a fixed game
tick to drive them. Set per-actor `rate` or `paused` only where appropriate.
For example, freeze an impact pose while the camera and smoke continue.
A rhythm transport remains the time source for musical cues.

* `c:advance(dt,tick?,substep?)` moves forward by nonnegative dt times rate
  (default one). Host tick defaults to previous tick plus one, substep to
  zero. `c.time` is clamped or wrapped for `loop=true`, `c.elapsed` is
  unwrapped up to the end of a one-shot. Positions use integer millionths
  of local units through 2^52 millionths, carrying rounding error between
  advances. `c:sample(alpha)` reads between previous and current, clamped
  to alpha 0–1, including wraps and early clip finishes.
* `c:hitstop(n)` holds the next n normal advances. Overlapping holds take
  the larger remaining count. `c:step(tick?,substep?)` advances one local
  unit, bypassing rate, pause and hold without consuming held steps.
* `c:seek(elapsed)` jumps silently to absolute local time. It clears pending
  events, interpolation, first-zero emission and rounding carry. It retains
  host tick, sequence, rate, pause and remaining hold. Recreate clocks from
  the same inputs for exact replay. A visual seek cannot reconstruct prior
  gameplay decisions, contacts, springs or particle history.
* Dense cue rows are `{localTime,name,gain?,effectName?,payload?}`.
  Gain defaults to one. Use finite numbers, booleans, strings and plain
  tables for payloads. Data is copied and frozen on construction, limited
  to eight table levels and 65536 entries across up to 4096 markers.
* Each advance publishes an immutable batch in `c.events` and returns it.
  All crossings in (previous,current] are included, ordered by local time
  then original row index. At a wrap, the end marker precedes the next
  zero. Set `includeZero=true` for a marker at the initial zero on the first
  moving advance. A pause publishes an empty batch. The per-advance
  `limit` defaults to 4096, maximum 16384. Overflow leaves the clock
  unchanged. Subdivide the advance or raise the limit.
* Records carry `actor`, `clip` and integer `generation` from clock options,
  increasing `sequence`, authored `ordinal`, zero-based `loop`, `time`,
  `elapsed`, host `tick`, `substep`, crossing `fraction` through the requested
  advance and `name`, `gain`, `fx`, `payload`. Use distinct string actor and
  clip identifiers. Increment generation on restart. Use those identifiers
  with sequence to cache one event-time attachment per socket.
* Call `c:read("consumer",callback)` during update before the next advance.
  It delivers the current batch once per reader name and returns the count.
  A callback failure propagates and leaves that reader marked. Keep
  callbacks separate from clock mutation. For deferred delivery retain the
  returned batch explicitly with a bounded lifetime. `M.merge({a,b,...})`
  combines up to 16384 records by host tick, substep, fraction and input
  order. Supply batches in stable actor order for the same host intervals.
  Dispatch each merged batch once. Never replay it separately in each view.

## Audio and capture

`M.catalog(kit)` adds `get(id)` and `cues(id,from,to,emit)` to a trusted
study with `kit.moves={{id,title,ticks,cues},...}`. This adapter visits
(from,to] in existing row order, passing name, gain, time and effect to
emit. The caller handles wraps. Choose a single traversal for each clip.

`M.bank(prefix,moves,vxl)` maps each cue to `prefix..name..".wav"`.
Include the trailing slash. Alternatively use `M.bank(nameToPath,nil,vxl)`.
Pass the local vxl table inside a mounted asset for its scoped file API.
Omitting it uses the project runtime. Call `bank.prepare()` in prepare.
It visits each unique asset path once per call. `bank.dispatch(event,pan?)`
plays a one-shot and `bank.play(name,gain?,pan?,loop?,beat?)` passes
through live scheduling. Both return the existing engine voice ID.

During capture create `local score=M.score(120,4096)` with actual simulation
Hz and a row budget (default 4096, maximum 65536). A second reader can call
`score:add(e,bank.path(e.name),pan,gainOverride,loop)`. Use one-based host
ticks in order and zero-based substeps. Gain is in [0,1] and pan in [-1,1].
This returns a score-local ID for `score:stop(tick,id,substep?)`.
Stops also count toward the budget. At the end set
`state.score=score:export(totalTicks)` to expose the frozen data to replay.
A capture that exceeds its declared budget fails explicitly.

The offline mixer accepts score JSON or replay `state.score`, a project
directory or archive, and a new WAV path. It reads mono or stereo PCM16,
up to 8 MiB per file, at the chosen `--rate` (default 48000). It rounds
absolute positions and schedules on the first sample of each tick or
`--substeps N` subdivision. Fraction orders simultaneous cues and supplies
pose timing. For precise offline audio offsets assign explicit substeps.
The mixer uses the workshops' linear pan law and can add repeated
`--reflection LEFT_SECONDS RIGHT_SECONDS LEVEL` taps and `--peak` normalisation.
It allocates 16 bytes per stereo frame up to 16 million frames, plus
one decoded asset and conversion buffers. Keep longer captures in slices.

Keep the original tick window when pairing the WAV with captured frames.
The offline render exercises authored scheduling. Test live device latency,
mix and rhythm separately.

Try the [Bento Brawl score example](../../games/bento-brawl/README.md#edit-and-verify).

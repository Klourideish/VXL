# Authoring motion, poses and effects

Choose the smallest set of [providers](../CAPABILITIES.md). The host decides when a movement happens, which body owns a contact and what damage or reward follows. A study may be a collection of channels, a deforming field, a pinned mechanism, a skin or a combination. Keep clip timings, silhouettes, joint placement, support choices and exceptions in source.

Follow the [Bento Brawl pose](../games/bento-brawl/main.luau) through the [bot geometry](../games/bento-brawl/robots.luau) and [effect trails](../games/bento-brawl/effects.luau).

## 1. Establish time and authority

Use VXL update ticks for inputs and gameplay. Advance separate [motion clocks](../capabilities/motion@0.1/README.md) for each locally scaled clip and presentation timeline. Choose units explicitly. A 120-tick clip played from a 60 Hz update advances two local ticks per update. Use an independent clock if trails or smoke should continue through a held pose. Preserve existing physics substeps and the audio transport. Use the existing combat clock when its action windows determine gameplay.

```luau
local M=require("motion")
local keys=M.track({{0,0,1},{8,-.15,1.12},{12,1.1,.78},{19,.85,1.04},{32,0,1}},
    {names={"reach","width"}})
local c=M.clock(32,{{12,"bell",.7,"ring"}},{actor="press",clip="stamp",loop=true})
local channel={}
local function update(tick,onAudio,onFX,onCapture)
    c:advance(2,tick)
    c:read("audio",onAudio)
    c:read("fx",onFX)
    c:read("capture",onCapture)
end
local function sample(alpha)
    return keys:sample(c:sample(alpha),channel)
end
```

Callbacks consume the immutable batch during update. A repeated reader does nothing until the next advance. For several actors pass batches to `M.merge` in a fixed actor order. Use the simulation's actual tick, substep and accepted action identity. Gameplay can consume a separate reader on a simulation-owned timeline. Use a body contact or authoritative query when a marker alone cannot determine a hit. Draw never dispatches a cue, advances a spring or takes a gameplay random value.

A silent seek positions a clock. Stateful followers, contacts, trails, pending bursts and audio loops need reconstruction. Reset on cuts, warm a bounded interval for finite effects, or restore a matching checkpoint and replay simulation steps. Manual step advances a local tick. Choose which clocks receive hitstop. For frame capture keep the exact simulation window, including any preroll and the original sample rate.

## 2. Author controls before solving

Use scalar tracks for reach, bend, charge, colour and width. Shape-preserving interpolation avoids accidental reversals. Mark deliberate holds and impacts with steps or close keys. Add negative anticipation and explicit overshoot, or supply Hermite derivatives. Use `phase` with actual travel and chosen stride for distance-driven movement. A grounded foot requires support-relative locking during the stance interval. The game integrates physical travel. When a root curve suggests movement, offer its per-tick delta to simulation and feed accepted displacement back to the visual root. Do not apply the offset twice.

Layer in channel space. A mask can isolate a head turn. A reference pose adds weighted differences from a neutral pose. Interpolate rotations with angle channels or shortest-path quaternion slerp. Preserve authored turns, nonuniform stretch and discrete reflection signs. An interrupted transition starts from the current blended control pose. Transition back to live targets for recovery. Keep fixed-step spring state per appendage. Use pure offsets where exact random access matters more than a dynamic response.

## 3. Resolve constraints and publish once

1. Pick bind space, handedness, joint order and rotation order. [Articulation](../capabilities/articulation@0.1/README.md) separates renderer transforms and the studies' ZYX convention. Use radians, column vectors and parent times local. Transform points with translation and directions without it.
2. Author an ordered [named template](../capabilities/pose-kit@0.1/README.md) and share its immutable topology. Use a study adapter for ordered procedural recipes. Compile [numerical graphs](../capabilities/character-pose@0.1/README.md) for repeated formulas. Group compatible jobs once and pack fixed-width numerical inputs. Keep a simple analytical linkage if it preserves a deliberate pivot better.
3. Convert world targets into solve space once. Acquire the lock in the supporting object's coordinates and release it on a generation change, reach failure or planned lift. Apply contact correction after layers. Report slip and normal separation. A pole, joint range, limited extension and an explicit fallback guide avoid unstable straight-limb solutions. Check residuals of bounded chain solves. Supply guide directions at spline cusps.
4. Use rest inverses for palettes. Assisted weights are a starting point. Override high-curvature areas, seams and hard partitions. Keep separate skin slots where needed. Commit solved locals, palettes, morphs and material visibility together. For a gameplay socket, evaluate the simulation pose when required even without rendering.
5. Read a [sparse snapshot](../capabilities/pose-snapshot@0.1/README.md) once and share it across cameras, lighting, cue placement and inspection. World matrices already include the host. A graph anchor only includes what the graph computed. Prefer a named vertex or triangle with a recipe revision, or a continuous solved station. Weighted points require the actual committed palette. Select the same part and geometry for the audit.

## 4. Spend a presentation budget

Compile [effect definitions](../capabilities/visual-effects@0.1/README.md) once. Keep a bounded frame and optional fixed-step pool per active effect group. Use immutable event seeds and actor IDs. Preserve the number and order of random calls in historical gameplay. Never consume gameplay randomness inside effects. Sample analytic layers from local age. Simulate debris with fixed steps, snapshot sparingly and restore with matching options. A moving plume may follow a socket. A detached impact needs its event-time world point. Treat a missing history sample as a break.

For a shared multiplayer budget choose stable admission order before view filtering. Bound births, work, live particles, lights, retained histories, translucent coverage and instance submissions separately. Reserve room for scenery and multiply visible submissions by view count. Quality and culling may remove cosmetic marks only. Use [effect-batch](../capabilities/effect-batch@0.1/README.md) for repeated camera draws of purely placed mesh marks. Camera-facing cuts, projected area and ribbon edges still depend on the view. Measure draw calls even with shared geometry.

Prepare [sound banks](../capabilities/motion@0.1/README.md) before the first cue. Preserve authored pan and beat alignment. A capture reader can record a score for [offline mixing](../MUSIC_AUTHORING.md). A frame-accurate capture does not establish device latency.

## 5. Verify on source and package

Run the [isolated delivery checks](../verification/toolkit/README.md#isolated-delivery). Inspect both rest and extreme poses using [mesh diagnostics](MESH_INSPECTION.md). Reject unverified, exhausted, incomplete or wrongly scoped results. Test both mirrored placement and multiple actors. Step across a cue, loop, interrupt, seek backwards and compare a new camera against the same timeline. Force a full effect pool and confirm matching authoritative state. Compare warm preparation, actual solve counts, sampled heap, CPU phases, retained buffers, GPU passes and overdraw independently.

| Symptom | First check |
| --- | --- |
| Attachment moves twice | Identify the point's space and count applications of the root. |
| Foot slides on a moving deck | Compare the committed point with the target expressed in the same support generation. |
| Extra sounds after a cut | Check reader names, seek policy and whether draw dispatches anything. |
| Trail crosses a teleport | Cut history, clear active marks and invalidate caches at discontinuities. |
| Unexpected graph results | Check field order and widths, symbolic branches and whether the graph includes the world root. |
| Missing prepared geometry | Check revision, all mounted source inputs, parameters and read hit counts in the packaged host. |
| High GPU load after reducing solves | Inspect projected coverage, transparent pass timings, draw counts and view multiplicity. |

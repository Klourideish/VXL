# VXL M0.33 capability catalogue

This is the active foundation. The 67 providers comprise 32 native implementations and 35 Luau implementations. Their declarations list 572 callable entries. The base vxl table adds 36. Counts include declared methods and exclude undeclared helpers, aliases outside the manifests and the Luau standard library.

Start with [one interaction](QUICKSTART.md). The [machine catalogue](docs/catalogue.json) lists interfaces and dependencies. Each provider directory contains a guide and its `module.toml` contract. Native implementations are built into `vxl.exe`. Luau providers ship in readable form. Names, pins and host requirements matter. A listed API may require an external device or explicit permission. See [limitations](KNOWN_LIMITATIONS.md).

```powershell
.\vxl.exe capabilities camera
.\vxl.exe capabilities --project games/bento-brawl
.\vxl.exe types games/bento-brawl -o bots.d.luau
.\vxl.exe resources games/bento-brawl
```

The [full declarations](docs/luau.d.luau) are a reference. Generate a fresh project file after changing dependencies. See the [kit library](assets/LIBRARY.md), [efficient asset authoring](docs/EFFICIENT_ASSET_AUTHORING.md) and [guide index](docs/README.md).

## World and residency

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [world-stream@0.1](capabilities/world-stream@0.1/README.md) | native | 26 | Compressed regional assets, predictive observer windows, scheduled activation, simulation relevance, alarms, local coordinates and sparse journal transactions. |
| [spatial-scene@0.5](capabilities/spatial-scene@0.5/README.md) | native | 22 | Prepared rigid regions, sparse edits, hierarchical queries, camera-dependent detail and mutable overlays. |
| [voxel-world@0.1](capabilities/voxel-world@0.1/README.md) | native | 23 | Editable sparse terrain and rolling survey pages, angular shapes, exact surface queries, greedy section meshing and revisioned deltas. |
| [world-hydraulics@0.1](capabilities/world-hydraulics@0.1/README.md) | native | 21 | Conservative free-surface volumes, signed reach flows, gated apertures, terrain-derived spill paths and loaded hydraulic shafts. |
| [world-geography@0.1](capabilities/world-geography@0.1/README.md) | native | 10 | Finite watershed survey, settlement studies, atlas plates and bounded ground materialisation. |
| [level-regions@0.1](capabilities/level-regions@0.1/README.md) | luau | 6 | Persistent ordered level regions, monotonic checkpoints, and durable named simulation signals independent of viewport visibility. |

## Render, optics and cameras

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [spatial-render@0.8](capabilities/spatial-render@0.8/README.md) | native | 20 | Budgeted geometry prewarming, adaptive prepared geometry, reusable multi-view packet snapshots, camera-specific detail, batched rendering, coherent sky and persistent shadows. |
| [spatial-material@0.4](capabilities/spatial-material@0.4/README.md) | native | 6 | Editable layered materials with vector artwork, procedural masks, projected relief patches, filtered normals, roughness and emission on UV-mapped spatial meshes. |
| [spatial-variation@0.1](capabilities/spatial-variation@0.1/README.md) | native | 1 | Combine reusable relief finishes with independently mapped local weathering. |
| [spatial-film@0.1](capabilities/spatial-film@0.1/README.md) | native | 3 | Per-view planar reflection captures with rough, wet and glass surface response. |
| [spatial-optics@0.1](capabilities/spatial-optics@0.1/README.md) | native | 3 | Per-view geometric contact, diffuse bounce, local light shafts, microfacet finishes, selective hardware ray queries, offscreen reflection, layer traversal and dielectric absorption with raster fallback. |
| [spatial-fibre@0.1](capabilities/spatial-fibre@0.1/README.md) | native | 1 | Animated optical density and screen-composited fibre layers on spatial meshes. |
| [spatial-ink@0.1](capabilities/spatial-ink@0.1/README.md) | native | 1 | Turbulent absorbing films on bare spatial meshes. |
| [spatial-framing@0.1](capabilities/spatial-framing@0.1/README.md) | luau | 2 | Track an evolving group of targets and fit its XY bounds in a pitched perspective camera. |
| [camera@0.1](capabilities/camera@0.1/README.md) | luau | 5 | Clip and transform independent 2D camera views. Follow targets with world limits, query visible world bounds, and convert coordinates. |
| [camera-compositor@0.1](capabilities/camera-compositor@0.1/README.md) | luau | 4 | Persistent personal cameras, projection-based cooperative group framing and adaptive picture-in-picture composition. |
| [perspective@0.1](capabilities/perspective@0.1/README.md) | luau | 8 | Perspective cameras, camera-space coordinate conversion, screen rays, near-plane clipping, and viewport-clipped vector surfaces. |
| [view-capture@0.1](capabilities/view-capture@0.1/README.md) | native | 3 | Asynchronous cropped colour captures from the current game canvas for in-game records. |

## Mathematical construction

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [spatial@0.2](capabilities/spatial@0.2/README.md) | luau | 4 | Sparse uniform grid for points, bounds and local world queries. |
| [spatial-assembly@0.1](capabilities/spatial-assembly@0.1/README.md) | native | 5 | Share articulated geometry and material topology; commit a rigid hierarchy and skin palettes once for any number of cameras. |
| [spatial-builder@0.1](capabilities/spatial-builder@0.1/README.md) | luau | 20 | Indexed parametric surfaces, lofts, turned profiles and transported sweeps with detail sampling, fixed landmarks, skin data and resumable construction. |
| [spatial-construction@0.1](capabilities/spatial-construction@0.1/README.md) | native | 7 | Profile solids, implicit surfaces, prepared UVs, mesh diagnostics and posed clearance. |
| [spatial-deform@0.1](capabilities/spatial-deform@0.1/README.md) | luau | 3 | Compile connected Deform contours into resident weighted vector surfaces and turn 2D bind-to-pose transforms into GPU palettes. |
| [spatial-path@0.1](capabilities/spatial-path@0.1/README.md) | luau | 3 | Centripetal splines with distance-based sampling, 3D tangents, and bounded projection for rails, camera tracks, and spatial routes. |
| [spatial-placements@0.1](capabilities/spatial-placements@0.1/README.md) | native | 3 | Select ordered assembly placements and report target visibility through authored opaque rectangles for upright perspective cameras. |
| [spatial-surface@0.1](capabilities/spatial-surface@0.1/README.md) | luau | 13 | Extend spatial-builder with pole fans, named regions, landmarks, UV seams, arc-length rails, matched lofts and adaptive Coons patches. |
| [geometry@0.1](capabilities/geometry@0.1/README.md) | native | 6 | Flatten closed SVG curves to gameplay contours. Cut, merge and inspect polygons using Clipper2. A Polygon is a flat sequence of alternating x and y coordinates. Boolean operations use even-odd filling. |
| [math@0.1](capabilities/math@0.1/README.md) | luau | 3 | Scalar interpolation, clamping and bounded movement for game rules and animation. |

## Performance and characters

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [articulation@0.1](capabilities/articulation@0.1/README.md) | luau | 20 | Explicit affine bind frames, constrained 3D limbs and chains, transported spline palettes, assisted weights and moving support locks. |
| [character-emotion@0.2](capabilities/character-emotion@0.2/README.md) | luau | 11 | Seeded character emotion, visible social attention, persistent moods, threat anticipation and overlapping embodied performance gestures. |
| [character-pose@0.1](capabilities/character-pose@0.1/README.md) | native | 3 | Compile numerical articulation, IK and attachment formulas once, then prepare ordered batches of spatial assembly actors with same-tick anchors and rigid skin palettes. |
| [combat-clock@0.1](capabilities/combat-clock@0.1/README.md) | luau | 5 | Deterministic action buffering, attack phases, cancel windows, threshold events, and hitstop. |
| [kinematic@0.1](capabilities/kinematic@0.1/README.md) | luau | 5 | Axis-separated platform character sweeps, moving supports, coyote time, buffered jumps, and variable jump height. |
| [motion@0.1](capabilities/motion@0.1/README.md) | luau | 28 | Sample multichannel curves, layers and damped followers. Advance independent clocks with ordered markers for animation, gameplay, audio and score capture. |
| [physical-character@0.2](capabilities/physical-character@0.2/README.md) | luau | 11 | Athletic articulation with rhythm-aware footwork, controllable airborne rotations, targeted physical grip, and editable movement poses. |
| [pose-kit@0.1](capabilities/pose-kit@0.1/README.md) | luau | 7 | Author named assemblies and graph inputs, resolve world attachments, retain bounded history and memoize pure socket samples. |
| [pose-snapshot@0.1](capabilities/pose-snapshot@0.1/README.md) | native | 1 | Read committed assembly nodes, effective part poses and sparse skinned surface sockets in a bounded batch. |
| [rig@0.2](capabilities/rig@0.2/README.md) | luau | 9 | Layered vector character rigs with keyframe sampling, pose blending, two-bone inverse kinematics, attachment queries, and bind-to-pose maps for continuous deformation. |
| [spatial-character@0.2](capabilities/spatial-character@0.2/README.md) | luau | 10 | Build static and rigid-bone retained models with painted surfaces for spatial-render@0.8. |

## Art, vectors and effects

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [artwork@0.2](capabilities/artwork@0.2/README.md) | native | 6 | Prepare deterministic expressive strokes and layered graphite, ink, paint, washes, hatching and paper artwork. |
| [deform@0.1](capabilities/deform@0.1/README.md) | luau | 4 | Skin a connected vector contour with multiple bone influences, apply pose corrections, and form animated ribbons from paired edge curves. |
| [effect-batch@0.1](capabilities/effect-batch@0.1/README.md) | native | 3 | Commit a bounded frame of rigid mesh effects once. Submit the same packets to multiple spatial views. |
| [emission@0.1](capabilities/emission@0.1/README.md) | luau | 5 | Deterministic fans and radial volleys, timed spawn schedules, and reusable ballistic particles. Games supply collision rules, visuals and random sources. |
| [gameplay-effects@0.1](capabilities/gameplay-effects@0.1/README.md) | luau | 7 | Deterministic game-supplied status effects, modifiers, event triggers, resistance and timed actions. |
| [image-similarity@0.2](capabilities/image-similarity@0.2/README.md) | native | 2 | Compare finished artwork offline using tolerant alignment, silhouette and internal structure, directional edges, colour, composition, and detail. |
| [paint-canvas@0.1](capabilities/paint-canvas@0.1/README.md) | native | 15 | Mutable opaque 2D paper with continuous strokes, fills, shapes, grouped undo and retained texture drawing. |
| [paint-stream@0.1](capabilities/paint-stream@0.1/README.md) | luau | 4 | Apply ordered Pocket ink batches to a retained canvas and retain a compact journal for private reconnect recovery. |
| [vector-assembly@0.1](capabilities/vector-assembly@0.1/README.md) | native | 3 | Retain ordered local-space SVG fills, gradient fills and strokes for repeated vector drawing. |
| [visual-effects@0.1](capabilities/visual-effects@0.1/README.md) | luau | 19 | Sample deterministic visual sequences, trails, beams, lights and bounded particles into reusable frames for canvas and spatial views. |

## Interaction and simulation

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [collision@0.1](capabilities/collision@0.1/README.md) | native | 12 | Retained 2D and 3D collision queries, proximity, trigger events and continuous linear and angular casts without rigid bodies. |
| [companion@0.3](capabilities/companion@0.3/README.md) | native | 15 | Companion and Pocket sessions with private interactive drawing surfaces and addressed edit acknowledgements. |
| [pocket@1.0](capabilities/pocket@1.0/README.md) | native | 15 | Android-only Companion sessions, private controllers, negotiated input and timed motion. |
| [contraption@0.1](capabilities/contraption@0.1/README.md) | luau | 5 | Compose physical machines in an existing Rapier world. Attach articulated parts, transmit torque and tension, switch devices, and direct air and liquids through loose or fastened channels. |
| [kitbag@0.1](capabilities/kitbag@0.1/README.md) | luau | 8 | Capacity-limited persistent item stacks of one, unique ownership and independent slot-based loadouts. |
| [lobby@0.1](capabilities/lobby@0.1/README.md) | luau | 3 | Manage local player sign-up, select who starts a match, and build balanced teams with deterministic bot fill. |
| [party@0.1](capabilities/party@0.1/README.md) | luau | 10 | Build a slot-stable local party, schedule seeded event decks, assign rotating roles, and advance and score independent gameplay rounds. |
| [physics@0.3](capabilities/physics@0.3/README.md) | native | 19 | Rapier 2D with independently filtered compound collider parts, filled polygons, and body-pair contact diagnostics. |
| [physics-3d@0.3](capabilities/physics-3d@0.3/README.md) | native | 27 | Rapier 3D with ordered bulk ray queries, independently filtered collider parts, convex hulls, full part orientation and body-pair contact diagnostics. |
| [physics-scene@0.1](capabilities/physics-scene@0.1/README.md) | luau | 9 | Manage Rapier bodies and joints with logical tags. Capture plain-data motion and authored constraints to rebuild a scene after reload. |
| [progress@0.1](capabilities/progress@0.1/README.md) | luau | 9 | Versioned save codecs, campaign prerequisites, ordered checkpoints, compact collectible flags and timed charges. |
| [studio-gameplay@0.4](capabilities/studio-gameplay@0.4/README.md) | luau | 1 | Runs Studio scenes, plane composition, project-scoped blueprints, native physics and character behaviour. |
| [topdown@0.1](capabilities/topdown@0.1/README.md) | luau | 2 | Move centered top-down bodies with wall sliding and cast segments against static rectangular solids. |
| [session-link@0.1](capabilities/session-link@0.1/README.md) | native | 2 | Opt-in player-hosted seat transport with discovery and a local phrase inbox. |

## Music and rhythm

| Provider | Implementation | Calls | Purpose |
|---|---|---:|---|
| [beatmap@0.1](capabilities/beatmap@0.1/README.md) | luau | 5 | Validate and write lane charts, read beat and section markers, and find timeline positions. |
| [music-library@0.1](capabilities/music-library@0.1/README.md) | native | 7 | Read-only local music library with background tempo, beat, accent and section analysis and a per-track cache. |
| [rhythm-chart@0.1](capabilities/rhythm-chart@0.1/README.md) | luau | 3 | Generate playable choreography from a music analysis for any lane vocabulary, with physical transition costs, phrase reuse and sustained sequences. |
| [rhythm-timing@0.1](capabilities/rhythm-timing@0.1/README.md) | native | 10 | Sample-clocked audio transport with timestamped player actions, host-timestamp mapping and local music-library playback for rhythm games and chart tools. |

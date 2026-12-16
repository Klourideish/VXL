# Create assets with VXL

For ordinary props and environments, start with [efficient asset authoring](EFFICIENT_ASSET_AUTHORING.md). Construct directly for the intended views, reuse components and finishes, and add functionality only when requested or required in use.

Keep the recipe, named anchors, material boundaries, expressions and physical constraints editable. Use [the library](../assets/LIBRARY.md) and [motion](MOTION.md) to choose an existing construction path. Bake immutable inputs, then share the prepared products. Resolve stateful motion once per actor in update and reuse the sampled pose across cameras. Inspect difficult contacts with [mesh inspection](MESH_INSPECTION.md) before using [production training](PRODUCTION.md) on real views. If a package uses sibling references, verify their cooked hits in replay. Missing products warrant a recipe and mount check before any budget increase.

For polished finishes keep a fallback panorama. Use closed, consistently oriented glass with real wall spacing for measured transmission. Submit offscreen parts in each eligible observer’s view after O.setup. Keep private effects out of other views entirely. Read [light transport](FOUNDATION.md) before building a reflective or transmissive assembly.

Give each independently posed part an editable master at the density its closest intended view needs. Prepare it with the existing mesh recipes. [Adaptive preparation](FOUNDATION.md) handles eligible opaque rigid parts automatically. Compare inspection and distant views. If adaptive levels lose critical rims, lettering or alignment marks, pin those parts with `detail_px=0`. Reuse resolved static poses with spatial-render packets.

The runtime uploads regular geometry as independent surface and motion streams. Author real attributes and keep the original geometry for close inspection. Zero motion channels can share storage automatically. Use existing scene detail tiers for genuinely distant substitutes. See [rigid pages, lighting and glass](FOUNDATION.md) and [production training](PRODUCTION.md).

For movement start with [motion and pose authoring](MOTION.md). Name the bind hierarchy, state coordinate conventions, solve contact before sampling visible attachments, then test a reflected instance and replay a difficult frame from the baked package.

Consult the [capability catalogue](../CAPABILITIES.md) and [asset library](../assets/LIBRARY.md) before building a prop, character or environment. Choose references for the problem they solve. A reusable kit can have its own visual language, topology and level of detail. For a game commission start with the [game guide](GAME_CREATION.md).

## Dimensioned objects

Use the [Precision guide](PRECISION.md) for machined fits, organic grips, crafted enclosures or changing graphics. Establish scale and travel first. Follow the [integration example](PRECISION_INTEGRATION.md) to fit two pieces before inspecting a moving assembly.

## Workflow

1. Establish scale, silhouette, viewing distance, intended light, range of motion and how many instances share a scene. Use these to judge where detail earns its cost.
2. Check the closest relevant example or existing host. When adapting a collection, read its manifest and integration guide. Keep exact asset IDs, logical mount paths and pins when reusing existing work.
3. Build one representative part through geometry and finish. Inspect it at gameplay distance. Check any required motion before repeating the part across a family.
4. Keep editable recipes, parameters and artwork together with any rigs and sound. Put reusable collections in `assets/shared/<name>@0.1/`. Inspect ordinary assets together in an existing host. A separate `development/<name>-workshop/` is optional for a requested showcase or specialised inspection. Keep camera, controls and game rules in the host.
5. Check representative members and unusual cases. For shared collections, summarise conventions and limits in `README.md` and document mounts, build calls, placement and ownership in one `INTEGRATION.md`. Register reusable work in the library with its actual status. Verify the host source and package for playable deliveries.

VXL uses Luau, Workbench, Baker, Play and headless verification. Studio has retired. Keep the editable recipe as the source of truth for all generated products.

## Choose the tools

| Construction problem | Starting point | Reference |
| --- | --- | --- |
| Poles, caps, controlled lofts, UV seams, swept or four-sided surfaces | [spatial-surface](../capabilities/spatial-surface@0.1/README.md) extends [spatial-builder](../capabilities/spatial-builder@0.1/README.md) | [Bot faces](../games/bento-brawl/robots.luau) |
| Vents, nested holes, recesses, bevels and insets | [Profile construction](PROFILES.md) with `spatial-construction` | [Moving part](PRECISION.md#fit-a-moving-part) |
| Blended organic volumes | [Native field extraction](../capabilities/spatial-construction@0.1/) when the silhouette suits a sampled field | Compare with authored sections for the same view and deformation |
| Deforming bodies and appendages | [Spatial render](../capabilities/spatial-render@0.8/README.md) skins, palettes and morph corrections | [ATLAS](../assets/shared/human@0.2/README.md) |
| Many independently animated instances | [Spatial assembly](../capabilities/spatial-assembly@0.1/README.md) with one shared template and separate actors | [Assembly contract](../capabilities/spatial-assembly@0.1/README.md) |
| Fine surface detail, wear and relief | [Spatial material](../capabilities/spatial-material@0.4/README.md), [variation](../capabilities/spatial-variation@0.1/README.md) | [Room finishes](../assets/shared/ashcombe@0.1/finishes.luau) |
| Marks, printed graphics and 2D figures | [Artwork](../capabilities/artwork@0.2/README.md), [retained vectors](../capabilities/vector-assembly@0.1/README.md), [spatial-deform](../capabilities/spatial-deform@0.1/README.md) for weighted 2D contours | [Custom lettering](../games/bento-brawl/letter.luau) |
| Voice, contact and movement sounds | `vxl.sound` partials or prepared sample banks | [Score and effects](../games/bento-brawl/synth.py) |

These references use the providers pinned in their own manifests. Keep working assets on their original providers unless an intentional revision calls for new geometry.

## Geometry

**Build in local units.** State the origin, axes, scale and facing direction. Looking at a +Z face, +X runs to the viewer’s left. Verify text and handedness in a real view. Use a consistent bay length, shared spacing or attachment convention where pieces meet. Keep dimensions and collider descriptions available separately from the render mesh.

**Choose the representation from the shape.** A vent goes through the plate. A recess needs an opening, a reveal and a floor. Specify these with `C.extrude` and `C.inset`. A flaking edge can be a tapered strip with a curled profile. Keep fine scratches, grain and printed marks in a finish. For a field, vary the sampling step and check thin features, small gaps and shading against the authored silhouette.

**Control correspondence.** Give `b:matched` corresponding corner marks for unequal profile rings. For curved appendages sample the spine with `K.adaptive`, place exact parameters at joints and give the points to `b:rail`. Set `closed=true` for a loop and `split=true` for a tiled UV seam. Use `b:patch` for four compatible edge curves. Match schedules across adjacent patches. Check the reported error and `limited` flag. Add marks at abrupt or high-frequency details that sparse probes can miss.

**Preserve intent.** Use `b:beginRegion` and `b:endRegion` for named triangle runs, `b:anchor` for an attachment and `b:boundary` for a seam or protected contour. `b:split` keeps logical identity, joint weights, corrections and authored normals across a new UV copy. A hard crease can share topology while retaining separate authored normals. Supply complete channels for every vertex. Coincidence at rest is insufficient evidence for welding vertices or deleting triangles. Inspect the posed shape and material boundaries.

**Share detail policies.** Use one recipe at several resolutions. Existing `spatial-builder` assets use `density(n,m)`, locked axes and zero-based nominal landmarks. For new adaptive surfaces, vary local tolerances and keep exact marks. Match the camera, light, poses and attachments when assessing alternatives.

## Surfaces, layered materials, relief and inking

* Bind a shared finish with `material.bind(mesh,finish,uv)`. For a mapped surface builder with split seams, call `b:shade()` after final geometry edits when you need smooth normals across UV copies. Use `C.mesh(b)` from `spatial-construction` to retain explicit UVs and retrieve them with `C.mapping(mesh)`. The older `b:finish(surface)` directly binds a finish. Existing unmapped meshes can still use their project’s original UV recipe.
* Build layered materials in physical order when that helps the design. A plaster wall might start with foundation and old coats, then paint, exposed chips, damp and grime. Use the same seeded damage coordinates for geometry and printed marks. Keep large vector marks in tile pixels. Use repeating masks for small-scale wear and noise. Choose height and roughness under grazing light.
* Keep lettering and contours editable as paths. Use `artwork` for graphite, ink and washes. Place drawings in a 2D layer or reuse prepared colour data on a spatial surface. Vertex colours alone can carry forms where the lighting and geometric relief do the work.
* Choose texel density at the intended viewing distance. At 512 × 512, a colour and surface pair with mips takes about 2.67 MiB on each side of the upload. Reuse identical finishes. Check `material.stats().surfaces`, [project budgets](LUAU.md#surface-budgets) and replay counters at the expected view count. Compare a single detailed finish with shared stock plus a smaller variation layer when many pieces repeat.

## Retained geometry, assemblies and sharing

Build meshes once. Hold the handles and draw them with transforms. For movement, build a template with nodes, material slots and parts. Give each actor its own pose, controls, springs, emotions, palette and material overrides. Update an actor once before drawing multiple views. Test two instances side by side with different poses and finishes.

Expose meaningful controls such as seed, condition and fitted parts. Keep defaults deterministic and use separate random streams for independent features. Compare the same asset at several conditions, then at several seeds. Release references to inactive heavy sets in a showcase so the runtime can reclaim them. Manual `collectgarbage("collect")` is unavailable in the sandbox.

## Articulation, animation, emotion and sound

Use [rig](../capabilities/rig@0.2/README.md) or [character-pose](../capabilities/character-pose@0.1/README.md) for clips and inverse kinematics where they fit. Springs can carry delayed motion in cloth and accessories. Evaluate anticipation, contact and recovery as separate poses. [Character emotion](../capabilities/character-emotion@0.2/README.md) can layer gaze and reactions onto expressive silhouettes.

Pass timed events out of motion code. Have a sound module map them to synthesis or samples so a host can select its mixer and headless checks can run silently. Keep generators, reproducible seeds and playable sounds with the asset. Expose lamp anchors and glow values where the host needs to match scene lighting.

## Baker and prepared resources

Use [Baker](BAKER.md) for expensive repeatable builds. Keep cheap procedural work live. During preparation, build only the resources used by the host. Return `true` from `prepare()` when ready. Run long builds in a coroutine, yielding between expensive steps or with `K.new({yield_every=1600})` for vertex emission. Budget sampling and other work separately.

Use `prepared_mesh` for a synchronous constructor. For yielding construction, try `prepared_mesh_read` first and use `prepared_mesh_store` after a miss. With `spatial-surface`, clone `K.sources` to include both Luau providers. For `spatial-builder` use its `source`. Include every mounted recipe and policy file that affects output, and separate levels or tolerances in the key. Revise the product when the stored contract changes. Bind finishes and instantiate actors after a hit.

Run `vxl baker <new-directory> --project <project-path>` for a workshop. Stage products with the editable project as described in [prepared assets](PREPARED_ASSETS.md). Verify both live fallback and actual prepared hits. Keep generated captures and staging data out of shared source directories.

## Inspect and show

Choose checks according to the asset’s use and risks. Reuse [mesh inspection and posed clearance](MESH_INSPECTION.md) across the collection. A static prop can usually be checked in the intended scene. Reserve detailed measurements and capture sets for features that warrant them.

1. Pass builder buffers with labels to `C.inspect` before retention. Review named triangles, measured errors and positions. Use `solid=true` for closed components, `check_uv=true` for mapped surfaces and `intersections=true` where contact matters. Check completion as well as findings.
2. Sample important poses using the actual draw transforms, palettes and morph amounts. Use `C.clearance` between parts with the required gap in scene units. Check in-between poses for moving joints. A sampled pass covers the tested positions only.
3. Inspect retained geometry and prepared output. Use `vxl inspect-mesh` for a standalone native mesh product. Keep metadata with the recipe for logical connectivity checks. Record unique geometry, per-view submissions, preparation time and hit counts, retained bytes, product sizes and rendering costs separately.
4. When comparing alternatives, use the [replay workflow](CONTROL.md#replay-and-capture) with matched views and lighting. Include gameplay distance, plus close-ups, grazing light or dark views where relevant. Check contact, tiling, readability and clipping.

## Game integration

Map shared dependencies through `[[assets]]` and pin the required providers in `game.vxl.toml`. Verify relative imports and logical paths used for Baker keys. Describe placement, facing, collision, controls and instance ownership in the host example. Keep gameplay separate from the reusable asset.

For playable deliveries, run `vxl validate GAME --prepared --first-tick` on the host source and on the result of `vxl pack`. Replay a representative trace, then open the package in Play. The [isolated delivery check](../verification/toolkit/README.md#isolated-delivery) stages products and tests the package from an empty root. Record which checks were actually run.

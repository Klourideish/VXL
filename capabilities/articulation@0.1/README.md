# articulation@0.1

Pin `articulation@0.1` on 0.4 and use `local A=require("articulation")`. This Luau module uses `spatial-render@0.8` and `spatial-path@0.1`. It owns no actor state and draws nothing. Keep immutable bind data on the template, mutable pose buffers and support locks per actor. Evaluate once on each changed visual sample and share the result between views.

All vectors are dense `{x,y,z}` number arrays. Use finite model units, radians, one-based joint indices and one coordinate space throughout each solve. Validated triples allow absolute components up to 1e10. Work at scene scale above the 1e-10 direction tolerance. Hot matrix products and point transforms assume valid inputs.

## Frames and skin

- `A.transform()` gives identity. Pass a named spatial transform to use the renderer’s f32 convention `T Ry(yaw) Rx(pitch) Rz(roll) S`. Pass an affine matrix to validate and copy it, preserving reflection, shear and non-uniform scale.
- `A.zyx(x,y,z,roll?,yaw?,pitch?,sx?,sy?,sz?)` uses Luau numbers and `T Rz(roll) Ry(yaw) Rx(pitch) S`. Angles default to zero, independent scales to one. Mixing the two constructors on multi-axis poses changes the result.
- `A.compose(parent,child)` multiplies column-major matrices with translation in elements 13–15. `A.point(m,x,y,z)` includes that translation. `A.vector(m,x,y,z)` omits it. Use `A.inverse(m)` to move points back to local space. Singular frames fail.
- `A.inspect(m)` reports determinant, maximum absolute dot between distinct columns, maximum squared-length error and a positive-handed `rigid` check at 0.001. Keep reflection or scale outside a dual quaternion palette. The renderer validates the actual dual palette. Use affine skinning for intentional stretch.

```luau
local bind=A.inverse_bind(A.frames({{0,0,0},{0,1,0},{0,2,0}}))
local posed=A.spline({{0,0,0},{0,1,.1},{.3,2,.2}},2,{guide={0,0,1}})
local rows=A.palette(bind,posed)
```

`inverse_bind(rest)` freezes inverses of 1–128 global joint frames relative to the mesh. `palette(bind,posed,out?)` computes `posed[i] * bind[i]` for each joint. Give each skin slot its own ordered arrays. Optional `out` reuses its rows and truncates stale entries. Use a dedicated buffer with unique rows, disjoint from the inputs and any published snapshot.

`A.weights(p,segments,override?)` is a bind-time aid. Select 1–128 eligible `{joint=1,a={...},b={...},radius=.3}` segments for this region to avoid bleeding across nearby parts. Coincident ends make a spherical influence. Squared linear falloff uses distance to the closest point on each segment. Contributions combine per joint. The strongest four win, ties favor the lower joint number. Returns four indices, four normalized weights and the discarded fraction. Padding pairs zero with zero. An explicit map such as `{[7]=.8,[12]=.2}` replaces the calculation entirely. More than four positive overrides or no coverage fails. Retain authored seam and hard-surface overrides, then inspect difficult poses.

When generating prepared geometry include `A.source`, your recipe and all numerical dependencies in Baker inputs. Include `.vxl/modules/spatial-path@0.1/main.luau` if using its spline. Runtime-only pose changes need no geometry revision.

## Limbs and bounded chains

```luau
local elbow,tip,report=A.two_link(shoulder,grip,.75,.48,{
    pole={0,0,1},bend=-1,max_angle=2.8,extension=1.04,
})
if report.limited then showReachError(report.residual) end
```

`pole` is a **direction** projected perpendicular to the target axis, default +Z. `bend` is +1 toward this projection or −1 away. A parallel pole selects the least aligned basis axis deterministically. A coincident target uses `axis` (default +Y). Choose directions explicitly near singular poses. Check `pole_fallback` and `axis_fallback`. Equal links may fold exactly to the root.

`min_angle` and `max_angle` limit flexion in [0,π], straight at zero. Optional `min_reach` and `max_reach` further restrict endpoint distance. `extension` is the maximum uniform length ratio, default 1. Stretch begins only beyond the unscaled far limit. Invalid or empty intervals fail. The report includes requested `distance`, achieved `reach`, `flexion`, `stretch`, `limited` and endpoint `residual`. Preserve analytical rigs where they express the desired mechanism more directly.

`A.limit_rotation(q,axis,limits)` accepts a local XYZW quaternion and local twist axis. It normalizes, decomposes as swing × twist, limits swing to `swing` in [0,π] and signed twist to `[twist_min,twist_max]` within [−π,π]. Omitted limits allow full range. Returns the resulting quaternion and `{swing,twist,limited,singular}`. At an ambiguous perpendicular half turn the reference twist is zero.

`A.chain(points,target,options?)` solves a fixed-root chain of 2–64 joints using bounded backward and forward distance projections. Supply a seed pose with nonzero links. `pole` breaks straight-line symmetry. `limits={[2]={max_angle=1.2}, [3]={hinge={0,0,1},min_angle=-.6,max_angle=.3}}` restricts interior joints. Cone angles are unsigned relative to the incoming link. A hinge projects both directions into its plane and takes the signed turn about the given normal in solve space. A singular projected reference falls back to a perpendicular basis. Use 1–64 `iterations` (default 12) and positive `tolerance` (default 1e-5). Returns the best constrained pose visited and `{iterations,residual,converged,max_link_error}`. A distant or constrained target can remain unreachable. This is a local solver. Choose the seed deliberately for a direct seek, or retain and reset continuity state per actor. The implementation applies the [FABRIK mathematical approach](https://andreasaristidou.com/publications/papers/FABRIK.pdf) independently in Luau.

## Flexible deformation

- `A.frames(points,options?)` transports a +Z seam by minimal rotation along +Y tangents for 2–128 distinct adjacent stations. Supply the first seam direction in `guide`, or accept +Z. Endpoint chords and interior angle bisectors supply tangents by default. Override with one direction per point in `tangents`. `roll(fraction)` gives absolute roll about +Y relative to the transported seam at normalized cumulative chord distance. A collapsed or reversing tangent requires a new station or deliberate split. Returns frames and `{length,fallback}` for sampled chord length and initial guide fallback.
- `A.spline(points,intervals,options?)` uses centripetal spatial-path interpolation with distance sampling, derivative tangents and the same transport. Supply 2–128 controls and 1–127 intervals. Optional path `resolution` is 4–128 per segment, default 24. Use `frames` directly when a path is already sampled.
- `A.flow(intervals,path,side?)` returns a ready palette for a normalized +Y bind rail. This preserves a separate, fixed-reference seam convention. `path(u)` must return three numbers and support tangent samples at u ± .004 beyond the ends. The reference is +X for side 1 (default) or −X for −1. At its antipode the fallback preserves +Z. Do not apply inverse bind twice.

## Moving contacts

```luau
local desired,lock,reason=A.plant(actor.lock,freePad,weight,platform,generation,.35)
actor.lock=lock
local knee,pad,info=A.two_link(hip,desired,.9,.73,{pole={1,0,0}})
local error=A.contact(desired,pad,floorNormal)
```

The host owns surface selection, support generation, contact state and gameplay. Use a new nonnegative integer generation for a replaced support. `A.pin(support,world,generation)` stores an immutable support-local offset. `A.follow(lock,support,generation)` reprojects it or returns nil with `missing` or `replaced`. `A.plant` acquires on first positive weight, blends toward the lock while held and releases on weight zero, missing or changed support, or optional break distance exceeded. Check `acquired`, `held`, `released`, `missing`, `replaced` or `overreach`. Reset on cuts, or reconstruct from known acquisition time on a seek. Advance this state in update only.

`A.contact(target,actual,normal)` returns signed normal gap, tangential slip magnitude and Euclidean distance. These are point measurements. For surface clearance require completed `spatial-construction` inspection and clearance with `verified`, `ok` and a clear result.

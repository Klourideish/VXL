# Efficient asset authoring in VXL

**Build ordinary game assets directly at the complexity their use warrants.** Start with the closest expected camera, the lighting, the number of visible copies and what the player can do. Establish scale and silhouette in a plain finish. Spend the next vertices or texels on the feature whose absence is most visible.

## Choose detail by use

Mix these approaches freely. A kitchen can have simple cupboards, one working drawer and a closely inspected handle. Each needs a different level of detail.

| Intended use | Where to spend detail | What to check |
|---|---|---|
| Everyday environment | Recognisable outline, plausible thickness, contact with supports, shared finishes | Inspect a representative group in the host at gameplay distance. Check scale, seams and obvious repetition. |
| Featured interactive object | Grip, moving boundaries, exposed interiors, pivots and clearances | Exercise the requested action in context. Check contact and sightlines through travel, including reversals where relevant. |
| High-detail showcase | Close silhouettes, compound curves, convincing joints, legible marks and changing reflections | Compare matched near and grazing views. Inspect difficult poses and measure the costs that matter to the brief. |

Use [Precision](PRECISION.md) when fitted millimetre sections, coordinated sweeps, separate print plates or mechanisms justify it. [Adaptive surfaces](../capabilities/spatial-surface@0.1/README.md) suit curved forms that need controlled approximation. Use a simpler indexed part or [profile solid](PROFILES.md) where it gives the same visible result.

## Place the geometry first

1. **Build at the intended density.** Choose vertices for changes of direction, radius, taper and attachment. Span flat runs directly. Inspect curves side-on before adding samples. Avoid relying on retrospective decimation. VXL’s [adaptive draw levels](FOUNDATION.md) can reduce distant work after the master is authored. Use [the armchair example](../assets/shared/ashcombe@0.1/INTEGRATION.md#adapt-a-piece) to compare finish choices on the same geometry.
2. **Give structure real depth.** Model through-holes, visible returns, gaps, overhangs and recesses that show parallax or cast a distinct shadow. Keep a simple collision shape where contact matters. Colour and surface normals cannot open a hole or stop a moving part.
3. **Design the highlight.** A single chamfer (`segments=1` in `C.extrude`) can catch light along an exposed edge. Round the section where its outline shows. Author radial normals around a grip, flat normals on broad faces and separate normals at creases. Keep UV, material and motion splits even where positions coincide.
4. **Keep construction credible.** Turn grain with each board, carry seams into corners and put wear where hands or feet reach. Compare under moving light. A highlight that should move belongs in the shape, normals or finish.

A recessed panel uses two mitred bands and a flat centre per panel face. This [spatial-builder](../capabilities/spatial-builder@0.1/README.md) adaptation takes three nested rectangles with corresponding corners in counterclockwise XY order. Supply `{x,y,z,nil,u,v}` points for each ring. In the example, the front face places lip, trough and field at 22, 6 and 17 mm from centre.

```luau
local function panelFace(b, lip, trough, field)
    local function band(outer, inner)
        for i = 1, 4 do
            local j = i % 4 + 1
            b:face("#FFFFFF", outer[i], outer[j], inner[j], inner[i])
        end
    end
    band(lip, trough)
    band(trough, field)
    b:face("#FFFFFF", field[1], field[2], field[3], field[4])
end
```

Nine quads give 18 triangles per face. Each quad has separate vertices for crisp edges. The lever uses five stations of six points each, with most changes near the return. Both sides use one lever mesh with different transforms.

## Sample the material where it changes

| Asset | Model | Put in the finish |
|---|---|---|
| Table or cabinet | Top thickness, leg taper, drawer gaps and projecting pulls | Board tint, grain along rails and stiles, rubbed edges |
| Window or cornice | Deep reveal, sill projection and major steps | A narrow repeating cross-section for fine beads and coves |
| Kettle or ceramic jug | Rim, handle opening and the curves that define the body | Glaze roughness, decoration and fine scratches |
| Pump or machine housing | Casing, prominent flanges and vents visible through the part | Shared fastener marks, brushed grain, painted labels and shallow grooves |

Give wood and brushed metal more samples **across** the fibres. Preserve bends by drawing both edges of a stroke in the original coordinates before projecting onto a shorter tile. For isotropic stone or stippled paint, keep comparable physical texel spacing in both directions. Size printed marks for their narrowest readable stroke. Check mip levels for disappearing lines and repeating patterns.

This lightweight finish uses one UV chart with U across the section and V along it. Retain explicit UVs with [`C.mesh`](../capabilities/spatial-construction@0.1/README.md#retain-geometry). Bake once during preparation and call `timber(mesh)` once per compatible mesh. Reuse the result across frames.

```luau
local M = require("spatial-material")
local V = require("spatial-variation")
local wood = M.bake({width=320, height=57, seed=4709, relief=1.86, layers={
    {color="#8C482B", roughness=.36},
    {color="#431A0C", opacity=.31, height=-.03,
     mask={kind="noise", scale=34, scaleY=3, seed=43, octaves=2, low=.3, high=.74}},
}})
local trim = M.bake({width=512, height=16, relief=1.75, layers={
    {color="#808080", roughness=.502},
    {color="#C4AE90", height=.23, roughness=.38,
     art={{path="M206.5 -1V17", width=5}}},
    {color="#3B2920", opacity=.63, height=-.04,
     mask={kind="noise", scale=124, scaleY=14, seed=403, low=.56, high=.78}},
}})
local function timber(mesh)
    return V.bind(M.bind(mesh, wood), trim, {1.331,0,.03,0,1,0}, {1,0,0,0,13,0})
end
```

The second map repeats pores 13 times along V while the bead stays at the same U. Neutral grey preserves the base colour in [modulate mode](../capabilities/spatial-variation@0.1/README.md). VXL derives normals from height gradients. Place adjacent strokes at different heights and vary roughness to shape the highlight. Two layered finishes cost extra samples and different page pairs can split batches. A single finish often suits a unique part.

## Reuse and measure

- Reuse sections, attachment conventions, immutable meshes and material handles. Vary placement, tint or UV phase before making another tile. Keep moving state per instance. Include recipe inputs and revisions in [prepared keys](PREPARED_ASSETS.md). Separate packages still carry their own copies.
- Estimate M0.33 storage by summing texels over all mip levels. A [colour sheet](../capabilities/spatial-material@0.4/README.md) uses four bytes per texel. A layered finish uses eight including packed normal XY, roughness and emission. Even with constant roughness and no glow a 512 × 512 layered tile costs about 2.67 MiB.
- For flat markings, evaluate distance to each shape during preparation. Use `math.clamp(.5 - distance / pixelWidth, 0, 1)` for edge coverage with negative distance inside. Store colour via `M.prepared_sheet` and `M.sheet` if local relief can be sacrificed.
- Measure unique products, retained CPU data and required GPU texels separately. Check visible instances, `spatial_draw_calls`, `gpu_surface_required_bytes`, `gpu_sheet_texel_payload_bytes` and frame times in a representative [replay](CONTROL.md#replay-and-capture). Sharing a mesh saves storage without guaranteeing a single draw. Compare like cameras, lighting, poses and packaging.

## Deliver in proportion

Use the [existing host and library](../assets/LIBRARY.md) where possible. Ordinary assets need no dedicated exhibition. Add behaviour only when requested or required in use. For a collection, verify one representative construction early, then check the group and exceptions such as extreme dimensions or moving joints. Share setup, integration notes and captures across the collection. Apply [mesh and clearance checks](MESH_INSPECTION.md) to the relevant risks and [verify the actual host package](ASSET_CREATION.md#game-integration) when delivering a playable build.

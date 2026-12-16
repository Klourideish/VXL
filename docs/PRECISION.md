# Precision · dimensioned asset authoring

Use these techniques for a close-up control, a fitted joint or a surface with legible markings. Start with [efficient asset authoring](EFFICIENT_ASSET_AUTHORING.md) for the rest of a scene. This edition of the Precision guide uses the standard M0.33 providers directly. The worked example needs no separate prop library.

## Establish scale and fit

Measure a few meaningful spans. Treat openings, wall thickness and hardware travel as separate constraints. Put the origin at a useful reference such as a hinge plane. Name the front face and the local axes. For a millimetre drawing in a metre-based host, apply a uniform scale of 0.001 once. Adjust your camera, near plane, light sizes and contact distances to the scene scale.

Block out the silhouette in a diffuse finish first. A projecting fastener needs a socket in the parent solid. Model visible reveals between assembled parts. At close range, use one continuous profile for a moulded edge. Sparse straight spans and carefully sampled corners usually give a better result than uniform subdivision.

## Choose a section

| Form | How to construct it | Inspect |
| --- | --- | --- |
| Cover, disc or faceplate | Draw XY outlines and extrude along Z. Round corners in plan before bevels. | Keep the bevel below half local thickness and check narrow webs. |
| Opening or well | Add a through contour or cut a pocket from the front. For a stepped rim, inset the intended opening. | Leave a floor and room for the return bevel. Check boundaries for contact. |
| Rounded shell | Grow successive outer contours to the crown, then narrow toward the back. | Keep the cap footprint and any inner reveals stable. Check the final envelope after adding the rim. |
| Grip or tapered transition | Loft corresponding perimeter samples at increasing axial stations. Start with width, height, corner radius and centre per station. | Split caps and sharp shoulders. Keep the seam and corner landmarks aligned. |
| Turned fitting | Sample axial position and radius. Close a pole with one vertex where the radius reaches zero. | [Ashcombe’s turned profiles](../assets/shared/ashcombe@0.1/parts.luau) separate seam UVs while preserving normals. |
| Rail, piping or thread | Transport the section along a path. Keep its radius below the local bend radius. Use a helix for a near thread. | Resolve closure roll on loops. Terminate open ends inside ferrules or the parent. |
| Stitch, slot or fluted knob | Space features by physical pitch. On a loop, distribute residual length evenly. Start with six samples per groove. | Review grazing highlights. Use a texture for distant threads that do not affect the silhouette. |

Use [spatial-construction](../capabilities/spatial-construction@0.1/README.md) for profiles and retained meshes, [spatial-surface](../capabilities/spatial-surface@0.1/README.md) for controlled surface sampling, [spatial-path](../capabilities/spatial-path@0.1/README.md) for curves and [spatial-builder](../capabilities/spatial-builder@0.1/README.md) for explicit triangles. Preserve authored normals and UV splits when registering a seam.

## Fit a moving part

1. Start with the [plate, vent and recessed panel](PROFILES.md). The example uses `C.inset`, `C.extrude`, `C.inspect` and `C.mesh`. Use the local thickness and pocket depth to locate a moving control. Keep its travel and resting position separate from the housing dimensions.
2. As a sizing exercise, consider a 60 × 60 × 7 mm housing, a 20 mm radius circular well 5 mm deep and a 19 mm radius button. The nominal radial gap is 1 mm. Account for the flutes and bevels before accepting that gap.
3. Define joints parent first, in the assembly’s rest frame. Apply parent motion, pivot translation, joint motion and inverse pivot translation to the part’s rest transform. Specify angles in radians and travel in the same units as the part. Share immutable geometry and give each instance its own pose. See [articulation](../capabilities/articulation@0.1/README.md) and [assemblies](../capabilities/spatial-assembly@0.1/README.md).
4. Use [mesh inspection](MESH_INSPECTION.md) on the housing and control. Check the solid report and signed volume. Measure actual mesh clearance at both travel limits and any intermediate near-contact extrema. An incomplete check leaves the clearance unknown. Repeat after changing the geometry or pivot.

## Select and share finishes

Prepare a neutral surface once, then apply instance tints. Inspect it in a broad highlight and a small source moving across an edge. The [living room finishes](../assets/shared/ashcombe@0.1/finishes.luau) show how to separate pattern generation from [object assembly](../assets/shared/ashcombe@0.1/collection.luau).

| Material | Useful treatment |
| --- | --- |
| Moulded plastic or rubber | Start with a fine, low-contrast field about 8–11 mm wide. Test roughness before increasing relief. |
| Paint, brass or brushed metal | Preserve the edge profile and a stable reflection. Align brushed grain with the part. Put oxide or scuffs on a separate local patch. |
| Timber | Run long grain along the board and carry it over the edge. Give end grain a separate chart. |
| Leather or woven fabric | Choose grain or weft spacing in physical units. Check the pattern on tight bends and distant copies. |
| Glazing | Use a single thin pane for a display. Reserve refracting solids for closed shapes with measured wall spacing. See [optics](../capabilities/spatial-optics@0.1/README.md). |
| Paper, markings or illuminated displays | Keep ink legible at the nearest and typical viewing distances. Separate the emissive region from the substrate. |

## Print, wear and changing readings

Give printed areas a non-repeating UV chart. Convert a physical width into a pixel budget using the closest view. A 36 × 12 mm label at 32 pixels/mm occupies 1152 × 384 texels before mip levels. Check narrow strokes and contrast under oblique light. For editable marks use [artwork](../capabilities/artwork@0.2/README.md) or [custom vector lettering](../games/bento-brawl/letter.luau). Use [material sheets](../capabilities/spatial-material@0.4/README.md) for colour-only artwork. Rasterise only artwork and fonts you can use.

For changing numbers, arrange glyphs in a strip and change the selected region at pose time. A switch can also gate a lamp or its brightness. Prepare the sheet and geometry once. Keep the ink slightly clear of coincident faces. Combine permanent labels with the base where practical.

## Prepare and verify

Reuse a template for repeated parts. Record every script and numerical file that affects construction, including entry code when dimensions live there. Supply the actual logical paths to the [prepared asset workflow](PREPARED_ASSETS.md). Give parameter sets distinct stable keys. Resolve state in update once, then draw the same pose in additional views.

For a distant tier, reduce rotational samples and hidden thread turns first. Retest the silhouette at the transition distance. Review a neutral orbit, subdued fill, a narrow beam and a low-angle key. Check lettering, lipped seams, glass edges, dark grip detail and reflections with displays off. Compare [preparation, retained bytes and rendering](FOUNDATION.md) separately. See [the integration walkthrough](PRECISION_INTEGRATION.md).

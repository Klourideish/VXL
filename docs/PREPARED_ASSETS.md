# Preparing editable assets

VXL adds [derived draw streams](FOUNDATION.md) to native mesh products. One immutable payload can serve several recipes. Production packages may link a product to a verified sibling. Keep them together. Local products can also reuse the simplification result for identical master bytes across project recipes. Rebuild from source for construction checks.

Use [Baker](BAKER.md) for expensive immutable geometry, surfaces or vector artwork. Keep Luau responsible for animation, event timing, poses, material placement, physics and independent instances. Bake during a bounded `prepare()` hook.

For repeated work on an editable directory, VXL_LOCAL_PRODUCTS=1 enables a bounded local write queue for native prepared products. The current project's resolved bytes and recipe identify each entry. Mounted products take priority. A hit can skip builder callbacks, including their author-time measurements. Disable the option for a full construction audit. Baker always captures fresh products. See [cache controls](FOUNDATION.md).

## Project workflow

1. Compare `vxl replay` preparation, retained bytes and frame costs before choosing what to bake. Enable `VXL_PROFILE=1` when stage attribution is needed.
2. Build the mesh on a miss. For explicit UVs call `spatial-construction.mesh(data)` before `prepared_mesh_store`. Supply skin, corrections and normals at construction. Bind material handles afterwards. A prepared hit skips the builder, so retain any named metadata needed at runtime in the recipe.
3. Give each recipe a stable label and explicit revision. Include every source that changes constructed bytes, including both paths from `require("spatial-surface").sources` when using that provider. Include all shape parameters, seed, density, tolerance, sampling and UV policy in the key. Bump the revision when native construction changes affect output. Keep shipped input paths and line endings stable.
4. Run `vxl baker NEW_DIRECTORY --project PROJECT`. The versioned envelope checks identity, payload length and digest. Only the generated `assets/cooked/native/*.vxc` subtree belongs in staged input. Do not list products as dependencies of their own recipes.
5. Prefer the [isolated delivery check](../verification/toolkit/README.md#isolated-delivery) to stage a clean project, bake, pack, load from an empty root and check the trace. Review hits, misses, rejected products and runtime construction separately. Validate source and package at first tick.

[Room preparation](../development/ashcombe/main.luau) · [Headless inspection](MESH_INSPECTION.md)

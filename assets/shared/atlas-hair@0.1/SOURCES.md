# Character & Hair · provenance

This is an authoring study for VXL M0.33. The six adult descriptions, clothing layouts, hairstyles, ornaments, comb texture equations and motion response are original to this project. No scan, photograph, downloaded hairstyle, imported wardrobe or externally rendered character image is mounted. The portrait builds its own hair from the selected parameters.

## Reused resources

* The shared [ATLAS 0.2 kit](../human@0.2/README.md) supplies the mathematical human construction, topology, anatomical fields and rig data. See the preserved [licence record](../human@0.2/LICENSES.md), [CC0 text](../human@0.2/CC0.md) and [file manifest](../human@0.2/provenance.json). These record the upstream MakeHuman Community graphical inputs at MPFB 2 commit 232321450cb8f1090efb30dd70465c6749dc94d6. No new external inputs were acquired. The CC0 record covers the upstream graphical assets. The native program and authored Luau have their own provenance.
* The [Surface & Light kit](../atlas-light@0.1/README.md) supplies lights.luau unchanged and the source for surface/studio.luau, brush.luau and paint.luau. The adapters add an in-view attachment callback, appearance-aware material keys, personal iris colours, skin multipliers, garment charts and the Soft clothing sheet. surface/performance.luau adapts the existing human@0.2 rig.luau sampler to accept an alternating stride. All changes live in the new kit.

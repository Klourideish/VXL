# ATLAS 0.2 · Character & Hair 0.1

Use this extension with the [anatomical basis](../human@0.2/README.md) and [Surface & Light](../atlas-light@0.1/README.md). The hair chart fits a cut to the posed actor’s head. Shape, pigment, garment pattern and spring motion remain editable.

## Try one portrait

Run `.\vxl.exe workbench development/atlas-hair-portrait` from the developer root. Use **Left** and **Right** to turn the view. Compare the [single subject](../../../development/atlas-hair-portrait/subject.luau) with the [host](../../../development/atlas-hair-portrait/main.luau). Start with a copy and change `wind`, then try `style` or `light`. The face and hair use one sampled pose.

## Construct a variation

- [Preset parameters](cast.luau) supply six starting points and six cuts. [Recipe helpers](recipe.luau) create descriptions with named controls.
- [Scalp](scalp.luau), [locks](locks.luau), [pins](pins.luau) and [groom](groom.luau) fit and assemble the geometry. Keep each actor’s [motion](motion.luau) state separate.
- The [manifest](../../../development/atlas-hair-portrait/game.vxl.toml) mounts the clothing, surface and motion adapters. Preserve the logical paths when copying the mounts.

Follow the [integration guide](INTEGRATION.md) to change a cut or override one lock. See [sources and credits](SOURCES.md).

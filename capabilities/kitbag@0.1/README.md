# Kitbag

Pin `kitbag@0.1` with VXL runtime 0.2 or later. One bag holds individually identified equipment and any number of loadouts. Each item supplies a string `slot` and can carry game-owned fields such as a name, tier and rolled attributes.

```luau
local Kitbag = require("kitbag")
local bag = Kitbag.new(24, 2)
local sword = assert(Kitbag.add(bag, {slot = "weapon", name = "Wayfarer", power = 4}))
assert(Kitbag.equip(bag, 1, sword.id))
assert(Kitbag.equipped(bag, 1, "weapon") == sword)
assert(Kitbag.unequip(bag, 1, "weapon") == sword)
assert(Kitbag.remove(bag, sword.id) == sword)
```

`add` shallow-copies the supplied item and assigns a monotonic integer ID. Equipment replaces the prior item in the same slot, which stays in the bag. Equip rejects an item already worn by another loadout. Remove rejects equipped items. Capacity includes equipped items. Check the return value before spending currency or deleting a world pickup. The bag is plain serializable data. Save and validate it with the game’s codec, including game-specific item fields, IDs and loadout references. Treat stored IDs and slot definitions as immutable.

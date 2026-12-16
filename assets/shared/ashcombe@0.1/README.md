# Ashcombe 0.1 · Residential living room

**VXL Asset Collection 001** · M0.33 · Twelve original static furnishings for a contemporary British home.

A low sea-green sofa and a clay-coloured reading chair pick up two threads in a wool rug. Pale oak, a dark turned pedestal and a painted bookcase keep the timber varied. Flax curtains, a ceramic lamp and small brass fittings carry the colours through the room.

[How to use the pieces](INTEGRATION.md) · [Local dimensions](DIMENSIONS.md) · [Furnished example](../../../development/ashcombe/README.md)

| Luau ID | Construction | Slots |
|---|---|---|
| `sofa` | Three seats, loose backs, softened welts, short splayed feet and three scatter cushions | oak, cloth, accent, stripe |
| `armchair` | Exposed timber frame, reclined back and striped lumbar cushion | oak, cloth, stripe |
| `coffee_table` | Bullnose top, tapered legs and an open slatted magazine shelf | oak |
| `side_table` | Dark-stained turned pedestal, recessed tray top and brass collar | oak, brass |
| `tv_cabinet` | Reeded fronts, bar pulls, centre shelf, removable books and receiver | oak, brass, contents |
| `bookshelf` | Sage cupboard, oak shelves, inset panels, removable books and ceramics | paint, oak, brass, contents |
| `tv` | Slim bezel, forked feet and a smoked idle screen with a fixed window reflection | housing, screen |
| `floor_lamp` | Weighted base, bronze stem, pull chain and pleated shade | brass, shade |
| `table_lamp` | Fluted celadon body, brass fittings and drum shade | glaze, brass, shade |
| `radiator` | Pressed panel, top slots, wall brackets, valves and copper tails | enamel, vent |
| `curtains` | Two gathered drops on a bronze rail with rings, finials and three brackets | rail, linen |
| `rug` | Stepped lozenges, woven border, bound ends and irregular fringe | kilim, binding |

[![Furnished Ashcombe room in VXL Play](../../../docs/images/Ashcombe.png)](../../../development/ashcombe/README.md)

## Editing

[Collection](collection.luau) holds the IDs, finish assignments and default tints. The four recipe files cover [seating](seating.luau), [woodwork](woodwork.luau), [lighting and fittings](fittings.luau) and [textiles](textiles.luau). [Parts](parts.luau) builds the final sections directly. It samples curves at corners and changes in profile, keeps long straight stretches sparse and preserves separate normals at hard edges. Splayed legs finish on a level plane.

[Finishes](finishes.luau) generates all nine tiles in Luau. Oak has more samples across the grain. Two crossed fibre fields give the seats and ticking their texture. The radiator has real pressed ribs and one small repeating slot image. The rug spends most of its bytes on the woven design and most of its triangles on the fringe. Colours and patterns were authored here without imported models or textures.

These pieces have no gameplay, moving parts, light emitters in the scene or collision bodies. Lighting, the window view, room shell, framed print, plants and coffee-table dressing belong to the example host. The curtains are intended for a wall, with the fabric seen from the room.

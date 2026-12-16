# Authoring an ATLAS character

## Start with a saved character

The [portrait host](../../../development/atlas-hair-portrait/main.luau) draws one character. Its [subject](../../../development/atlas-hair-portrait/subject.luau) combines Maren with the High tide cut and chestnut colours. Edit a copy of the subject or use [the preset definitions](cast.luau). No external data or compiler is needed.

Preserve the [manifest mounts](../../../development/atlas-hair-portrait/game.vxl.toml). In particular, the character-specific Surface & Light adapters mount under assets/light, the optional stride sampler mounts at assets/human/rig.luau and the anatomical data still come from human@0.2. The actor uses centimetres, +Y up and +Z towards the front of the face. The camera and lights use metres. Angles are radians.

The provider set consists of articulation 0.1, spatial-construction 0.1, spatial-material 0.4, spatial-optics 0.1 and spatial-render 0.8, with spatial-path 0.1 through articulation. The common hair chart, mesh and motion functions can also be used independently of the character presentation adapter.

## Compose a new recipe

The following Luau can replace the return statement in a new subject.luau in the portrait host. It starts from Rue, borrows the cut from Maren and adjusts one front lock. No sex selector is used by the hair system.

```luau
local Recipe = require("./assets/hair/recipe")
local r = Recipe.make(6)
r.name = "Sorrel"
r.body = table.clone(r.body)
r.body.cheekHeight = .56
r.hair = Recipe.cut(1, 2, .66, .42)
r.hair.length = 2.18
r.hair.part = .34
r.hair.sweep = -.46
r.hair.pin = nil
r.hair.regions = {outer={highlight=.09, width=1.08}}
r.hair.locks = {
    ["front/-1/2"]={lift=.045, length=.88, bend=.054},
    ["wisp/1/1"]={hide=true}
}
r.wind = .41
return r
```

For independent palette edits, clone r.look and replace its arrays before changing them. Recipe.make copies the mutable controls and references the preset body, look and nested lock tables. Treat shared tables as immutable. Lua numbers are written with nine significant digits. `Recipe.write(r)` expects plain data with contiguous lists or string-keyed dictionaries. It serialises the known top-level fields only.

### Recipe schema

| Key | Meaning |
| --- | --- |
| version, name, role | Schema 1 and display identity |
| body | Named [ATLAS 0.2 controls](../human@0.2/README.md), including stature, face, build and proportions. Missing fields use the shared human defaults |
| look.skin, look.iris | Three skin multipliers and an 8-bit RGB iris colour. The preset ranges are a useful starting point |
| look.cloth, look.pattern, look.freckles | Four hex swatches for base, shadow, accent and piping. Pattern 1–6 selects the vector layout. Freckles use a 0–1 strength |
| hair | Full named cut, shape values, pigment and optional overrides |
| style, surface | 1 Natural, 2 Soft, 3 Anime or 4 Illustrated. Use `U.defaults(style)` from the mounted studio for a fresh set of Surface & Light controls |
| light, wind | 1 studio, 2 daylight, 3 interior, 4 chiaroscuro or 5 nocturne. Wind ranges from 0 to 1 |

### Hair controls

Use **Recipe.cut(cutIndex, dyeIndex, shine, ombre)** for a complete table. Cuts and swatches are indexed in [cast.luau](cast.luau). The bounds below define the explored range. They are independent authoring controls, with different visibility in each mode.

| Name | Range | What changes |
| --- | --- | --- |
| mode | waves, quiff, coil, pony, braid, bob | Selects the field. Use a matching preset as the starting point |
| length | .32–4.1 | Fall or gathered length in normalised head units. One unit equals actor.scale × actor.map.head centimetres. Short cuts reduce this span. This is a design coordinate, not arc length |
| density | .64–1.22 | Number of perimeter lanes and discrete guide groups |
| volume | .26–1.42 | Crown lift, curtain depth and ponytail spread |
| part | −.58–.58 | Lateral start angle of the part |
| sweep | −1–1 | Curvature of the part and direction of forelocks |
| hairline | −.15–.18 | Angular offset. Positive values bring the front lower |
| peak | 0–1 | Central hairline drop, adjustable in source |
| fringe | .06–1 | Extent of the front locks, longer towards the eyes |
| frame | .05–1.54 | Temple fall. At .18 or below the extra locks are omitted |
| curl, bend | 0–1, 0–1.1 | Oscillation strength and large-scale bending. The coil, braid and pony use different path families |
| layers | 1 or 2 | Curtain count on loose cuts. Also affects crown density and ponytail lanes. The quiff keeps one short curtain |
| taper | .18–1 | Tip contraction of regular locks. Braids, ties and coils have their own profiles |
| base, light | #RRGGBB | Root and reflected pigment colours |
| shine, ombre | 0–1 | Streak and specular strength, then tip colour blend |
| stiff, weight, damping | .1–1, .1–1, .12–1 | Excursion and speed, mass response and decay of oscillation |
| pin | compass, bolts, blossom or nil | Optional attachment on the combed temple area. Omit to remove it |

Individual edits are applied in [locks.luau](locks.luau). A region key such as `outer` applies to that group. A lock key such as `front/-1/2` overlays the region settings. Signed sides are in model space. The index starts at one. Regions are part, edge, side, outer, wisp, front, temple, tail, tuft and tie. The last three use keys such as `tail/3`. Wisp indices follow sparse curtain lanes. Altering density can change the positions and available indices. Use `length` and `width` as positive multipliers, `lift` and `bend` for mid-curve offsets, `shift` and `depth` for tip offsets, `highlight` for extra pigment and `hide=true` to suppress a lock. Start with offsets below .08 head units. Recheck coverage after changes. Do not remove an entire required mesh group.

## In a host

1. In a preparation coroutine, request `G.prime()` once for the shared comb texture. Use `U.prime()` to prewarm the adjustable non-Soft grades when switching finishes. `U.build(r.body, uniqueStem, r.look)` returns the actor and four compatible surfaces. Use different stable file stems for different prepared actors.
2. `G.fit(person.actor)` returns the personal chart. `G.build(chart, r.hair, comb, true)` builds and inspects the initial parts. Share the result until a construction value changes. Inspect edited presets offline before distribution.
3. Give each actor its own `D.new()` state. Resolve `pose, frames = H.sample(person.actor, seconds, options)` once in update. The optional stride field is a phase angle. Call `D.sample(spring, chart, hair, frames, dt, wind)` once for the visible simulation, using the 120 Hz host step. Reset the state after discontinuities. For paused sampling use dt zero.
4. Sample `U.light`, bind `U.coat` and call `U.draw` as in the host. Its final callback runs inside the same spatial view. There, call `G.draw(groom, palette, hair, style, layer)`. Layer 1 draws the complete hair. Layers 2–5 isolate the bulk, fringe over scalp, scalp and bare head. The body and hair palettes are distinct. Never integrate a spring in draw.
5. Prepare the project with Baker. Keep the prepared paths from the archive, including any mapped iris, material, skin and comb products. No full-resolution hair mesh is written to disk. The authoring recipe and fitted head determine it each time.

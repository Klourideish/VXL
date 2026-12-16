# ATLAS · Surface & Light 0.1

This Luau library gives [ATLAS 0.2](../human@0.2/README.md) four finishes and five lighting rigs. The example below uses the Sora description from the anatomical kit. Substitute your own description to change the subject.

## A single portrait

Run the following from the developer root.

```powershell
.\vxl.exe new portrait --with 'articulation,spatial-construction,spatial-material,spatial-optics,spatial-render'
```

Append the settings below to the **freshly generated** `games/portrait/game.vxl.toml`. Copy [the mount rows](mounts.toml) to the end of that file. Keep the paths exactly as written.

```toml
simulation_hz = 120
canvas_width = 1280

[capacity]
version = 1
profile = "small"

[capacity.simulation]
script_mib = 144
```

Replace `games/portrait/main.luau` with the following code and run `.\vxl.exe workbench portrait`. For hair and garments use the separate [portrait manifest](../../../development/atlas-hair-portrait/game.vxl.toml) with its specialised adapters.

```luau
local U = require("./assets/light/studio")
local H = require("./assets/human/human")
local cast = require("./assets/human/examples")
local A = require("articulation")
local person, slot, pose, view, light
local time = 0
local style = 3
local d = U.defaults(style)
d.softness = .35
d.ink = .44

local function sample()
    local frames
    pose, frames = H.sample(person.actor, time, {motion="sequence"})
    local eye = person.actor.bind.eyeL
    local center = A.point(frames.head, 0, eye[2]-2, eye[3]-6)
    for i=1,3 do center[i] *= .01 end
    view = {target=center, center=center, span=.36, angle=.24, pitch=0, edges=false}
    light = U.light(1, time*.58, 0)
    slot = U.coat(person, style, d, light, frames, slot)
end

local task = coroutine.create(function()
    U.prime()
    person = U.build(cast[11][2], "sora")
    sample()
end)
return {
    prepare=function()
        local ok, message = coroutine.resume(task)
        if not ok then error(message, 0) end
        return coroutine.status(task) == "dead"
    end,
    update=function(dt)
        time += dt
        sample()
    end,
    draw=function()
        vxl.clear("#33414A")
        if slot then U.draw({0,0,1280,720}, view, slot, d, light, pose) end
    end,
}
```

### Ownership and units

* Run `U.prime()` once in a preparation coroutine. It requests six roughness grades for each layered material from VXL. This makes the sliders inexpensive during play.
* `U.build(description, name)` yields during preparation. Use a unique, simple lowercase file stem for each actor. The description supplies the exact input to `H.build`. Actor products are immutable. On a miss, the authoring callback supplies the raw attribute lanes. A neutral adult supplies shared registration coordinates for the surface treatments. No new anatomical fields are fitted.
* `person.actor` is an ordinary ATLAS actor. Sample once per actor per update. All views share that exact pose, blink correction and set of frames. Bind coordinates are centimetres. Camera target, lamp centre and vertical span are metres. Camera angle, pitch and light offsets are radians.
* `U.light(rig, phase, swing)` samples a rig. Zero phase holds its authored elevation and key azimuth plus swing. Animate phase for a ±1.25 radian sweep with a smaller elevation change. The return light and rim track the key. Keep the same phase across views. Rigs 1–5 are Studio, Daylight, Interior, Chiaroscuro and Nocturne.
* `U.coat(person, style, dials, light, frames, previousSlot)` binds a finish. Call it in update when the pose, rig or finish changes. Pass nil for a new slot and retain the result. A slot is mutable. Use distinct slots for simultaneous views with different lighting, even for the same actor and style.
* `U.draw({x,y,width,height}, view, slot, dials, light, pose)` submits a view. Set `edges=true` for triangle inspection. Match height, width, span, angle, pitch and target for an exact pair. The optics pass uses the same posed eyes with a 0.04 mm depth offset. Projected ink strokes are additional draws. Neither pass edits the actor.

### Art direction

Start from `U.defaults(style)`, which returns a fresh table. Style indices follow `U.styles`. Pass values inside these ranges.

| Key | Range | Effect |
| --- | --- | --- |
| tone | −1 to 1 | Cool to warm multiplicative tint, neutral at zero. This affects skin and clothing. Edit the five swatches in paint.luau for independent skin, lip, brow, shirt and shorts colours. |
| roughness | 0.10 to 1 | Surface gloss and eye response. Layered roughness selects the nearest of six grades. The anime face chart changes highlight width. |
| highlights | 0 to 1 | Reflective response, eye glaze strength and graphic accents. Zero removes the clear pass. Painted iris flecks remain. |
| softness | 0 to 1 | Softens key and fill balance, contact response and the width of the illustrated anime terminator. |
| ink | 0 to 1 | Projected line weight, up to 2.8 logical canvas units per side before depth rejection. Zero avoids all four stroke draws. |
| energy | 0.52 to 1.45 | Exposure or cel light intensity. Keep at one for comparing unaltered presets. |

| Style | Roughness | Highlights | Softness | Ink |
| --- | ---: | ---: | ---: | ---: |
| 1 · Natural | .55 | .39 | .57 | 0 |
| 2 · Soft | .43 | .32 | .81 | 0 |
| 3 · Anime | .24 | .65 | .31 | .53 |
| 4 · Illustrated | .78 | .21 | .39 | .82 |

For a quieter illustration try style 4 with ink .35, tone −.22 and softness .56 under Interior. For a more graphic face try style 3 with softness .18 under Chiaroscuro. Use the Lights view to check that a decision works as the light crosses the nose.

## How the looks work

**Natural.** The neutral cage supplies one coordinate for each vertex. Paint blends warm pools at the ear, cheek and nose into cooler eyelids, with pressure shadow under the lower lip. Existing brow and lip lanes give a more local edge. A seeded 256² material layers subtle variation and microrelief over that colour. Separate marks lower roughness at the lips, nose and eyelids. Warm ground return, low emission, softened normals and screen contact suggest skin diffusion. Radial oscillators colour the iris between pupil and limbal ring. A second transparent glass draw samples a generated light tent for a moving reflection in addition to the tiny painted catchlights.

**Soft.** The broad face normal contributes up to 45% on the front planes. The nostril and lip masks retain local curvature. Muted shadow contrast, cheek glaze, smoother gloss and a bright lower iris arc keep the face legible in the coloured environment. Increasing the fill has a stronger effect on the orbit than adding another gloss lobe.

**Anime.** The native cel response handles the large planes. A separate moving field controls the face. Transform the key direction by the head basis, then evaluate horizontal direction × face x, forward direction × a quadratic dome and vertical direction × brow height. Subtract local terms at the nose, orbit, mouth and jaw. Apply a smooth threshold and a rig-specific colour ramp. This moves the nose shadow across the bridge as the head turns, independent of the viewer. Elevated normals reduce double shading. The 72² sheet is factored into fixed row and column functions, live terms and a lookup table. Update only when the rounded direction, rig or relevant dials change. Eye bands and lash colour follow deformation.

**Illustrated.** Petrol underpainting wraps the temples. Warm orange cheek planes, broken violet hatches, short light marks and seeded pigment variation stay on the character as it moves. A weak quantisation of local shading normals breaks the highlight into planes. Ink weight controls the projected accent behind the silhouette. See brush.luau for the vector paths and noise layers.

## Adapting the kit

| File | Change here |
| --- | --- |
| paint.luau | Swatches, anatomical masks, projected coordinates, face normal blending and eye ring indexing |
| brush.luau | Iris formula, lamp cards, roughness and relief recipes, moving shadow field |
| lights.luau | Sky, ground, lamp power, travel, exposure profile, graphic tint and backdrop |
| studio.luau | Defaults, prepared resource identities, cache signatures, view submission and optics |

Use distinct rig names. The graphic ramp cache keys on the rig name. Put custom lights into the rig list before sampling. Keep the first five positions stable for existing recipes. When adding a new dynamic uniform, include it in the coat signature if it affects the sheet.

Baker hashes the mounted recipe files and parameter vector. The original actor and eye products remain available, along with four attribute variants and a UV version of the eye mesh per actor. Each load compares every decoded position and index against the corresponding ATLAS mesh. The body reuses the original influence and correction arrays. The eyes use the same two bones and retraction rule. The equality check covers rest positions and triangle indices. It does not compare post-skin pixels or prove equality of arbitrary custom rigs. The eye mapping assumes 662 vertices per globe and the exact ATLAS 0.2 ring order. A different anatomy release requires a new correspondence check.


See [the source record](SOURCES.md).

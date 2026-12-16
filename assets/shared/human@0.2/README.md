# ATLAS 0.2 · Anatomical Expression

Build adult characters with the [twelve recipes](examples.luau) and the [minimal host](../../../development/atlas-starter/main.luau). See [graphical provenance](LICENSES.md).

## Build a new adult

Copy the mounts in [game.vxl.toml](../../../development/atlas-starter/game.vxl.toml) with their logical paths intact. Use a schema 3 project with runtime 0.4, articulation@0.1, spatial-render@0.8 and spatial-construction@0.1. The resolver also pins spatial-path@0.1. The minimal host declares 112 MiB of script capacity. The example recipes are optional if you supply your own descriptions. Keep each version in separate logical mounts or separate projects.

Replace the recipes declaration in the minimal host with this example. Each entry holds a name and a partial description. Unspecified controls default to zero except height, which defaults to 172 cm.

```luau
local recipes = {
    {"Ash", {height=174, form=-.36, muscle=.44, fat=-.23, forearms=.61,
        cheeks=.47, chinHeight=-.3, eyeTilt=.32, browOffset=.27, mouthSlant=-.2}},
    {"Vale", {height=188, form=.71, legs=1.14, torsoLength=-.44,
        shoulders=1.14, muscle=1.3, lats=.65, definition=.73, coverage=-.18,
        headSize=-.39, jaw=.88, browAngle=.37, socketDepth=.36}},
    {"Nova", {height=170, form=-.67, headSize=.83, lowerFace=-.77,
        eyeSize=1.46, opening=1.03, iris=1.36, eyeTilt=.51, jaw=-.87,
        faceLength=-.33, bridge=-.67, noseWidth=-.36, legs=1.34}},
}
```

Keep the original control cage, vertex order, prepared keys and skin palette together when adapting a rig. Regenerate products after editing construction inputs.

## Construction API

```luau
local H = require("./assets/human/human")
local lo, hi = H.range("eyeSize") -- -2, 2
local d = H.describe({height=166, eyeSize=.44, lidFold=.33, muscle=.46})
local person, pose
local job = coroutine.create(function()
    person = H.build(d, "ash")
    pose = H.sample(person, 0, {motion="rest"})
end)
local function prepare()
    local ok, why = coroutine.resume(job)
    if not ok then error(why, 0) end
    return coroutine.status(job) == "dead"
end
```

- Use `H.controls` for ordered names and `H.range(key)` for their lower and upper bounds. `H.describe` returns a new, clamped table. Unknown keys, non-numbers and NaN raise errors.
- Call `H.build(description, stableName?, observe?)` in a preparation coroutine. Use a distinct lowercase file-safe name for each prepared description. The optional `observe(meshTables, actor)` hook receives the body buffers during construction on a miss. Omit the name in geometry probes to force evaluation. The builder checks basic topology on both products. Full posed intersection and clearance queries are separate.
- The immutable result contains `bind` points in centimetres, the resolved `body`, two retained meshes, `hit`, `eyeHit`, `bytes` and `triangles`. Positive X is the person's left, Y up, Z forward. `H.anchors` contains one-based surface vertex identifiers. The feet and crown set uniform scale **after** the proportion maps.
- Advance your clock in update. Call `local pose, frames = H.sample(person, seconds, options)` once for each changed sample. Use `H.draw(person, pose, model)` inside one or more spatial-render views. Each actor owns its time and sampled transforms. Do not mutate the shared meshes or the cached template.
- For an editor, run `H.warm()` during preparation. On release of a slider, start a coroutine calling `H.edit(d)`. Resume in small batches, retaining the previous person until it returns. A live body uses draw chunks with shared smooth normals. Do not run the full preparation audit in update. Copy the edited parameters into a source recipe and bake the result.
- The two cached products use revision 2, a stable numeric string of every resolved control and input hashes for the schema, nine skin chunks and three construction modules. An edit to a coefficient or rig invalidates the appropriate prepared key. Use Baker to stage new products. The [starter](../../../development/atlas-starter/main.luau) builds the products from the included data.

## Operating ranges

Use **−1 to +1** as the conventional envelope, starting around ±0.35 for portraits. The centre is an authored blend. This is a design range without a population or clinical interpretation. **Height** alone takes 148–202 cm. The fields in the last column below allow **−2 to +2**. The other fields stop at ±1. The UI marks the central interval on extended sliders. Values beyond it use regional responses, with reduced gains for narrow structures. Moving all controls to their endpoints together is unsafe.

| Panel | Controls and effects | Extended |
|---|---|---|
| Eyes | eyeSize scales both sockets and inserts. opening sets aperture. eyeTilt elevates the outer corner when positive. eyeShape concentrates height at the centre. eyeSpacing, eyeLevel, socketDepth and eyeHeight control separation, elevation, recession and local lid height. | eyeSize, opening, eyeTilt, eyeSpacing |
| Lids | lidFold, underEye and innerEye control the upper fold, lower bag and inner corner. iris and pupil alter concentric rings. browAngle, browHeight and browOffset control orbital shape and asymmetry. | iris |
| Nose | noseWidth, noseLength, bridge, noseCurve, noseTip, noseBase, tipWidth, nostrils. Positive bridge projects forward. Positive noseTip lifts the tip. | bridge |
| Mouth | mouth changes width. lips, corners, cupid and mouthLevel change fullness, corner elevation, Cupid's bow and placement. lipBalance shifts the central lip line. mouthSlant adds a small left/right difference. | — |
| Skull | headSize scales around the neck. faceWidth, faceLength and lowerFace affect transverse, overall and suborbital proportions. vault, skullDepth, forehead and contour shape the forehead height, occiput, frontal projection and oval-to-square contour. | headSize, faceWidth, faceLength, lowerFace |
| Jaw | jaw changes mandibular width. jawAngle, jawDrop, chin, chinHeight, cheeks, cheekHeight and fullness shape the jaw angle, jaw depth, chin projection and height, cheekbone relief, level and soft volume. | jaw |
| Detail | ears, brow, noseRoot and noseOffset control ear scale, temple structure, upper nasal width and asymmetry. | — |
| Build | height, form, muscle, definition, coverage, fat, taper, waist. form runs from feminine (−1) through intermediate to masculine (+1). Positive taper broadens the upper torso relative to the middle. | muscle, waist |
| Torso | shoulders, neck, neckLength, torsoLength, chest, breast, hips, buttocks. neck controls girth. chest is thorax circumference. breast and buttocks use form-dependent regional responses. | shoulders, neck, neckLength, torsoLength, hips |
| Muscle | deltoids, pecs, lats, abs, upperArms, forearms, quads, calves. Each changes the corresponding muscle region. The back response is concentrated at the lats. | All except abs |
| Limbs | legs and arms control chain length. thighs changes tissue volume, hands and feet change scale, fingers changes digit length. | legs, arms, hands, feet |

## How to combine controls

1. Set stature, form and length ratios first. At fixed height, adding leg length also reduces the relative scale of the trunk and head. Skull and eye enlargement use separate maps. To enlarge the eyes while retaining the same iris fraction, leave iris near zero.
2. Place the jaw, malar region and orbital planes before editing the nostrils, vermilion or lid contours. Try one of browOffset, mouthSlant and noseOffset around ±0.2 to break symmetry. After changing eyeSize, check closure and a profile.
3. Use muscle for overall development and fat for the full-body distribution. The adult response grid interpolates both at each form endpoint. Above unit muscle the extra gain is shared across regional fields. Positive definition strengthens a spatially filtered lean-muscle difference. Coverage adds a smooth soft-tissue displacement, shifts the adipose blend slightly and attenuates relief. It can soften a powerful physique without removing its frame. The fitted garment smooths some of this detail.
4. Balance large pecs and lats with shoulders. The fit makes additional room for the arms at crowded settings. Broader hands, thighs or hips increase arm separation. The step shortens under higher joint load. These corrections are continuous approximations.
5. Compare a single parameter, then inspect the interacting extremes in profile, in wireframe, through a blink and through reach and step. Add a recipe to the probe for a new production character.

## Performance controls

`motion` accepts `"sequence"` (default, 12 seconds), `"rest"`, `"bind"`, `"reach"` or `"step"`. Use explicit values to override automatic channels. `smile`, `blink`, `jawOpen` and `curl` use 0–1. `brow` uses −1 to +1. `gaze` takes horizontal radians clamped to ±0.38. Positive `lookDown` turns downward, clamped to −0.24…+0.29 radians. `turn`, `nod`, `ankle` and `toes` accept radians directly. Use modest angles and verify motion.

```luau
local pose, frames = H.sample(person, clock, {
    motion="rest", gaze=.18, lookDown=-.04, brow=.21,
    smile=.55, jawOpen=.34, blink=0,
})
```

The hinge is fitted from an opening target. Its movement has no teeth, tongue or speech solver. Gaze uses separate rotating inserts and a shared closure field. Full closure can leave a fine seam. The four-influence palette approximates the mouth corners and shoulder folds. Individual extreme choices may look angular or make contact. See [data rights](LICENSES.md).

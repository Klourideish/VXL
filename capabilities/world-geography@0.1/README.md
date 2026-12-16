# world-geography@0.1

An optional native finite survey. Select this provider, `voxel-world@0.1` and compatible spatial providers. The atlas also uses `artwork@0.2` for displaying plates and `spatial-scene@0.5` for terrain. The current geological recipe and civil charter are one proposed temperate island composition. This first pin does not expose a universal continent generator.

```luau
local G = require("world-geography")
local Art = require("artwork")
local survey = G.open({seed = 1843, north = 58, south = 48, depth = 1536})
local pixels, image
local function prepare()
    if not survey:ready(true) then return false end
    pixels = survey:plate(1)
    image = Art.image(1000, 1000, pixels)
    return true
end
local function switchChart(n)
    survey:plate(n, pixels)
    image:replace(pixels)
end
-- Later in draw(alpha)
-- image:draw(120, 24, 640, 640)
```

## Generation

Use one survey per game. `open(options)` starts a background worker. `ready()` polls and commits the finished snapshot. Passing `true` permits a short sleep of 6 ms during preparation. `revise(options)` requests a complete new recipe. Keep the old snapshot visible until a successful poll. `swap()` exchanges the two complete surveys or returns false when unavailable. Starting another revision relinquishes the previous comparison. Close old terrain before replacing a pinned snapshot. Do not use worker completion time to schedule recorded gameplay.

| Setting | Default | Range and units |
|---|---:|---|
| seed | 1843 | integer 0–999999999 |
| relief | 1 | emerged uplift multiplier 0.55–1.6 |
| sea | 0 | −60 to 60 metres |
| rain | 1 | multiplier 0.5–1.8 |
| north, south | 58, 48 | 28 ≤ south ≤ 70, south ≤ north ≤ 74 virtual degrees |
| wind | 1 | 1 from west, −1 from east |
| depth | 1536 | 512–4096 metres below datum |
| plates | resolved count | prefix of the 13 chart layers |
| edits | empty | ordered list of `{x,z,radius,lift}` in metres. Radius 64–3500, lift ±180, sum of absolute displacements ≤ 2048 |

## Queries and views

Use eastings X and southings Z in the half-open interval [0, 32000). Elevation Y increases upwards. All distances are metres. The origin sits at the north-west edge.

- `catalog()` returns regional totals, generated sites, partner and building recommendations, routes, relics, caves, suggested landings and a SHA-256 survey signature. The signature covers the recipe, principal physical arrays, towns, routes and tunnel geometry. Record the build and recipe too. The timing array gives physical, underground plus society, plate and total worker milliseconds. Total includes hashing. `bytes` estimates retained survey data including a 2 MiB allowance for variable metadata.
- `cell(x,z)` returns the exact analytic bed, exposed water level, cover material, vertical geological boundaries and void intervals at that point. Each layer is a pair of lower elevation and material code. `height` precedes void cutting. `surface` is water or bed. Consult the resident grid for final quarter-metre geometry. The containing district supplies climate, formation, flow, score and drainage path. A path row contains X, Z and stage at the next station. Width and flow describe the reach even where a point lies on its dry bank. The path caps at 1,024 steps, while `run` counts the complete distance to tidewater.
- `plate(layer, reuse?)` copies 1000 × 1000 straight RGBA texels into a supplied Luau buffer or creates a new one. Layer numbers follow the [field guide](../../docs/WORLD.md#survey-plates). Narrow watercourses, cave outlines and roads are enlarged for readability. Each texel represents 32 m. The geophysical data has 64 m spacing.
- `terrain(options)` returns the [paged voxel grid](../../docs/PAGING.md). Supply a stable id, a 0.25 m cell and the ordered materials. The configured depth supplies min_y. The registered sampler pins its immutable survey. Use `focus`, `pump` and `close`. Only the separate resident voxel construction API accepts edits.
- `horizon(x,z,radius)` starts one visual proxy job and returns false if another is outstanding. Radius must be 128–4096 m and admitted. `sky(wait?)` takes its completed result once, otherwise returns nil. Bind each material and use an identity transform. Keep the last horizon until the new one is ready. Six concentric grids share sampled boundary elevations. The near centre is open for local pages. Keep the camera within 19 m of a fresh centre at a 48 m local radius. The surveyor suppresses this proxy inside caves.

Material codes 1–6 distinguish pasture, tilth, woodland, heath, dry grass and wet grass. Codes 7–14 follow the catalogue rocks. Codes 15–21 follow its seven resources after the barren entry. Topsoil, sand and non-solid water use 22–24. Horizon-only clusters use 25–28 for foliage and 29 for bark. The field example sets the secondary soil face on grass caps.

See [world authoring](../../docs/WORLD.md) and [resources](../../docs/RESOURCES.md).

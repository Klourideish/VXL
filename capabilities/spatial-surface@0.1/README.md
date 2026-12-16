# Spatial surface 0.1

Pin `spatial-surface@0.1` with runtime `0.4` for new surface recipes. It extends [spatial-builder](../spatial-builder@0.1/README.md) through the resolver. Existing projects keep their original geometry and prepared keys. Keep the base provider for assets that depend on exact vertex order. Add [spatial-construction](../spatial-construction@0.1/) for [inspection and clearance](../../docs/MESH_INSPECTION.md), [perforated solids](../../docs/PROFILES.md) and retained UVs.

## Articulated arch

This open tube follows a sampled spine. The centre curve and cross section have separate local error tolerances. The marker fixes a station at the midpoint of the curve parameter. The skin and V coordinate follow measured distance along the polyline.

```luau
local K = require("spatial-surface")
local C = require("spatial-construction")
local path, sample = K.adaptive(function(t)
    return 2*t-1, 3*t*(1-t), .1*t
end, {tolerance=.003, marks={.5}})
assert(not sample.limited, "check curve near "..sample.worst_t)
local b = K.new()
b:beginRegion("sleeve")
local rail = b:rail(K.segments(.09,.002), path, function(u,v)
    local a = 2*math.pi*u
    K.weight(b,v,4) -- Five palette transforms supplied at draw time
    return .09*math.cos(a), .06*math.sin(a), "#256F81"
end, {guide=K.Z, split=true})
b:endRegion()
b:boundary("stitch",rail.seam_u,"seam")
b:anchor("cuff",rail.seam_u[1])
b:shade()
local report = C.inspect(b,{check_uv=true})
assert(report.ok, report.issues[1] and report.issues[1].code or "incomplete inspection")
local mesh = C.mesh(b)
```

See the [Precision guide](../../docs/PRECISION.md) and [Bento Brawl builder](../../games/bento-brawl/shop.luau).

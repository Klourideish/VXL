# Spatial builder 0.1

Pin `spatial-builder@0.1` in a runtime `0.4` project. The resolver supplies [spatial-render](../spatial-render@0.8/README.md) and [spatial-material](../spatial-material@0.4/README.md). Use this Luau provider for parametric geometry built once during preparation. Keep contours, paint, anchors and articulation in the asset.

For rigid blocks and bone-mounted illustrations see [spatial-character](../spatial-character@0.2/README.md). [Geometry](../geometry@0.1/README.md) operates on 2D contours. [Spatial-path](../spatial-path@0.1/README.md) provides distance sampling along a spline. Feed its XYZ positions to a sweep when the camera, movement and geometry follow the same path.

## From a curve to a retained mesh

```luau
local B = require("spatial-builder")
local spatial = require("spatial-render")
local arch = B.bezier({-1,0,0}, {-1,2,0}, {1,2,0}, {1,0,0}, 36)

local function build(distant)
    local function density(n, m)
        return math.max(3, math.ceil(n/2)), math.max(1, math.ceil(m/2))
    end
    local b = B.new({density = if distant then density else nil})
    b:sweep(16, arch, function(u, v)
        local angle = u * 2 * math.pi
        local r = .04 + .04 * (2*v-1)^2
        return r * math.cos(angle), .63*r * math.sin(angle), "#B9904F"
    end, B.Z, {rows={7,18,29}})
    -- Brass collars use the same path landmarks at either detail.
    for _, j in {7,18,29} do
        local p = arch[j+1]
        b:oval("#EFD498", p[1],p[2],p[3], .09,.09,.09, 12)
    end
    return b:finish()
end
local nearMesh, nearTriangles = build(false)
local distantMesh, distantTriangles = build(true)
```

Keep both handles and submit the desired one with `spatial.draw`, or give them to [spatial-scene](../spatial-scene@0.5/README.md) for projected-size selection. For an articulated asset, construct [assembly](../spatial-assembly@0.1/README.md) templates once and share the same pose inputs between detail levels.

## Sampling, seams and normals

- `B.new({density=fn, yield_every=1600})` starts independent buffers. Both options are optional. Without a budget construction is synchronous. With a budget, run construction in a coroutine and resume it from `prepare`. Each builder yields after its own next batch of vertices. Budget expensive work outside vertex emission separately.
- `b:grid(n,m,point,wrapU?,wrapV?,sampling?)` uses **segment counts**. A wrapped axis needs at least three segments, an open axis at least one. The callback `point(u,v,i,j)` returns `x,y,z,color` and optionally `s,t` for the UVs (default X,Z). Parameters run from 0 to 1. Indices are one-based nearest samples in the nominal grid. For a 12 by 8 patch there are 192 triangles and 117 vertices, or 108 vertices with U wrapped. The lower-left to upper-right diagonal is consistent. Winding follows the cross product of the U and V derivatives. Use `{reverse=true}` to flip it.
- Wrapping shares indices, UVs and generated normals across the join. Leave an axis open for an atlas cut, sampling both endpoints. For a smooth normal across separate UV endpoints set `b.normals` to a flat XYZ array with a matching nonzero direction at both vertices. Separate patches can also give a hard crease. Pass `nil,true` to `finish` for flat shading. Explicit normals take precedence.
- `density(n,m)` returns two integer counts up to the authored resolution. Keep the wrapped minimum. The callback gets the actual parameters and rounded nominal indices at every level. Use parameters for continuous shapes and indices for authored sections. `sampling` can specify `lock_u=true` or `lock_v=true` for exact topology. `columns={...}` and `rows={...}` pin **zero-based** landmark numbers in the original resolution. A landmark snaps its nearest matching nominal sample or inserts a sample. This can raise the requested count. Adjacent patches should share the boundary sampling rule.
- `b:loft(n,sections,point,wrapU?,sampling?)` keeps every section. The callback `point(section,u,i,j)` returns the same point data as a grid. Interpolate profiles however the shape requires. Use `B.curve(n,f)` to collect the results of `f(t)` at n+1 evenly spaced parameter values, or `B.bezier(a,b,c,d,n?)` for a cubic XYZ curve with 14 segments by default.

```luau
local b = B.new()
local rim = {{0,.26}, {.08,.31}, {.34,.21}, {.39,.23}}
b:loft(32, rim, function(row, u)
    local a = u * 2 * math.pi
    return row[2]*math.sin(a), row[1], .7*row[2]*math.cos(a), "#398877"
end, true)
local mesh = b:finish()
```

## Sweeps and profiles

- `b:sweep(n,path,section,guide?,sampling?)` sweeps a closed cross-section along an open sequence of XYZ points. The callback `section(u,v,i,j)` returns local X,Y, colour and optional UVs. The initial guide is projected onto the plane normal to the tangent to define local Y. A parallel guide falls back to a deterministic axis. Frames follow the shortest tangent rotation. At a reversal, the last local X is preserved. Repeated samples can produce zero-area faces, but never a zero frame. An entirely coincident path is rejected. The builder does not distribute twist around a closed path.
- `b:pipe(color,path,radius,n?)` is a circular sweep. Radius can be a number or a function of v. A fourth value at a path point overrides the colour. `b:turn(color,origin,axis,profile,n?)` rotates rows of `{axialDistance,radius,optionalColor}` around a nonzero direction. Use `B.X`, `B.Y` or `B.Z` for principal axes. List rows in increasing axial order for outward cylindrical normals.
- `b:disc(color,origin,axis,radius,height,n?)`, `b:ring(color,origin,axis,radius,tubeRadius,n?,m?)`, `b:rod(color,p,q,radius,n?,endRadius?)` and `b:oval(color,x,y,z,rx,ry,rz,n?,power?)` append to the same buffers. The optional exponent applies a sign-preserving power to oval coordinates. `B.power(x,k)` and `B.mix("#112233","#DDBB66",t)` are available for custom profiles and hex colour interpolation.
- Existing 0.1 asset adapters set `legacy=true` on construction to preserve their projected pipe frames, open ring cross-seam and oval winding. Leave it unset for new work.

## Mesh data and Baker

`b:v(x,y,z,color,s?,t?)` returns a one-based vertex index. Append triangles with `b:tri(a,b,c)`. `b:face(color,...)` accepts convex boundary points `{x,y,z,color?,s?,t?}` and emits a fan. Buffers `p,i,c,uv` remain accessible for custom clipping and shared indices. `b:correct(dx,dy,dz)` appends one morph displacement. `B.weight(b,t,n)` blends between adjacent joints along n segments, assuming n+1 joints. For arbitrary skinning, set `joints` and `weights` directly with four entries per vertex. Provide complete arrays for any channels in use.

`b:finish(surface?,flat?)` returns a native mesh or bound material sheet, triangle count and vertex count. Keep the returned handle. A prepared mesh stores the geometry and deformation channels. Bind finishes separately after a hit, reconstructing UVs from the immutable mesh if needed. Keep bespoke UV construction live when it depends on data outside that mesh.

```luau
-- Run inside a coroutine resumed from the project's prepare hook.
local function prepareArch()
    local inputs = {B.source, "main.luau"}
    local label = "assets/cooked/bridge/arch.vxc"
    local params = "level=near,cols=16,path=36"
    local mesh, n, v = spatial.prepared_mesh_read(label, 1, params, inputs)
    if not mesh then
        local b = B.new({yield_every=256})
        b:pipe("#B9904F", arch, .08, 16)
        local raw = b:finish()
        mesh, n, v = spatial.prepared_mesh_store(label, 1, params, inputs, raw)
    end
    return mesh, n, v
end
```

`B.source` identifies the resolved provider file. List every other input by its mounted logical path, including the sampling policy. Distinguish variants by label and canonical parameters. Increment the revision when the recipe format changes.

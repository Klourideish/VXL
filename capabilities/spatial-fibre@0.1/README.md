# Spatial fibre 0.1

Draw thin, luminous material inside an existing spatial view. Use it for drifting dust, fine thread, auroral curtains or wisps. This optional native provider runs on runtime 0.4 with the spatial mesh, view and draw contracts. Pair it with `spatial-render@0.8`.

```luau
local S = require("spatial-render")
local F = require("spatial-fibre")
local C = require("spatial-construction")
local K = require("spatial-surface")
local b = K.new()
b:grid(48,32,function(u,v)
    local alpha = math.floor(145*math.sin(math.pi*u)*math.sin(math.pi*v))
    return u-.5, v, .04*math.sin(19*u+2*v), string.format("#9FF5E8%02X",alpha), u,v
end)
local veil = C.mesh(b)
-- Inside draw, t is the host's visual sample in seconds.
local function paint(t)
    S.view(0,0,1280,720,{eye={0,.5,2},forward={0,0,-1}},function()
        F.draw(veil,nil,{time=t,light=.2,emissive=.55,rim=1.2,flow=.08})
    end)
end
```

## Controls

Pass a bare retained mesh, an optional spatial model, and a table. Supply UV pairs through `spatial-construction.mesh`. U crosses the fibres, V follows them. Unmapped vertices use bind-space XY. Vertex and draw alpha scale optical thickness. RGB tints the scattered light. Standard `color`, `palette`, `dual_palette`, `morph`, `light` and `emissive` work. The pass always uses transparent depth testing without depth writes. Surface sheets, texture variations and ordinary opaque shading controls such as roughness and specular are outside this material.

| Parameter | Default | Range | Effect |
|---|---:|---|---|
| time | 0 | ±10⁷ | Caller-supplied time. Use the same value for simultaneous views. |
| density | 1 | 0–32 | Optical thickness multiplier |
| rim | 1 | 0–16 | Grazing scatter, strongest at the silhouette |
| erosion | 0 | 0–1 | Dissolve the least dense areas first. One makes the layer vanish. |
| scale | 1 | .001–1000 | Frequency of detail in bind UV space |
| flow | .12 | −100–100 | Signed travel along scaled V per unit time |
| grain | .8 | 0–1 | Mix uniform density with ridged detail |
| warp | 1 | 0–8 | Amount of transverse noise displacement |

## Behaviour and limits

The vertex stage shares VXL skinning, morphs, projection and normal transforms. Parameters occupy one extra matrix slot per draw. Material evaluation uses moving, nested value noise and two scales of derivative-filtered line detail over larger folds. Keep a smooth surface normal for clean silhouettes. The shader uses local two-sided diffuse light at source centres, grazing scatter, emission and camera fog attenuation. Extended emitter sampling, indirect probes, contact shading and the quality exposure curve remain on ordinary surfaces. A directional key contributes in conventional or cel views. Supply emission for a self-lit result.

The new colour pipeline emits `1 - exp(-opticalContribution)` per channel. Screen blending multiplies the remaining headroom, so reordering fibre layers against the same background preserves their sum up to framebuffer rounding. The calculation operates in the renderer's encoded colour target. It can only add light. Ordinary alpha layers interleaved with fibres remain order sensitive. This is an optical surface approximation. There is no ray-marched volume, scattering between layers or physical absorption of the background. Use opaque recessed geometry where darkness must interrupt the light.

Existing prepared mesh bytes, surface draws, vertex layouts and pinned contracts are unchanged. Older binaries lack this optional provider. Render cost follows covered pixels and layer count. Use replay with `--render --gpu-passes` and inspect `performance.gpu_pass_ms.translucent_color_and_lighting` at close range.

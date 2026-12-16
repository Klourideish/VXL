# Spatial ink 0.1

Pin `spatial-ink@0.1` with `spatial-render@0.8` on runtime 0.4. Use it for suspended pigment, dark smoke or a veil that absorbs the background. It shares the [fibre controls](../spatial-fibre@0.1/README.md) and uses an independent native draw contract.

```luau
local S=require("spatial-render")
local I=require("spatial-ink")
local C=require("spatial-construction")
local K=require("spatial-surface")
local b=K.new()
b:grid(32,32,function(u,v)
    local c=string.format("#151929%02X",math.floor(220*math.sin(math.pi*u)*math.sin(math.pi*v)))
    return u-.5,v,.06*math.sin(v*8+u*3),c,u,v
end)
local veil=C.mesh(b)
local function draw(seconds)
    vxl.clear("#BCC6CC")
    S.view(0,0,1280,720,{eye={0,.5,2},forward={0,0,-1}},function()
        I.draw(veil,nil,{time=seconds,density=3.1,grain=.93,warp=1.5,
            flow=.12,light=0,emissive=.6,erosion=.24})
    end)
end
```

Supply a bare retained mesh in an active spatial view. UVs default to bind XY. U crosses a sheet and V follows the flow. Pass `palette` or `dual_palette`, optional `morph` and tint `color` as for standard spatial draws. Controls have the same defaults and ranges as spatial fibre.

* `time`, `scale`, `flow` and `warp` move two low frequency currents and warp finer noise through them. `grain` blends the result with a uniform field. Zero gives smooth absorption.
* The erosion threshold removes thin areas first. At `erosion=1` nothing remains. Optical depth equals the product of vertex and draw alpha, `density`, the erosion mask and the local field. Alpha is one minus the exponential of negative depth.
* RGB sets the pigment colour. `emissive` retains a constant fraction and `light` adds local centre lighting on either side. `rim` increases the grazing response. Both light controls at zero give black extinction before fog. Pigment uses cone falloff, local distance attenuation and an optional conventional or cel key. It skips shadow rays, indirect probes, material sheets and specular response.
* This is a two-sided optical sheet. It uses ordinary encoded-target alpha blending, depth testing and no depth writes. Dark layers with equal colour accumulate absorption independent of order up to rounding. Coloured or lit layers can show mesh-sorting artefacts, especially when intersecting other transparent draws. Use soft boundaries and limit overdraw near the camera. There is no volume ray march or density shadow map.

The shader reads the existing per-instance optical matrix. Visible pipelines are created lazily. Prepared mesh bytes, runtime version and previously pinned material semantics stay unchanged. Binaries predating the provider cannot load projects that require it.

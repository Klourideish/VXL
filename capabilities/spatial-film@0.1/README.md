# Spatial film 0.1

An optional native material pass for wet porous surfaces, shallow pools and glazing. Uses VXL spatial mesh, view and draw contracts on runtime 0.4. Pair with [spatial-render 0.8](../spatial-render@0.8/README.md) and [spatial-material 0.4](../spatial-material@0.4/README.md).

```luau
local S = require("spatial-render")
local F = require("spatial-film")
-- stone and pane are results of spatial-material.bind(mesh, layeredFinish)
-- front is a simple bare mesh with vertex colours, e.g. a facade
local function show(cam, seconds, wet, stone, pane, front, facadeModel)
    S.view(0,0,1720,720,cam,function()
        F.setup({planes={{0,1,0,0},{1,0,0,-4}}, time=seconds,
            wetness=wet, background="#8695B1"})
        S.draw(front,facadeModel,{light=1})
        F.source(front,facadeModel,{light=1})
        F.draw(stone,nil,{plane=1,finish="porous",light=1,specular=.55})
        F.draw(pane,nil,{plane=2,finish="glass",light=.26,specular=.09})
    end)
end
```

## View contract

* Call `setup` once inside the active view, before sources or receivers. Provide one to three world planes as `{nx,ny,nz,d}` with a unit normal. The surface satisfies `dot(n,p) = d`. A source fragment must be at least .002 world units on the positive side. Point the normal into the scene you want to reflect. Wetness ranges from zero to one and defaults to one. Supply time in seconds for ripples. The default time is zero and the default background is black.
* `source(mesh, model?, options?)` adds a bare rigid proxy to every plane in this view. Up to 2,048 proxies are shared across the planes. Use ordinary model transforms, vertex colour, tint, light and emissive. Give moving objects the same sampled transforms as their visible counterparts. Sources can be outside the camera frustum. Draw their primary representation separately.
* `draw(sheet, model?, options)` submits the visible receiver. Use a layered finish with detail and no variation bank. Options extend the normal spatial instance settings with a one-based plane index (default 1) and finish (default `porous`). The porous finish darkens and narrows the lobe as the substrate wets. Glass and water retain their reflections at zero wetness. Choose glass vertex alpha for transmission. Move or hide the physical pool mesh in response to water level.
* Up to two camera views with visible receivers per frame. Each reserves three 1152 × 512 RGBA8 layers and one reusable depth attachment, 9 MiB at four bytes per texel. The targets are retained at the high-water mark. The pass reuses the spatial mesh pages, instance stream and layered finish data. It requires no new prepared format.

## Optical limits

The camera projection mirrors proxy vertices, clips against the plane and overscans by scaling clip XY by .83. Proxy colour includes sky response, emissive and fog. All proxies write opaque depth. Use simplified silhouettes and break up large emitters. Textures, recursive reflections and secondary shadows are omitted from the capture. In the receiver shader a perturbed normal offsets the projected lookup. A ten-weight roughness filter, edge fade and grazing response blend it into normal surface lighting. The extra dielectric highlight uses light centres, cone attenuation and range without a separate visibility query. The normal spatial lighting path still handles primary occlusion. Use physically modelled geometry for intersecting water levels. This provider models optical response only.

# Shared finishes and local variation

Pin `spatial-variation@0.1`, `spatial-material@0.4` and a compatible renderer such as `spatial-render@0.8`. Use this for repeated stock with different wear. For a unique prop, a single [flattened finish](../spatial-material@0.4/README.md) usually costs less to draw.

```lua
local M=require("spatial-material")
local V=require("spatial-variation")
local enamel=M.bake({width=512,height=512,layers={
    {color="#91A6A0",roughness=.36},
    {color="#829793",height=.025,mask={kind="noise",scale=72,seed=17}},
}})
local panel=M.bind(nil,enamel)
local function stained(seed)
    local dirt=M.bake({width=96,height=96,seed=seed,layers={
        {color="#684D37",roughness=.81,emission=0},
        {emission=4,mask={kind="noise",scale=4,low=.42,high=.68}},
    }})
    return V.bind(panel,dirt,{3,0,.25,0,2,0},nil,"coat")
end
-- Keep stained(42) and submit it with spatial.draw inside a view.
```

`bind(mappedBase, variationFinish, baseMap?, variationMap?, mode?)` returns a normal drawable sheet. The first argument must be a mapped layered finish. The second is a baked layered finish. Each optional transform maps the original chart independently. Six coefficients `{a,b,c,d,e,f}` give `(a*u+b*v+c,d*u+e*v+f)`. Omission means identity. Use finite invertible maps with coefficients at most 100000 in magnitude. Coordinates repeat. Split vertices for chart seams as usual. There is one source chart, no second arbitrary unwrap, stacking or runtime graph.

* **coat** uses the variation emission channel as coverage. Zero preserves stock, four replaces it completely, intermediate values blend colour, perturbed normal and roughness while attenuating stock glow. The coat itself cannot glow. Extend the desired coat colour beneath transparent regions to limit mip fringes.
* **modulate** (default) multiplies colour around neutral #808080, offsets roughness around 128/255, combines normal deviations and adds emission. Use a flat neutral layer beneath dirt. Each relief normal follows its own mapping.

Both paths filter two colour/detail pairs. The ordinary pipeline samples only its own finish. Different pairs of GPU pages can split draws. Reuse the base handle and bind outside the draw loop. Baker captures the two ordinary immutable recipes independently. The binding and maps are reconstructed by the script. A transform alone creates no product. Keep a stable stock seed and drive physical breaks and coat artwork from the same local damage description.

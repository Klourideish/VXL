# Pose kit 0.1

Pin `pose-kit@0.1` on runtime 0.4. It resolves the assembly, graph, articulation, renderer and snapshot providers. Declare any provider the project imports directly.
## Name the structure once

```luau
local Kit=require("pose-kit")
local template=Kit.new({
    nodes={{name="pivot"},{name="lid",parent="pivot",model={y=.4}}},
    parts={{name="plate",node="lid",geometry=mesh,material="brass"}},
    materials={{name="brass",roughness=.41}},
})
local read=template:request({
    nodes={"lid"}, parts={"plate"},
    sockets={hook={node="lid",offset={0,.3,0}},corner={part="plate",vertex=1}},
})
local a=template:instance()
a:prepare({x=3,sx=-1},{pivot={roll=.2}})
local snap=read(a,{contact={0,0,0}})
-- In each view call a:draw(). Use snap.points.hook for a sound or effect.
```

Use ordered arrays with unique names. Parents must precede children. Parts default to material 1 and accept a numeric skin slot. Share a template, geometry and requests. Each instance has separate native state. `prepare(root,locals,skins,styles)` commits one native pose. Edits have [assembly semantics](../spatial-assembly@0.1/README.md), including retained locals and numeric palettes. Styles accept names or numbers. Use one spelling for each edit. Pass the full bind local when resetting a joint.

Compile requests outside the loop. Node origins and offsets, vertices and barycentric points are world-space results. For a triangle use `{part="plate",triangle=3,weights={.25,.25,.5},revision=rev}`. Revision is optional. The second argument to the reader takes solved actor-local XYZ points such as path stations or contacts. Host placement is applied once. World targets from physics already include placement. Do not pass those as actor-local points. See [snapshot](../pose-snapshot@0.1/README.md) for budgets. Treat the returned tables as read-only. To inspect a part, add audit options to a clone of `snap.parts.plate`.

## Compile repeated formulas

`Kit.graph(n)` is the supported graph builder. Arithmetic on its handles records operations. For evolving layouts, use named fields and pack into a reusable dense row.

```luau
local Pose=require("character-pose")
local input=Kit.layout({"lift",{name="trim",width=2,default={0,0}}})
local g,j=input.graph,input.inputs
local hinge=g.transform({y=j.lift+j.trim[1],roll=j.trim[2]})
local program=g.compile({locals=template:locals({pivot=hinge})})
local row=input.pack({lift=.5})
Pose.prepare({{actor=a.raw,program=program,inputs=row,root={x=3}}})
local snapshot=read(a)
```

Layout fields can be scalars or fixed-width vectors. Supply defaults explicitly. Unknown fields, duplicates, bad widths and nonfinite data fail before graph evaluation. Pass a previous row to `pack(values,row)`. Keep symbolic operations in the [supported set](../character-pose@0.1/README.md), use `g.math` and ensure both branches of `g.choose` are valid. A graph anchor is in its authored space. A native committed node already includes the host. Graph skin output remains limited to the original contract. Use actor preparation for multiple independent skin slots.

## Retain a small history

* `Kit.history(n):push(t,points,cut?)` captures XYZ copies. Increasing timestamps append. The same timestamp replaces the last entry. Pass true on seek, respawn, teleport or a support change. `:at(name,t)` interpolates within a continuous interval and returns nil outside it or when either endpoint is absent. Never draw a trail across nil.
* `Kit.cache(n):get(revision,t,sample)` retains frozen copies keyed by exact time. A miss calls the pure function `sample(revision,t)`. A revision change empties the cache. Include every dependency, including host placement if caching world coordinates. For a moving host, record event-time world points in update or reconstruct placement at that time. A current root cannot reconstruct an earlier world event.
* Each holds 1–4096 rows, exposes `size` and supports `:clear()`. Bound the socket set as well. Keep one cache per actor or pure clip family. Avoid speculative reads of stateful animation or gameplay randomness.

## Reuse an ordered study

`Kit.study(spec)` builds a template in a resumable prepare coroutine. Call `model.warm()` until true and create actors via `model.new()`. Specify id, size, materials, explicit Baker inputs, optional revision and `params(key)`, an ordered list of `attach(add)` functions, and `build(recipe,key)` returning a mesh. A recipe calls `add(name,parent,recipe,material,skin,sharedKey,finish,uv)`. A nil recipe is a transform-only node. The shared key identifies the finished mesh including its surface and UV assignment. `inspect(mesh,key,finish,vertexCount)` can return retained bytes. `finish(mesh,finish,uv)` binds the material. Generated products live under `assets/cooked/ID/`.

`solve(pose)` returns named locals, numeric skins, actor-local sockets and numeric style edits. `actor:prepare(pose,root)` returns these local sockets for compatibility. `actor:snapshot()` caches the committed world result, including optional `spec.request`, until the next prepare. `model.metrics()` reports shared geometry costs. Keep the study actor in charge of all commits.

`Kit.checkedClearance(report,minimum)` accepts only a completed, successful clear report meeting the requested gap. Verify pose audits, facing, seam behaviour and sampling coverage separately.

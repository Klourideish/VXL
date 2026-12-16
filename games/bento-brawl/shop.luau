-- Retain original parts once and key the baked mesh against the editable recipe.
local K=require("spatial-surface")
local S=require("spatial-render")
local C=require("spatial-construction")
local Shop={meshes={},count=0,hits=0,triangles=0,bytes=0}
function Shop.make(source,name,recipe)
    if Shop.meshes[name] then return Shop.meshes[name] end
    local path="assets/cooked/bento/"..name..".vxc"
    local files={K.sources[1],K.sources[2],"cast.luau","shop.luau",source..".luau"}
    local mesh,n=S.prepared_mesh_read(path,1,"",files)
    if mesh then Shop.hits+=1 else
        local b=K.new({yield_every=2000})
        b:beginRegion(name)
        recipe(b)
        b:endRegion()
        b:anchor("originSample",1)
        mesh,n=S.prepared_mesh_store(path,1,"",files,b:finish())
    end
    local check=C.inspect(mesh)
    assert(check.verified and check.ok,name.." / "..(check.issues[1] and check.issues[1].code or "incomplete"))
    Shop.count+=1 Shop.triangles+=n Shop.bytes+=check.retained_bytes
    Shop.meshes[name]=mesh
    coroutine.yield()
    return mesh
end
-- A round-ended enamel stripe in the plane of the local panel.
function Shop.stripe(b,c,p,q,r,n)
    b:rod(c,p,q,r,n or 8)
    for _,v in {p,q} do b:oval(c,v[1],v[2],v[3],r,r,r,n or 8) end
end
return Shop

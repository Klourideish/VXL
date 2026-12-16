-- Shared unit solids. Axis-aligned bounds are [-.5,.5], including the stock for angled cuts.
local C=require("spatial-construction")
local K=require("spatial-surface")
local S=require("spatial-render")
local F={order={},meshes={},counts={},bytes=0,hits=0}
local inputs=table.clone(K.sources)
table.insert(inputs,"assets/general/forms.luau")
local builds={}
local function register(key,f)
    table.insert(F.order,key)
    builds[key]=f
end
local rect={-.5,-.5,.5,-.5,.5,.5,-.5,.5}
register("patch",function()
    local b=K.new()
    b:beginRegion("face")
    b:face("#FFFFFF",{-.5,0,.5,nil,0,1},{.5,0,.5,nil,1,1},{.5,0,-.5,nil,1,0},{-.5,0,-.5,nil,0,0})
    b:endRegion()
    return b
end)
register("shadow",function()
    local b=K.new()
    b:beginRegion("contact")
    local hub=b:v(0,0,0,"#FFFFFFCA",.5,.5)
    local rim={}
    for i=1,12 do
        local x,z=.5*math.sin(i*math.pi/6),.5*math.cos(i*math.pi/6)
        rim[i]=b:v(x,0,z,"#FFFFFF00",x+.5,z+.5)
    end
    b:fan(hub,rim)
    b:endRegion()
    return b
end)
local function profile(key,outline,bevel,hole)
    register(key,function()
        local d=C.extrude({contours={outline,hole},z0=-.5,z1=.5,bevel=bevel or 0,segments=1})
        -- Front and back start at bottom left. Keep each metre of unscaled perimeter a tile.
        for j=1,#d.uv,2 do
            if math.abs(d.normals[(j+1)/2*3])>.999 then
                d.uv[j]+=.5
                d.uv[j+1]+=.5
            end
            d.uv[j+1]=1-d.uv[j+1]
        end
        return d
    end)
end
profile("box",rect)
profile("chamfer",rect,.055)
profile("wedge",{-.5,-.5,.5,-.5,.5,.5})
profile("gable",{-.5,-.5,.5,-.5,0,.5})
profile("slope",{-.5,-.5,.5,.41,.5,.5,-.5,-.41})
profile("corner",{-.5,-.5,.5,-.5,.5,-.35,-.35,-.35,-.35,.5,-.5,.5})
profile("frame",rect,0,{-.45,-.44,.45,-.44,.45,.44,-.45,.44})
profile("portal",{-.5,-.5,-.435,-.5,-.435,.46,.435,.46,.435,-.5,.5,-.5,.5,.5,-.5,.5})
local stairs={-.5,-.5,.5,-.5}
for i=0,7 do
    local y=.5-i/8
    table.insert(stairs,.5-i/8) table.insert(stairs,y)
    table.insert(stairs,.5-(i+1)/8) table.insert(stairs,y)
end
profile("stairs",stairs)
local arch={-.5,-.5,-.39,-.5}
for i=0,12 do
    local a=i*math.pi/12
    table.insert(arch,-.39*math.cos(a)) table.insert(arch,.1+.32*math.sin(a))
end
for _,v in {.39,-.5,.5,-.5,.5,.5,-.5,.5} do table.insert(arch,v) end
profile("arch",arch)
local function circle(r,n)
    local pts={}
    for i=1,n do
        table.insert(pts,r*math.cos(2*math.pi*i/n))
        table.insert(pts,r*math.sin(2*math.pi*i/n))
    end
    return pts
end
profile("tyre",circle(.5,16),0,circle(.31,16))
profile("disc",circle(.5,12))
profile("post",circle(.5,8))
profile("hex",circle(.5,6))
-- Use spatial-surface's pole fans and winding. Chart the meridian by station,
-- with a split on the closing sector and one UV tip per fan.
local function turned(key,n,sections,smooth)
    register(key,function()
        local b=K.new()
        b:beginRegion(key)
        b:turn("#FFFFFF",{0,0,0},K.Y,sections,n)
        b:endRegion()
        local top=#b.c
        local function station(i)
            return (i-2)%n/n,1-(math.floor((i-2)/n)+1)/(#sections-1)
        end
        for i=2,top-1 do
            local s,t=station(i)
            b.uv[2*i-1],b.uv[2*i]=s,t
        end
        local seam={}
        for k=1,#b.i,3 do
            local lo,hi,pole=1,0,nil
            for j=k,k+2 do
                local i=b.i[j]
                if i==1 or i==top then pole=j
                else
                    local u=station(i)
                    lo,hi=math.min(lo,u),math.max(hi,u)
                end
            end
            if hi-lo>.5 then
                lo=1
                for j=k,k+2 do
                    local i=b.i[j]
                    if i~=top and i~=1 and (i-2)%n==0 then
                        seam[i]=seam[i] or b:split(i,1,b.uv[2*i])
                        b.i[j]=seam[i]
                    end
                end
            end
            if pole then
                local id=b.i[pole]
                local u,v=.5,if id==1 then 1 else 0
                
                b.uv[2*id-1],b.uv[2*id]=u,v
            end
        end
        b:anchor("foot",1) b:anchor("crown",top)
        local edge={1}
        for i=2,top-1,n do table.insert(edge,i) end
        table.insert(edge,top)
        b:boundary("meridian",edge,"seam")
        if smooth then b:shade() else b.smooth=false end
        return b
    end)
end
turned("ball",12,{{-.5,0},{-.433,.25},{-.25,.433},{0,.5},{.25,.433},{.433,.25},{.5,0}},true)
turned("bud",8,{{-.5,0},{-.26,.41},{.03,.5},{.36,.34},{.5,0}})
turned("crag",7,{{-.5,0},{-.5,.383},{-.14,.5},{.38,.37},{.5,0}})
turned("taper",8,{{-.5,0},{-.5,.5},{.5,.32},{.5,0}})
turned("cone",8,{{-.5,0},{-.5,.5},{.5,0}})
turned("leaf",6,{{-.5,0},{-.16,.5},{.5,0}})
turned("drum",12,{{-.5,0},{-.5,.42},{-.34,.47},{0,.5},{.34,.47},{.5,.42},{.5,0}})
turned("pail",12,{{-.5,0},{-.5,.36},{.5,.5},{.5,.453},{-.41,.325},{-.41,0}})
turned("flask",10,{{-.5,0},{-.5,.46},{-.44,.5},{.13,.5},{.28,.22},{.5,.22},{.5,0}},true)
turned("shade",10,{{-.5,0},{-.5,.5},{.5,.27},{.5,0}})
turned("bowl",12,{{-.5,0},{-.5,.21},{-.18,.4},{.5,.5},{.5,.46},{-.12,.36},{-.4,0}})
function F.load(key)
    if F.meshes[key] then return F.meshes[key] end
    local path="assets/cooked/general/"..key..".vxc"
    local mesh,n=S.prepared_mesh_read(path,1,key,inputs)
    if not mesh then
        local d=assert(builds[key],key)()
        local solid=key~="shadow" and key~="patch"
        local r=C.inspect(d,{solid=solid,check_uv=true,intersections=true})
        assert(r.verified and r.ok and (not solid or r.signed_volume>0),key..vxl.json_encode(r.issues))
        mesh,n=S.prepared_mesh_store(path,1,key,inputs,C.mesh(d))
    else F.hits+=1 end
    local r=C.inspect(mesh,{check_uv=true})
    assert(r.verified and r.ok and r.triangles==n,key..vxl.json_encode(r.issues))
    F.meshes[key],F.counts[key]=mesh,n
    F.bytes+=r.retained_bytes
    return mesh
end
return F


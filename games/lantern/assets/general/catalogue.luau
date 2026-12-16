-- VXL General Assets 0.1. All measures in metres. Public descriptors contain plain data.
local A=require("articulation")
local M=require("spatial-material")
local Scene=require("spatial-scene")
local F=require("./assets/general/forms")
local T=require("./assets/general/finishes")
local G={version="0.1",forms=F,finishes=T,all={},byId={},groups={},categories={
    "Construction","Architecture","Furniture","Props","Mechanisms","Nature"}}
local authors={require("./assets/general/construction"),require("./assets/general/architecture"),
    require("./assets/general/furniture"),require("./assets/general/props"),
    require("./assets/general/mechanisms"),require("./assets/general/nature")}
local binds,localFrames={},{}
local function translate(x,y,z) return A.zyx(x,y,z) end
function G.jointFrame(asset,name,value)
    local j=asset.joints[name]
    local k=if type(value)=="table" then value[name] or 0 else value or 0
    local x,y,z=table.unpack(j.pivot)
    local transform={x=x,y=y,z=z}
    transform[j.axis]=(transform[j.axis] or 0)+math.clamp(k,0,1)*j.travel
    return A.compose(A.transform(transform),translate(-x,-y,-z))
end
function G.pose(part,asset,value)
    local base=localFrames[part]
    if not part.joint then return base end
    return A.compose(G.jointFrame(asset,part.joint,value),base)
end
function G.socket(asset,name,value,root)
    local p=asset.anchors[name]
    local j=asset.follow[name]
    if j then p=A.point(G.jointFrame(asset,j,value),table.unpack(p)) end
    return if root then A.point(A.transform(root),table.unpack(p)) else table.clone(p)
end
local function define(group)
    local a
    local function asset(id,title,mass,shape,bounce)
        assert(not G.byId[id],id)
        a={id=id,name=title,category=G.categories[group],parts={},regions={},materials={},joints={},
            anchors={origin={0,0,0}},follow={},collision={},triangles=0,origin="base",physics={
                mass=mass,friction=.62,restitution=bounce or .1,shape=shape or "box"}}
        table.insert(G.all,a) table.insert(G.groups[group],a)
        G.byId[id]=a
        return a
    end
    local function part(key,slot,material,x,y,z,w,h,d,joint,roll,pitch,yaw)
        assert(T.byId[material] and F.counts[key] and w>0 and h>0 and d>0,a.id.."/"..material)
        assert(not joint or a.joints[joint],a.id)
        if not a.materials[slot] then table.insert(a.regions,slot) end
        assert(not a.materials[slot] or a.materials[slot]==material,a.id.."/"..slot)
        a.materials[slot]=material
        local p={mesh=key,region=slot,joint=joint,triangles=F.counts[key],
            transform={x=x,y=y,z=z,sx=w,sy=h,sz=d,roll=roll,pitch=pitch,yaw=yaw}}
        localFrames[p]=A.transform(p.transform)
        table.insert(a.parts,p)
        a.triangles+=p.triangles
    end
    local function box(...) part("box",...) end
    local function joint(id,axis,travel,x,y,z)
        a.joints[id]={axis=axis,travel=travel,pivot={x,y,z}}
        a.anchors[id]={x,y,z}
        return id
    end
    local function collider(x,y,z,w,h,d,j)
        table.insert(a.collision,{shape="box",x=x,y=y,z=z,w=w,h=h,d=d,joint=j})
    end
    local function anchor(name,x,y,z,follow)
        a.anchors[name]={x,y,z}
        if follow then a.follow[name]=follow end
    end
    authors[group](asset,part,box,joint,anchor,collider)
    for _,item in G.groups[group] do
        a=item
        local lo,hi={1e4,1e4,1e4},{-1e4,-1e4,-1e4}
        for _,p in a.parts do
            local m=localFrames[p]
            for i=1,3 do
                local r=(math.abs(m[i])+math.abs(m[i+4])+math.abs(m[i+8]))*.5
                lo[i]=math.min(lo[i],m[12+i]-r)
                hi[i]=math.max(hi[i],m[12+i]+r)
            end
        end
        local center,size={},{}
        for i=1,3 do
            center[i]=(hi[i]+lo[i])*.5
            size[i]=math.round((hi[i]-lo[i])*1e5)/1e5
        end
        a.center,a.size=center,size
        local x,y,z=table.unpack(center)
        local w,h,d=table.unpack(size)
        anchor("centre",x,y,z) anchor("top",x,hi[2],z)
        if group<=2 then
            anchor("left",lo[1],0,z) anchor("right",hi[1],0,z)
            anchor("front",x,0,hi[3]) anchor("back",x,0,lo[3])
        end
        if a.physics.mass and not a.anchors.grip then anchor("grip",x,y,hi[3]) end
        if a.origin=="plane" then
            a.size={1,0,1}
            a.anchors.top=a.center
        elseif a.id=="ramp" then
            local points={}
            for _,side in {-d/2,d/2} do
                for _,p in {{-w/2,-h/2},{w/2,-h/2},{w/2,h/2}} do
                    table.insert(points,p[1]) table.insert(points,p[2]) table.insert(points,side)
                end
            end
            a.collision={{shape="convex",x=x,y=y,z=z,vertices=points}}
        elseif #a.collision==0 then
            if a.physics.shape=="ball" then
                a.collision[1]={shape="ball",x=x,y=y,z=z,radius=w*.5}
            elseif a.physics.shape=="round" then
                local pts={}
                for j=1,8 do for _,dy in {-.5,.5} do
                    table.insert(pts,.5*w*math.cos(j*math.pi/4))
                    table.insert(pts,h*dy)
                    table.insert(pts,.5*d*math.sin(j*math.pi/4))
                end end
                a.collision[1]={shape="convex",x=x,y=y,z=z,vertices=pts}
            else collider(x,y,z,w,h,d) end
        end
    end
end
local cursor=1
function G.warm()
    if cursor<=#F.order then F.load(F.order[cursor])
    elseif cursor<=#F.order+#T.list then T.prepare(T.list[cursor-#F.order].id)
    elseif #G.groups<#authors then
        local group=#G.groups+1
        G.groups[group]={}
        define(group)
    else return true end
    cursor+=1
    return false
end
function G.find(query)
    local out={}
    for _,a in G.all do
        if string.find(string.lower(a.category.." "..a.name.." "..a.id),string.lower(query),1,true) then table.insert(out,a) end
    end
    return out
end
function G.surface(mesh,id,plain,color)
    local finish=assert(T.byId[id],id)
    local pattern=if not plain then finish.pattern else nil
    local geo=F.meshes[mesh]
    if pattern then
        local key=mesh.."/"..pattern
        if not binds[key] then binds[key]=M.bind(geo,assert(T.patterns[pattern])) end
        geo=binds[key]
    end
    return geo,{color=color or finish.color,light=if mesh=="shadow" then 0 else .96,
        transparent=mesh=="shadow",roughness=finish.roughness,specular=.4}
end
function G.world()
    return {scene=Scene.new(5),keys={},unique=0,instances=0,triangles=0,parts=0,meshes=0}
end
-- Return a small binding only for movable installations.
function G.place(world,id,root,options)
    local a=assert(G.byId[id],id)
    local opt=options or {}
    local m=A.transform(root or {})
    local moving=if opt.moving then {world=world,asset=a,root=m,handles={}} else nil
    for i,p in a.parts do
        local mat=(opt.materials and opt.materials[p.region]) or T.resolve(a.materials[p.region],opt.theme)
        local geo,style=G.surface(p.mesh,mat,opt.plain or opt.theme==2,(opt.colors and opt.colors[p.region]) or opt.color)
        local index=world.scene:add(geo,A.compose(m,G.pose(p,a,opt.value)),style)
        if moving then moving.handles[i]=index end
        if not world.keys[p.mesh] then
            world.keys[p.mesh]=true world.unique+=p.triangles world.meshes+=1
        end
    end
    world.instances+=1 world.triangles+=a.triangles world.parts+=#a.parts
    return moving
end
function G.set(binding,value,root)
    local a=binding.asset
    if root then binding.root=A.transform(root) end
    for i,p in a.parts do
        if root or p.joint then
            binding.world.scene:set_transform(binding.handles[i],A.compose(binding.root,G.pose(p,a,value)))
        end
    end
end
-- Physics body origin is the centre. Make a fresh mutable configuration for every spawn.
function G.body(id,overrides)
    local a=assert(G.byId[id],id)
    assert(#a.collision>0,"decorative plane has no volume")
    local body={mode=if a.physics.mass then "dynamic" else "fixed",mass=a.physics.mass,parts={}}
    for i,shape in a.collision do
        local p=table.clone(shape)
        p.x-=a.center[1] p.y-=a.center[2] p.z-=a.center[3]
        p.friction,p.restitution=a.physics.friction,a.physics.restitution
        p.joint=nil
        if p.vertices then p.vertices=table.clone(p.vertices) end
        body.parts[i]=p
    end
    for k,v in overrides or {} do
        if k=="friction" or k=="restitution" then for _,p in body.parts do p[k]=v end
        else body[k]=v end
    end
    return body
end
return G

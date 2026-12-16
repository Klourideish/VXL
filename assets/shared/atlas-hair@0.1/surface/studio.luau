-- Character & Hair adapter of atlas-light@0.1. Optional in-view attachment.
-- SURFACE & LIGHT | Render variants preserve ATLAS positions, indices,
-- four skin influences, blink correction and anatomical description.
local S=require("spatial-render")
local M=require("spatial-material")
local O=require("spatial-optics")
local H=require("./assets/human/human")
local P=require("./assets/light/paint")
local B=require("./assets/light/brush")
local T=require("./assets/hair/tailor")
local L=require("./assets/light/lights")
local Studio={lights=L.rigs,light=L.sample,styles={"Natural","Soft","Anime","Illustrated"}}
local folder="assets/light/"
local inputs={folder.."studio.luau",folder.."paint.luau",folder.."brush.luau"}
local data="assets/human/"
local schema=vxl.json_decode(vxl.asset_text(data.."schema.json"))
for _,name in {"human.luau","shape.luau","rig.luau","schema.json","surface.skin","finish.skin"} do
    table.insert(inputs,data..name)
end
for _,chunk in schema.chunks do table.insert(inputs,data..chunk..".skin") end
local path="assets/cooked/native/light-"
local canonical
local function reference()
    if not canonical then
        H.build({},nil,function(t,actor)
            local points=table.clone(t.p)
            for k=3,#points,3 do
                points[k-2]/=actor.scale
                points[k-1]=(points[k-1]+actor.base)/actor.scale
                points[k]/=actor.scale
                if k%18000==0 then coroutine.yield() end
            end
            canonical=points
        end)
    end
    return canonical
end
local iris,finishes,tent={},{},nil
function Studio.defaults(s)
    return {tone=0,roughness=({.55,.43,.24,.78})[s],highlights=({.39,.32,.65,.21})[s],
        softness=({.57,.81,.31,.39})[s],ink=({0,0,.53,.82})[s],energy=1}
end
local function prepareIris(style,look,name)
    local key=name..style
    if not iris[key] then
        iris[key]=M.prepared_sheet("assets/cooked/iris"..key..".vxc",2,table.concat(look.iris,","),{folder.."brush.luau"},
            function() return B.iris(style,look.iris) end)
    end
    return iris[key]
end
local function inspectVariant(ref,mesh)
    local p,i=ref:geometry()
    local v,j=mesh:geometry()
    assert(#p==#v and #i==#j,"unmatched topology")
    for k=1,#p do
        assert(p[k]==v[k],"position changed")
        if k%24000==0 then coroutine.yield() end
    end
    for k=1,#i do
        assert(i[k]==j[k],"index changed")
        if k%24000==0 then coroutine.yield() end
    end
end
function Studio.build(recipe,name,look)
    local t,n
    -- On a source build the authoring callback already has all vertex
    -- lanes. Prepared actors skip it, including on partial cache hits.
    local actor=H.build(recipe,name,function(raw) t=raw end)
    local key={}
    for i,n in H.controls do key[i]=string.format("%.17g",actor.body[n]) end
    local tag=table.concat(key,",").."|"..table.concat(look.skin,",").."|"..table.concat(look.cloth,",").."|"..look.pattern.."|"..look.freckles
    local function product(label,create)
        local file=path..name.."-"..label..".vxc"
        local hit=S.prepared_mesh_read(file,1,tag,inputs)
        if hit then return hit end
        local mesh=create()
        coroutine.yield()
        return S.prepared_mesh_store(file,1,tag,inputs,mesh)
    end
    local eyes=product("eyes",function() return P.globe(actor) end)
    inspectVariant(actor.eyes,eyes)
    local out={actor=actor,styles={}}
    local outfit=T.make(look)
    coroutine.yield()
    tent=tent or M.prepared_sheet("assets/cooked/tent.vxc",1,"256x128",{folder.."brush.luau"},B.tent)
    local coat=M.bind(eyes,tent)
    for style=1,4 do
        local mesh=product("style"..style,function()
            if not t then
                H.build(recipe,nil,function(raw) t=raw end)
            end
            n=n or P.normals(t)
            return P.surface(t,reference(),n,style,look)
        end)
        inspectVariant(actor.mesh,mesh)
        coroutine.yield()
        out.styles[style]={id=style,mesh=mesh,outfit=outfit,coat=coat,eyes=M.bind(eyes,prepareIris(style,look,name))}
    end
    return out
end
local function localAxis(m,v,i)
    return m[i]*v[1]+m[i+1]*v[2]+m[i+2]*v[3]
end
function Studio.prime()
    for _,index in {1,4} do
        for grade=1,6 do
            finishes[index*100+grade]=B.finish(index,grade/6)
            coroutine.yield()
        end
    end
end
function Studio.coat(person,index,d,light,frames,slot)
    local item=person.styles[index]
    local state=slot or {}
    local x,y,z=0,0,0
    if index==3 then
        local axis=light.dir
        x,y,z=localAxis(frames.head,axis,1),localAxis(frames.head,axis,5),localAxis(frames.head,axis,9)
    end
    local grade=math.clamp(math.round(d.roughness*6),1,6)
    local sig=if index==3 then string.format("%.3f/%.3f/%.3f/%.2f/%.2f/%.2f/%s",x,y,z,d.softness,d.highlights,d.roughness,light.rig.name) else tostring(grade)
    if state.item~=item or sig~=state.sig then
        local finish
        if index==2 then finish=item.outfit
        elseif index==3 then finish=B.shadow(x,y,z,d,light.rig)
        else
            local key=index*100+grade
            if not finishes[key] then finishes[key]=B.finish(index,grade/6) end
            finish=finishes[key]
        end
        state.body=M.bind(item.mesh,finish)
        state.sig=sig state.item=item
    end
    return state
end
local function tint(amount)
    if amount<0 then return string.format("#%02X%02XFF",math.floor(255+69*amount),math.floor(255+26*amount)) end
    return string.format("#FF%02X%02X",math.floor(255-47*amount),math.floor(255-83*amount))
end
local function instance(pose,light,spec,rough,color,glow)
    return {dual_palette=pose.dual_palette,morph=pose.morph,detail_px=0,light=light,
        specular=spec,roughness=rough,color=color,emissive=glow}
end
local unit={sx=.01,sy=.01,sz=.01}
function Studio.draw(rect,view,state,d,light,pose,attachment)
    local item=state.item
    local style=item.id
    local cam=L.camera(view,light,style,d,rect[4])
    S.view(rect[1],rect[2],rect[3],rect[4],cam,function()
        if style==1 or style==2 then
            O.setup({quality=1,reflectionRays=0,bounceRays=0,bounce=if style==1 then .38 else .14,
                contact=if style==1 then .39 else .14,softness=d.softness,density=0,
                origin=view.center,yaw=-light.angle-.67,ior=1.4,absorption={.3,.26,.22}})
        end
        local cel=style==3
        local color=tint(d.tone)
        if cel and light.rig.cast then
            local tr=math.max(0,-d.tone)
            local tb=math.max(0,d.tone)
            local c=light.rig.cast
            color=string.format("#%02X%02X%02X",math.round(c[1]-53*tr),math.round(c[2]-26*tr-42*tb),math.round(c[3]-56*tb))
        end
        local body=instance(pose,if cel then 1-.42*d.softness else 1,d.highlights,d.roughness,color,
            if style==1 then .058 elseif style==2 then .14 elseif cel then .025*d.highlights else .038)
        S.draw(state.body,unit,body)
        local clampEye=math.round(190*math.clamp((pose.morph-.58)*3.4,0,1))
        local eyes=instance(pose,if cel then .42 else 1,math.min(1,.32+d.highlights*1.14),
            .115+.21*d.roughness,string.format("#%02X%02X%02X",255-clampEye,255-clampEye,255-clampEye),if cel then .08*d.highlights else .16)
        S.draw(item.eyes,unit,eyes)
        if (style==1 or style==2) and d.highlights>.002 and pose.morph<.87 then
            local f=cam.forward
            local coat=instance(pose,1,.58*d.highlights,.074+.18*d.roughness,"#FFFFFF",math.min(1,d.highlights*2.25))
            coat.finish="glass" coat.transparent=true
            O.draw(item.coat,{sx=.01,sy=.01,sz=.01,x=-f[1]*.00004,y=-f[2]*.00004,z=-f[3]*.00004},coat)
        end
        if d.ink>.005 then
            -- Small projected offsets behind the visible mesh. Its own
            -- opaque depth leaves edge strokes and some occlusion creases.
            local thickness=view.span/rect[4]*d.ink*2.8
            local outline=instance(pose,0,0,1,if style==4 then "#522439" else "#2B1838",.23)
            local co,si=math.cos(view.angle),math.sin(view.angle)
            local f=cam.forward
            for _,shift in {{1,0},{-1,0},{0,1},{0,-1}} do
                local tr={sx=.01,sy=.01,sz=.01,
                    x=thickness*(shift[1]*co+5.5*f[1]),
                    y=thickness*(shift[2]+5.5*f[2]),
                    z=thickness*(-shift[1]*si+5.5*f[3])}
                S.draw(item.mesh,tr,outline)
            end
        end
        if attachment then attachment(cam,style) end
    end)
end
return Studio

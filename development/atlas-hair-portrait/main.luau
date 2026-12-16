-- Replace subject.luau with one trusted, exported ATLAS recipe.
local U=require("./assets/light/studio")
local H=require("./assets/human/human")
local G=require("./assets/hair/groom")
local D=require("./assets/hair/motion")
local A=require("articulation")
local r=require("./subject")
local time,angle=0,.3
local spring=D.new()
local p,hair,pose,slot,light,palette,view
local q={ready=false,name=r.name,cut=r.hair.name}
local function sample(dt)
    local frames
    pose,frames=H.sample(p.actor,time,{motion="sequence"})
    light=U.light(r.light,0,0)
    slot=U.coat(p,r.style,r.surface,light,frames,slot)
    local c=p.chart
    palette=D.sample(spring,c,r.hair,frames,dt,r.wind)
    local focus=A.point(frames.head,0,c.eye-.38*c.s,c.z)
    for i=1,3 do focus[i]*=.01 end
    view={target=focus,center=focus,span=.044*c.s,angle=angle,pitch=.03,edges=false}
end
local build=coroutine.create(function()
    local comb=G.prime()
    p=U.build(r.body,"portrait",r.look)
    p.chart=G.fit(p.actor)
    hair=G.build(p.chart,r.hair,comb,true)
    sample(0)
    q.ready=true
end)
return {
    state=q,
    prepare=function()
        local ok,message=coroutine.resume(build)
        if not ok then error(message,0) end
        return q.ready
    end,
    update=function(dt)
        time+=dt
        angle+=1.55*dt*vxl.axis(1,"x")
        sample(dt)
    end,
    draw=function()
        vxl.gradient_rect(0,0,1280,720,"#315560","#A39D8C")
        if q.ready then
            U.draw({0,0,1280,720},view,slot,r.surface,light,pose,function(camera,style)
                G.draw(hair,palette,r.hair,style,1)
            end)
        end
    end,
}

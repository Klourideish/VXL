-- Minimal M0.33 human host. Press Z to switch characters.
local S=require("spatial-render")
local Human=require("./assets/human/human")
local recipes=require("./assets/human/examples")
-- To build one new person, replace the recipes line with e.g.
-- local recipes={{"Ember",{height=168,form=-.45,muscle=.21,chin=.38,bridge=.47}}}
local q={ready=false,hits=0,index=1,time=0}
local cast={}
local pose
local build=coroutine.create(function()
    for i,row in recipes do
        local actor=Human.build(row[2],string.lower(row[1]))
        cast[i]=actor
        q.hits+=(if actor.hit then 1 else 0)+(if actor.eyeHit then 1 else 0)
    end
    pose=Human.sample(cast[1],0)
    q.ready=true
end)
local function prepare()
    local ok,msg=coroutine.resume(build)
    if not ok then error(msg,0) end
    return q.ready
end
local function update(dt)
    if vxl.pressed(1,"a") then q.index=q.index%#cast+1 end
    q.time=(q.time+dt)%12
    pose=Human.sample(cast[q.index],q.time)
end
local function draw()
    vxl.clear("#304044")
    if not q.ready then return end
    S.view(0,0,1280,720,{eye={0,96,300},forward={0,0,-1},orthographic=226,near=.1,far=600,
        shading="conventional",light_dir={.72,.74,.68},light_intensity=1.3},function()
        Human.draw(cast[q.index],pose)
    end)
    vxl.text(recipes[q.index][1],30,50,28,"#F7E6CC")
    vxl.text("Z    Next character",30,685,18,"#DAE4DD")
end
return {state=q,prepare=prepare,update=update,draw=draw}

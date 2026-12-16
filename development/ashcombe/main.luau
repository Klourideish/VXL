local A=require("./assets/ashcombe/collection")
local S=require("spatial-render")
local C=require("spatial-construction")
local O=require("spatial-optics")
local P=require("./assets/ashcombe/parts")
local R=require("./room")
local total=#A.order+#R.shots
local q={index=#A.order+1,triangles=0,vertices=0,inventory={}}
local assets={}
local floor
local job=coroutine.create(function()
    for _,id in A.order do
        local a=A.prepare(id)
        assets[id]=a
        q.inventory[id]={}
        for _,part in a.parts do
            q.inventory[id][part.slot]={triangles=part.triangles,vertices=part.vertices,finish=part.finish}
        end
        q.triangles+=a.triangles q.vertices+=a.vertices
        coroutine.yield()
    end
    local d=P.blank()
    P.box(d,0,-.04,0,150,.08,150,"#CBC1AD")
    floor=C.mesh(d)
    R.make()
end)
local function prepare()
    local ok,msg=coroutine.resume(job)
    if not ok then error(msg) end
    return coroutine.status(job)=="dead"
end
local function update(dt)
    if vxl.pressed(1,"a") then q.index=q.index%total+1 end
    if vxl.pressed(1,"b") then q.index=(q.index-2)%total+1 end
end
local function draw()
    if q.index>#A.order then R.draw(assets,q.index-#A.order) return end
    local id=A.order[q.index]
    local a=assets[id]
    local height=a.height*.51
    local span=math.max(a.height+a.depth*.4,a.width*.63+a.depth*.3)*1.26
    local camera={eye={span*.87,height+span*.67,span*2.23},forward={-.87,-.67,-2.23},
        focal=720*2.48,near=.01,far=165,
        lighting={profile="persistent",samples=4,sky="#DDEAFF",skyIntensity=.66,
            ground="#FFE1BD",groundIntensity=.3,exposure=1.03,
            sun={direction={1.5,2,.9},color="#FFF0DC",intensity=.97,radius=.13}},
        lights={{position={-1.6,2.2,1.5},color="#FFF2E2",intensity=1.7,shape="sphere",radius=1,range=6},
           {position={1,2,-1.3},color="#FFF7E3",intensity=2.35,shape="sphere",radius=.85,range=5}}}
    if id=="tv" then camera.focal=1650 end
    if id=="curtains" then
        camera.lighting.sun={direction={.32,1.7,1.4},color="#FFF0DC",intensity=.58,radius=.14}
        camera.lighting.skyIntensity=.8
    end
    if id=="rug" then camera.eye={.73,3.63,1.92} camera.forward={-.73,-3.63,-1.92} camera.focal=1124 end
    vxl.clear("#D1C8B6")
    S.view(0,0,1280,720,camera,function()
        O.setup({quality=2,contact=1,bounce=.23,rayShadows=false,reflectionRays=0,
            minimum={-3,-1,-3},maximum={3,3,3},origin={0,1,0},key={3,4,2},keySize={3,2,7},softness=.76})
        S.draw(floor,nil,{light=1,specular=.08})
        A.draw(a,nil)
    end)
end
return {prepare=prepare,update=update,draw=draw,state=q}

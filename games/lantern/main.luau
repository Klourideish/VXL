local G=require("./assets/general/catalogue")
local S=require("spatial-render")
local D=require("./district")
local hud=require("./hud")
local s={
    cx=254,cz=256,x=0,z=0,angle=0,automatic=true,show=true,dense=false,stress=false,
    tick=0,admitted=0,retired=0,transitions=0,restored=0,deliveries=0,receipt=-180,
    distance=0,impulses=0,signal=-120,speed=0,crossings=0,heading=1,orbit=0,zoom=1
}
-- A road segment owns the turn until the next junction. Reversing is immediate.
local directions={{1,0},{0,1},{-1,0},{0,-1}}
local route={1,1,1,2,2,1,1,1,4,4}
local segment=0
local east=1
local function axis(name)
    local a=vxl.axis(1,name)
    return if math.abs(a)>.3 then a else vxl.axis(2,name)
end
local function drive(dt,switchView)
    local x,z=axis("x"),-axis("y")
    local input=0
    if math.max(math.abs(x),math.abs(z))>.3 then
        input=if math.abs(x)>math.abs(z) then (if x>0 then 1 else 3) else (if z>0 then 2 else 4)
        s.automatic=false
    end
    if vxl.pressed(1,"b") then s.automatic=not s.automatic end
    s.speed=if s.automatic then 10.5 elseif input~=0 then 13 else 0
    if segment==0 then
        if s.automatic then
            local d=route[1+s.crossings%#route]
            if s.cx==D.width-1 then east=3 elseif s.cx==0 then east=1 end
            s.heading=if d==1 then east else d
        elseif input~=0 then s.heading=input end
        local dir=directions[s.heading]
        local nx,nz=s.cx+dir[1],s.cz+dir[2]
        if nx<0 or nz<0 or nx>=D.width or nz>=D.width then
            if s.automatic then s.heading=(s.heading+1)%4+1 else s.speed=0 end
        end
    elseif input~=0 and math.abs(input-s.heading)==2 then
        s.heading=input
        segment=32-segment
    end
    local target=-(s.heading-1)*math.pi*.5
    local offset=(target-s.angle+math.pi)%(2*math.pi)-math.pi
    s.angle+=math.clamp(offset,-dt*8.5,dt*8.5)
    local d=directions[s.heading]
    local step=math.min(dt*s.speed,32-segment)
    s.distance+=step
    segment+=step
    s.x+=d[1]*step
    s.z+=d[2]*step
    if step>0 and s.x*d[1]+s.z*d[2]>=16 then
        s.x-=d[1]*32
        s.z-=d[2]*32
        D.activate(s,s.cx+d[1],s.cz+d[2])
    elseif switchView then
        D.activate(s,s.cx,s.cz)
    end
    if segment>=32 then
        segment,s.x,s.z=0,0,0
        s.crossings+=1
    end
end
local function update(dt)
    s.tick+=1
    if vxl.pressed(1,"start") then s.show=not s.show end
    local switchView=vxl.pressed(1,"y")
    if switchView then s.dense=not s.dense end
    if not s.dense then
        s.orbit+=vxl.axis(1,"look_x")*dt*1.6
        s.zoom=math.clamp(s.zoom+vxl.axis(1,"look_y")*dt*.68,.74,2.04)
    end
    drive(dt,switchView)
    local pulse=(vxl.pressed(1,"a") and s.tick-s.signal>=36) or (s.stress and s.tick%150==1)
    if pulse then s.signal=s.tick end
    D.tick(s,vxl.pressed(1,"x"),pulse)
end
local function draw()
    vxl.clear("#BEDFE0")
    local a=.6435+s.orbit+.095*math.sin(s.distance*.035)
    local dx,dz=20*math.sin(a),20*math.cos(a)
    local camera={eye={s.x-dx,26.8,s.z-dz},forward={dx,-25.6,dz},near=.2,far=106,
        shading="conventional",light_dir={.54,.91,-.52},light_intensity=1.09,
        fog_color="#C6E8E0",fog_start=36,fog_end=87,fog_amount=1,focal=1220/s.zoom}
    if s.dense then
        camera.eye={s.x,262,s.z-25}
        camera.forward={0,-262,25}
        camera.orthographic=183
        camera.focal=nil
        camera.far=500
        camera.fog_amount=0
    end
    S.view(0,0,1720,720,camera,D.draw)
    if s.show then hud(s,D.stats()) end
end
local function benchmark(seed)
    s.show=false
    if seed==2 then
        s.dense=true
        D.activate(s,s.cx,s.cz)
    end
    if seed==3 then D.stress(s) end
end
local function prepare()
    if not G.warm() then return false end
    return D.load(s)
end
return {state=s,prepare=prepare,update=update,benchmark=benchmark,draw=draw}

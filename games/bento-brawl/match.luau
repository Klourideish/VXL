local Clock=require("combat-clock")
local Motion=require("motion")
local cast=require("./cast")
local G={radius=8.6,goal=5}
local abs,cos,sin,sqrt,min,max,clamp=math.abs,math.cos,math.sin,math.sqrt,math.min,math.max,math.clamp
local dt=1/60
local function unit(x,z)
    local d=sqrt(x*x+z*z)
    if d<.0001 then return 0,1,0 end
    return x/d,z/d,d
end
local function toward(a,b) return unit(b.x-a.x,b.z-a.z) end
local function event(s,key,a,data)
    table.insert(s.events,{key=key,x=a.x,y=a.y or 0,z=a.z,id=a.id,data=data})
end
local function spring() return {x=0,v=0} end
local function spawn(s,a,reboot)
    local angle=(a.seat-1)*math.pi*.5+math.pi*.25
    local r=reboot and 3.4 or 5.4
    a.x,a.z=sin(angle)*r,cos(angle)*r
    a.dx,a.dz=-sin(angle),-cos(angle)
    a.yaw=angle+math.pi
    a.vx,a.vz,a.vy=0,0,0
    a.y=reboot and 3.6 or 0
    a.spin=0 a.tumble=0 a.launch=0 a.rest=0
    a.shield=reboot and 78 or 0
    a.stun,a.out,a.heat,a.last,a.happy,a.dash,a.cool,a.freeze=0,0,0,0,0,0,0,0
    a.food,a.arm,a.action,a.age,a.buffer,a.charge=a.id,1,"",0,0,0
    a.wait,a.flash,a.step=35+a.id*11,0,0
    a.pitch,a.roll,a.neck,a.flop,a.knee=spring(),spring(),spring(),spring(),spring()
    a.generation+=1
    if reboot then event(s,"spawn",a) end
end
function G.start(s)
    s.phase,s.time,s.clock,s.winner="fight",0,0,0
    s.fighters,s.shots,s.plates,s.events={},{},{},{}
    s.stats={throws=0,hits=0,boosts=0,returns=0,outs=0,punches=0,pickups=0}
    local order={s.p1}
    if s.p2>0 then table.insert(order,s.p2) end
    for i=1,4 do if i~=s.p1 and i~=s.p2 then table.insert(order,i) end end
    for seat,id in order do
        local a={id=id,seat=seat,score=0,generation=0,human=seat==1 or (seat==2 and s.p2>0)}
        spawn(s,a,false)
        s.fighters[seat]=a
        local angle=(seat-1)*math.pi*.5
        s.plates[seat]={x=sin(angle)*5.65,z=cos(angle)*5.65,food=id,cd=0}
    end
end
local function target(s,a,x,z)
    local best,near,dist=nil,math.huge,100
    for _,b in s.fighters do
        if a~=b and b.out==0 and b.shield<20 then
            local dx,dz,d=toward(a,b)
            local rating=d*(1.12-.55*(dx*x+dz*z))
            if rating<near then best,near,dist=b,rating,d end
        end
    end
    return best,dist
end
local function cpu(s,a)
    local spec=cast[a.id]
    local b,d=target(s,a,0,0)
    if not b then return -a.x,-a.z end
    local dx,dz=toward(a,b)
    local x,z=dx,dz
    local swing,toss,jet=false,false,false
    local r=sqrt(a.x*a.x+a.z*a.z)
    if a.happy>33 then return 0,0 end
    if r>7.65 and a.stun==0 then
        x,z=unit(-a.x,-a.z)
        jet=r>8.4
    elseif a.wait<=0 and d<2.73 then swing=true
    elseif a.food>0 and a.wait<=0 and d<12 then toss=true
    elseif d<3.5 and a.wait>13 then
        local sign=(a.id%2==0 and 1 or -1)
        x,z=-dx*.51-dz*sign*.63,-dz*.51+dx*sign*.63
    elseif a.food==0 and d>3.2 then
        local near=spec.seek+1.1
        for _,p in s.plates do
            local px,pz,pd=toward(a,p)
            if p.cd==0 and pd<near then near=pd x,z=px,pz end
        end
        if x==dx and d>5 and d<8 then jet=a.wait<=0 and a.id~=2 end
    elseif d<2.3 then
        local strafe=sin(s.time*.052+a.id*3)
        x,z=-dz*strafe,dx*strafe
    end
    if a.id==3 and a.cool==0 and a.wait<16 and d>4 and d<7 then jet=true end
    for _,q in s.shots do
        if q.owner~=a.seat then
            local qx,qz,qd=toward(a,q)
            if qd<3.85 and qx*q.vx+qz*q.vz<0 and (s.stats.throws+a.id)%3==0 then
                swing,toss,x,z=true,false,qx,qz
            end
        end
    end
    if a.action~="" or a.stun>0 then return x,z end
    return x,z,swing,toss,jet
end
local function drive(s,a)
    local x,z,punch,toss,dash
    if a.human then
        x,z=-vxl.axis(a.seat,"x"),vxl.axis(a.seat,"y")
        punch=vxl.button(a.seat,"a")
        toss=vxl.button(a.seat,"b")
        dash=vxl.pressed(a.seat,"x")
    else x,z,punch,toss,dash=cpu(s,a) end
    local dx,dz,mag=unit(x,z)
    mag=mag<.18 and 0 or min(1,mag)
    if mag==0 then dx,dz=0,0 end
    if dash then a.queued="dash"
    elseif toss and a.food>0 then a.queued="toss"
    elseif punch then a.queued="jab" end
    a.buffer=Clock.update_buffer(a.buffer,dash or punch or (toss and a.food>0),.14,dt)
    if a.freeze>0 then return end
    if a.stun>0 then
        a.stun-=1
        a.vx*=.975 a.vz*=.975
    else
        if a.buffer>0 and a.queued=="dash" and a.cool==0 then
            if mag==0 then dx,dz=a.dx,a.dz end
            a.dash,a.cool,a.buffer=14,cast[a.id].cool,0
            a.launch=0
            if a.action=="jab" then a.charge=1 end
            a.vx,a.vz,a.vy=dx*21,dz*21,5.9
            a.dx,a.dz=dx,dz
            a.shield=0
            s.stats.boosts+=1
            event(s,"boost",a)
        end
        if a.action=="" and a.buffer>0 and (a.queued=="jab" or (a.queued=="toss" and a.food>0)) then
            a.action,a.age,a.arm,a.buffer,a.connected=a.queued,0,-a.arm,0,false
            local b,d=target(s,a,dx,dz)
            if b and (a.action=="toss" or d<3.9 or mag==0) then
                dx,dz=toward(a,b)
                a.aim=b.seat
            else
                a.aim=0
                if mag==0 then dx,dz=a.dx,a.dz end
            end
            a.dx,a.dz=dx,dz
            a.shield=0
            a.charge=a.dash>0 and 1 or 0
            if a.action=="jab" then s.stats.punches+=1 end
        elseif a.action=="" and mag>0 and a.dash==0 then
            a.dx,a.dz=dx,dz
        end
        if a.dash==0 then
            local force=mag*cast[a.id].speed*(a.human and 1 or .77)
            if a.action~="" then force*=.55 end
            local turn=a.y>0 and .105 or .24
            a.vx+=(dx*force-a.vx)*turn
            a.vz+=(dz*force-a.vz)*turn
        end
    end
    local desired=math.atan2(a.dx,a.dz)
    local delta=math.atan2(sin(desired-a.yaw),cos(desired-a.yaw))
    a.yaw+=delta*(a.action~="" and .63 or .29)
    a.x+=a.vx*dt a.z+=a.vz*dt
    a.vy-=26*dt a.y+=a.vy*dt
    if a.y<=0 then
        if a.vy < -3 then
            a.knee.v+=a.vy*.64 a.neck.v-=a.vy*.41
            if a.stun>0 then a.vy*=-.32 end
            event(s,"land",a)
        end
        a.y=0 a.vy=max(0,a.vy)
    end
    a.step+=sqrt(a.vx*a.vx+a.vz*a.vz)*dt*2.4
    a.dash=max(0,a.dash-1)
    a.cool=max(0,a.cool-1)
    a.wait-=1
    if a.food==0 and a.stun==0 and a.action=="" then
        for _,p in s.plates do
            if p.cd==0 and (p.x-a.x)^2+(p.z-a.z)^2<1.75^2 then
                a.food=p.food p.cd=182 s.stats.pickups+=1
                if a.id==2 then a.heat=max(0,a.heat-1) end
                event(s,"pickup",a)
                break
            end
        end
    end
end
local function hit(s,a,b,x,z,power,food)
    if food and a.id==4 then power+=1.7 end
    if not food and a.id==1 then power+=1.7 end
    local force=(6.8+b.heat*2.7+power)*cast[a.id].power
    b.launch,b.rest=30,0
    b.last,b.heat,b.stun,b.flash=a.seat,min(5,b.heat+1),12+math.floor(power*.57),6
    b.vx,b.vz,b.vy=force*x,force*z,6.1+power*.34
    b.action,b.dash,b.buffer,b.happy="",0,0,0
    -- Drive the ragdoll in victim-local coordinates, including off-axis hits.
    local front=x*sin(b.yaw)+z*cos(b.yaw)
    local side=x*cos(b.yaw)-z*sin(b.yaw)
    b.pitch.v+=front*force*1.36 b.roll.v-=side*force*1.5+a.arm*5
    b.neck.v-=front*16 b.flop.v+=23 b.knee.v-=12
    b.freeze=4 a.happy=math.max(a.happy,31)
    if not food then a.freeze=3 end
    s.stats.hits+=1
    event(s,"hit",b,power)
end
local function attack(s,a)
    if a.action=="" or a.freeze>0 then return end
    local jab=a.action=="jab"
    local age=a.age
    a.age+=1
    local phase=Clock.phase(a.age,5,11,jab and 24 or 28)
    if jab and phase=="active" then
        if age==4 then
            event(s,"swing",a)
            if a.dash==0 then a.vx+=a.dx*6 a.vz+=a.dz*6 end
        end
        if not a.connected then
            for _,b in s.fighters do
                if b==a or b.out>0 or b.shield>0 or b.stun>5 or abs(a.y-b.y)>1.95 then continue end
                local x,z,d=toward(a,b)
                if d<3.05 and x*a.dx+z*a.dz>.23 then
                    hit(s,a,b,x,z,1.6+a.charge*7,false)
                    a.connected=true
                    break
                end
            end
        end
    elseif not jab and Clock.crossed(age,a.age,9) then
        local x,z,d=a.dx,a.dz,7
        local b=s.fighters[a.aim]
        if b and b.out==0 then
            local lead=b.human and .07 or .13
            x,z,d=unit(b.x-a.x+b.vx*lead,b.z-a.z+b.vz*lead)
        end
        local speed=a.food==2 and 22 or 18
        local flight=clamp((d-.95)/speed,.15,.72)
        local y=a.y+1.67
        table.insert(s.shots,{x=a.x+x*.95,y=y,z=a.z+z*.95,food=a.food,owner=a.seat,age=0,
            vx=x*speed,vz=z*speed,vy=flight*8+(1.18-y)/flight,power=a.food==4 and 5 or 3})
        a.food=0 s.stats.throws+=1 event(s,"throw",a)
    end
    if phase=="done" then
        a.action="" a.age=0
        a.wait=cast[a.id].wait+19+(s.time*7+a.id)%29
    end
end
local function shots(s)
    for i=#s.shots,1,-1 do
        local q=s.shots[i]
        q.x+=q.vx*dt q.z+=q.vz*dt q.y+=q.vy*dt q.vy-=16*dt
        q.age+=1
        local spent=q.y<.28 or q.age>92 or q.x*q.x+q.z*q.z>13*13
        for _,a in s.fighters do
            if spent or a.out>0 or a.seat==q.owner or a.shield>0 or abs(q.y-a.y-1.22)>1.45 then continue end
            local x,z,d=toward(q,a)
            if d<2.44 and a.action=="jab" and a.age>=3 and a.age<=12 then
                local rx,rz=toward(a,s.fighters[q.owner])
                q.owner,q.vx,q.vz,q.vy,q.power=a.seat,rx*22,rz*22,2.1,9
                q.y=a.y+1.4 q.age=0
                event(s,"return",q) s.stats.returns+=1
                break
            elseif d<1.38 and a.stun<6 then
                local dx,dz=unit(q.vx,q.vz)
                hit(s,s.fighters[q.owner],a,dx,dz,q.power,true)
                spent=true
            end
        end
        if spent then table.remove(s.shots,i) event(s,"crumb",q) end
    end
end
local function relax(a)
    -- Hinges swing freely during a launch and pull back to the driving pose on landing.
    local loose=a.stun>0
    local omega=loose and 10 or 17
    local drag=loose and .32 or .61
    local function hinge(h,goal,w,limit)
        Motion.spring(h,goal,w,drag,dt)
        if abs(h.x)>limit then h.x=math.sign(h.x)*limit h.v*=-.32 end
    end
    hinge(a.pitch,a.dash>0 and .48 or 0,omega,1.19)
    hinge(a.roll,0,omega,.97)
    hinge(a.neck,-a.pitch.x*.52,omega+3,.57)
    hinge(a.flop,loose and .65 or 0,omega,.96)
    hinge(a.knee,loose and -.38 or 0,omega+1,.68)
end
function G.update(s)
    s.time+=1
    for _,p in s.plates do
        if p.cd>0 then p.cd-=1 if p.cd==0 then p.food=p.food%4+1 end end
    end
    for _,a in s.fighters do
        if a.out>0 then
            -- Continue the launch past the scoring plane. No contacts after a ring-out.
            if a.out>43 then
                a.x+=a.vx*dt a.z+=a.vz*dt a.y+=a.vy*dt
                a.vy-=43*dt a.yaw+=a.spin*dt a.tumble+=a.flip*dt
                relax(a)
            end
            a.out-=1
            if a.out==0 then spawn(s,a,true) end
        else
            for _,k in {"shield","happy","flash","freeze","launch"} do a[k]=max(0,a[k]-1) end
            a.rest+=1
            if a.rest>=233 then a.heat=max(0,a.heat-1) a.rest=0 end
            drive(s,a)
        end
    end
    for i,a in s.fighters do
        if a.out>0 then continue end
        for j=i+1,4 do
            local b=s.fighters[j]
            if b.out>0 or abs(a.y-b.y)>1.8 then continue end
            local x,z,d=toward(a,b)
            if d<1.72 then
                local k=(1.72-d)*.5
                a.x-=x*k a.z-=z*k b.x+=x*k b.z+=z*k
            end
        end
        attack(s,a)
    end
    shots(s)
    for _,a in s.fighters do
        if a.out>0 then continue end
        if a.freeze==0 then relax(a) end
        local x,z,r=unit(a.x,a.z)
        if r>G.radius then
            if a.stun>0 or (a.launch>0 and a.y>0 and a.vy<0 and a.dash==0 and a.vx*x+a.vz*z>8.6) then
                a.out=93 a.action="" a.food=0 a.dash=0 a.stun=20
                a.vx=a.vx*.41+x*1.8 a.vz=a.vz*.41+z*1.8 a.vy=6.73
                a.flip=(a.pitch.x<0 and -1 or 1)*9.02 a.spin=6*a.arm
                a.flop.v=18 a.knee.v=-10
                local who=s.fighters[a.last]
                if who then who.score+=1 who.happy=87 end
                event(s,"out",a,a.last)
                s.stats.outs+=1
                if who and who.score>=G.goal then
                    s.winner,s.phase,s.clock=who.seat,"win",0
                    event(s,"win",who)
                    return
                end
            else
                a.x,a.z=x*G.radius,z*G.radius
                a.dash=0
            end
        end
    end
end
return G

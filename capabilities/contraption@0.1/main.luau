-- Mechanics live in the supplied physics-3d world. This layer derives loads,
-- transmission paths and observable events from the poses of ordinary bodies.
local Rig = {}
Rig.__index = Rig

local function v(x,y,z) return {x=x,y=y,z=z} end
local Y,Z,down,zero = v(0,1,0),v(0,0,1),v(0,-1,0),v(0,0,0)
local function add(a,b) return v(a.x+b.x,a.y+b.y,a.z+b.z) end
local function sub(a,b) return v(a.x-b.x,a.y-b.y,a.z-b.z) end
local function mul(a,k) return v(a.x*k,a.y*k,a.z*k) end
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function len(a) return math.sqrt(dot(a,a)) end
local function unit(a)
    local n=len(a)
    return if n>1e-7 then mul(a,1/n) else zero
end
local function cross(a,b)
    return v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x)
end
local function pose(self,o)
    local f=self.frames[o]
    if not f then
        local x,y,z,i,j,k,w=self.world:pose(o.body)
        f={p=v(x,y,z), r=v(1-2*(j*j+k*k),2*(i*j+w*k),2*(i*k-w*j)),
            u=v(2*(i*j-w*k),1-2*(i*i+k*k),2*(j*k+w*i)),
            d=v(2*(i*k+w*j),2*(j*k-w*i),1-2*(i*i+j*j))}
        self.frames[o]=f
    end
    return f
end
local function rotate(f,d)
    return add(mul(f.r,d.x),add(mul(f.u,d.y),mul(f.d,d.z)))
end
local function point(f,p) return add(f.p,rotate(f,p)) end
local function inverse(f,d) return v(dot(f.r,d),dot(f.u,d),dot(f.d,d)) end
local function localPoint(f,p) return inverse(f,sub(p,f.p)) end
local function kind(o) return o.fn or o.kind end
local function power(o) return math.clamp(o.power or 1,0,6) end
local function emit(s,k,a,b,n)
    table.insert(s.events,{kind=k,a=a,b=b,value=n or 1})
end
local function segment(s,k,p,q,n,o)
    table.insert(s.segments,{kind=k,x=p.x,y=p.y,z=p.z,tx=q.x,ty=q.y,tz=q.z,value=n,a=o})
end
local function push(s,o,f,p)
    if not o or o.fixed then return end
    local j=mul(f,s.dt)
    if p then s.world:impulse_at(o.body,j.x,j.y,j.z,p.x,p.y,p.z)
    else s.world:impulse(o.body,j.x,j.y,j.z) end
end
local function torque(s,o,axis,n)
    -- Equal opposite forces give a pure moment even on an offset centre of mass.
    local arm=unit(cross(axis,if math.abs(axis.y)<.9 then Y else Z))
    local p=pose(s,o).p
    local force=mul(cross(axis,arm),n*.5)
    push(s,o,force,add(p,arm))
    push(s,o,mul(force,-1),sub(p,arm))
end
local function velocity(s,o,p)
    local x,y,z,i,j,k=s.world:velocity(o.body)
    local linear,angular=v(x,y,z),v(i,j,k)
    if p then
        local prop=s.props[o]
        local center=point(pose(s,o),v(prop.com_x,prop.com_y,prop.com_z))
        if (o.liquid or 0)>0 then
            local f=pose(s,o)
            local water=add(f.p,mul(f.u,o.h*(o.liquid/o.capacity-1)*.45))
            center=add(center,mul(sub(water,center),o.liquid/(o.mass+o.liquid)))
        end
        linear=add(linear,cross(angular,sub(p,center)))
    end
    return linear,angular
end

function Rig:matrix(o)
    self.frames[o]=nil
    local f=pose(self,o)
    local r,u,d,p=f.r,f.u,f.d,f.p
    return {r.x,r.y,r.z,0,u.x,u.y,u.z,0,d.x,d.y,d.z,0,p.x,p.y,p.z,1}
end

local channel={tube=true,funnel=true}
local powered={fan=true,motor=true,winch=true,conveyor=true,switch=true,spring=true}
local function payload(s,o)
    if not o.capacity or s.wet[o]==o.liquid then return end
    local fill=o.liquid/o.capacity
    s.world:set_payload(o.body,o.liquid,{y=o.h*(fill-1)*.45,w=.9*o.w,h=.9*o.h*fill,d=.9*o.d})
    s.wet[o]=o.liquid
end
function Rig:add(o)
    assert(o.body and not self.byBody[o.body],"expected a new body")
    local props=self.world:body_properties(o.body)
    self.props[o]=props
    self.byBody[o.body]=o
    table.insert(self.objects,o)
    if not o.mass then o.mass=props.total_mass end
    if o.capacity or o.liquid or kind(o)=="tank" or kind(o)=="bucket" then
        o.capacity=math.max(.001,o.capacity or .65*1000*o.w*o.h*o.d)
        o.liquid=math.clamp(o.liquid or 0,0,o.capacity)
        payload(self,o)
    end
    return o
end
local function connected(s,start,solidOnly)
    local found,list={[start]=true},{start}
    local i=1
    while i<=#list do
        local a=list[i]
        for _,l in s.links do
            if solidOnly and (l.mode=="spring" or l.mode=="rope") then continue end
            local b=if l.a==a then l.b elseif l.b==a then l.a else nil
            if b and not b.broken and not found[b] then
                found[b]=true
                table.insert(list,b)
            end
        end
        i+=1
    end
    return list
end
local function liquidCenter(f,o)
    return add(f.p,mul(f.u,o.h*(o.liquid/o.capacity-1)*.45))
end
function Rig:mass(o)
    local m,p=0,zero
    for _,a in connected(self,o,false) do
        self.frames[a]=nil
        local f,prop=pose(self,a),self.props[a]
        m+=a.mass
        p=add(p,mul(point(f,v(prop.com_x,prop.com_y,prop.com_z)),a.mass))
        if (a.liquid or 0)>0 then
            m+=a.liquid
            p=add(p,mul(liquidCenter(f,a),a.liquid))
        end
    end
    p=mul(p,1/math.max(.0001,m))
    return m,p.x,p.y,p.z
end

local function ring(s,a,b,n)
    if (s.cool[a] or 0)>s.time then return end
    s.cool[a]=s.time+.24
    emit(s,"ring",a,b,n)
end
local function activate(self,a,on,source)
    if not self.props[a] or a.broken then return false end
    if kind(a)=="bell" then
        emit(self,"activate",a,nil,1)
        ring(self,a,nil,1)
        return true
    end
    if not powered[kind(a)] and not a.capacity then return false end
    if on==nil then on=not a.active end
    for _,o in (if kind(a)=="switch" then connected(self,a,true) else {a}) do
        if powered[kind(o)] or o.capacity then
            if (o.active==true)~=on then
                o.active=on
                emit(self,"activate",o,if o~=a then a else source,if on then 1 else 0)
            end
        elseif kind(o)=="bell" and on then ring(self,o,a,1) end
    end
    return true
end
function Rig:activate(a,on)
    return activate(self,a,on,nil)
end

local function unhook(s,i,k,load)
    local l=table.remove(s.links,i)
    for _,j in l.joints do s.world:remove_joint(j) end
    emit(s,k,l.a,l.b,load)
end
function Rig:disconnect(a,b)
    local count=0
    for i=#self.links,1,-1 do
        local l=self.links[i]
        if (l.a==a and (not b or b==l.b)) or (l.b==a and (not b or b==l.a))
            or (l.pulley==a and not b) then
            unhook(self,i,"disconnect")
            count+=1
        end
    end
    return count
end
function Rig:remove(o)
    if not self.props[o] then return false end
    self:disconnect(o)
    if self.wet[o] then self.world:set_payload(o.body,0) self.wet[o]=nil end
    table.remove(self.objects,table.find(self.objects,o))
    self.props[o],self.frames[o],self.byBody[o.body],self.cool[o]=nil,nil,nil,nil
    return true
end

local function route(s,l)
    local p,q=point(pose(s,l.a),l.anchorA),point(pose(s,l.b),l.anchorB)
    local mid=if l.pulley then pose(s,l.pulley).p else nil
    local d=if mid then len(sub(mid,p))+len(sub(mid,q)) else len(sub(q,p))
    return d,p,q,mid
end
local function nearbyPulley(s,l)
    local direct,p,q=route(s,l)
    local best,extra=nil,.9
    for _,o in s.objects do
        if kind(o)=="pulley" and o~=l.a and o~=l.b and not o.broken then
            local m=pose(s,o).p
            local gap=len(sub(m,p))+len(sub(m,q))-direct
            if gap<extra then best,extra=o,gap end
        end
    end
    return best
end
local function pin(s,l,pa,pb)
    local id=s.world:pin(l.a.body,l.b.body,{ax=pa.x,ay=pa.y,az=pa.z,
        bx=pb.x,by=pb.y,bz=pb.z,contacts=false})
    table.insert(l.joints,id)
end
local function mount(s,l,opt)
    local a,b=pose(s,l.a),pose(s,l.b)
    local hinge=l.mode~="fixed"
    local rot=if kind(l.a)=="wheel" or kind(l.a)=="axle" then a else b
    local axis=if opt.axis then unit(opt.axis) else rot.r
    assert(len(axis)>.99,"zero hinge axis")
    local p=opt.pivot or (if hinge then rot.p else mul(add(a.p,b.p),.5))
    l.axisA=inverse(a,axis)
    local other=inverse(b,axis)
    -- A native hinge takes the same local axis on both bodies. Two separated
    -- pins preserve arbitrary relative rotation when the local frames differ.
    if hinge and dot(l.axisA,other)>.99999 then
        local pa,pb=localPoint(a,p),localPoint(b,p)
        table.insert(l.joints,s.world:hinge(l.a.body,l.b.body,{x=other.x,y=other.y,z=other.z,
            ax=pa.x,ay=pa.y,az=pa.z,bx=pb.x,by=pb.y,bz=pb.z,contacts=false}))
        return
    end
    local function at(q) pin(s,l,localPoint(a,q),localPoint(b,q)) end
    local span=math.clamp(math.max(l.a.w,l.b.w)*.35,.18,.7)
    at(add(p,mul(axis,span)))
    at(sub(p,mul(axis,span)))
    if not hinge then at(add(p,mul(unit(cross(axis,if math.abs(axis.y)<.9 then Y else Z)),span))) end
end
local modes={fixed=true,hinge=true,drive=true,rope=true,spring=true}
function Rig:connect(a,b,mode,pulley,opt)
    mode=mode or "fixed"
    opt=opt or {}
    if not self.props[a] or not self.props[b] or a==b or a.broken or b.broken then return nil,"invalid bodies" end
    if not modes[mode] then return nil,"unknown joint" end
    if pulley and (not self.props[pulley] or pulley==a or pulley==b or kind(pulley)~="pulley") then return nil,"invalid pulley" end
    for _,l in self.links do
        if (l.a==a and l.b==b) or (l.b==a and l.a==b) then return nil,"already linked" end
    end
    table.clear(self.frames)
    local l={a=a,b=b,mode=mode,joints={},anchorA=opt.anchorA or zero,anchorB=opt.anchorB or zero,
        strength=opt.strength or math.min(a.strength or math.huge,b.strength or math.huge)}
    if mode=="rope" or mode=="spring" then
        if mode=="rope" and pulley~=false then l.pulley=pulley or nearbyPulley(self,l) end
        l.rest=opt.rest or math.max(.04,(route(self,l)))
        l.stiffness=opt.stiffness or (if mode=="rope" then 850 else 180)
    else
        local ok,why=pcall(mount,self,l,opt)
        if not ok then
            for _,j in l.joints do self.world:remove_joint(j) end
            return nil,tostring(why)
        end
    end
    table.insert(self.links,l)
    emit(self,"connect",a,b)
    return l
end

local function reduced(a,b)
    local inv=(if a.fixed then 0 else 1/math.max(.01,a.mass+(a.liquid or 0)))
        +(if b.fixed then 0 else 1/math.max(.01,b.mass+(b.liquid or 0)))
    return if inv>0 then 1/inv else 1
end
local function tension(s,l)
    local d,p,q,m=route(s,l)
    local rope=l.mode=="rope"
    local rest=l.rest
    for _,o in {l.a,l.b} do
        if o.active and kind(o)=="winch" then
            l.rest=math.max(o.minLength or .25,l.rest-(o.speed or 1.4)*power(o)*s.dt)
            rest=l.rest
        elseif o.active and kind(o)=="spring" then rest+=o.stroke or .8 end
    end
    local u,t=unit(sub(m or q,p)),unit(sub(m or p,q))
    local pivotSpeed=if m then velocity(s,l.pulley,m) else zero
    local rate=dot(sub(pivotSpeed,velocity(s,l.a,p)),u)+dot(sub(pivotSpeed,velocity(s,l.b,q)),t)
    -- Implicit one-step compliance keeps light objects from exploding on stiff cords.
    local mass=reduced(l.a,l.b)
    local k=l.stiffness
    local damping=(if rope then 1.6 else .4)*math.sqrt(k*mass)
    local force=(k*(d-rest)+(damping+k*s.dt)*rate)/(1+s.dt*(damping+k*s.dt)/mass)
    if rope then force=if d<rest then 0 else math.max(0,force) end
    if math.abs(force)>l.strength then return math.abs(force) end
    force=math.clamp(force,-1200,1200)
    if math.abs(force)>.001 then
        push(s,l.a,mul(u,force),p)
        push(s,l.b,mul(t,force),q)
        if m then push(s,l.pulley,mul(add(u,t),-force),m) end
        if math.abs(force)>.5 then emit(s,"pull",l.a,l.b,force) end
    end
    segment(s,"rope",p,m or q,force,l.a)
    if m then segment(s,"rope",m,q,force,l.b) end
    return math.abs(force)
end
local function load(s,l)
    if #l.joints==0 then return tension(s,l) end
    if l.strength==math.huge then return 0 end
    -- Rapier exposes residual anchor error but no impulse readback for joints.
    local gap=0
    for _,j in l.joints do
        local x,y,z,u,t,w=s.world:joint_points(j)
        if not x then return math.huge end
        gap=math.max(gap,len(v(x-u,y-t,z-w)))
    end
    return reduced(l.a,l.b)*gap/(s.dt*s.dt)
end
local function transmit(s,motor)
    -- Split a finite torque budget over reachable bearings. A hinge between
    -- a frame and an axle drives the axle. Rigidly mounted wheels inherit spin.
    local group=connected(s,motor,true)
    local bearings={}
    for _,l in s.links do
        if (l.mode=="drive" or l.mode=="hinge") and table.find(group,l.a) then
            local a,b=kind(l.a),kind(l.b)
            if l.mode=="drive" or a=="axle" or a=="wheel" or b=="axle" or b=="wheel" then
                table.insert(bearings,l)
            end
        end
    end
    for _,l in bearings do
        local rotor,stator=l.b,l.a
        if kind(l.a)=="wheel" or kind(l.a)=="axle" or l.b==motor then rotor,stator=l.a,l.b end
        local axis=rotate(pose(s,l.a),l.axisA)
        local _,vr=velocity(s,rotor)
        local _,vs=velocity(s,stator)
        local err=(motor.speed or 9)-dot(sub(vr,vs),axis)
        local limit=power(motor)*(motor.torque or 13)/#bearings
        local radius=math.max(.03,math.min(rotor.h,rotor.d)*.5)
        local n=math.clamp(.4*rotor.mass*radius*radius*err/s.dt,-limit,limit)
        if math.abs(n)>.0001 then
            torque(s,rotor,axis,n)
            torque(s,stator,axis,-n)
            emit(s,"drive",motor,rotor,n)
        end
    end
end

local function contact(s,a,b,n,rise)
    if not a or a.broken then return end
    local k=kind(a)
    -- Ignore the support impulse and the tiny drop onto a shelf at spawn.
    -- A heavier pair needs a larger pulse to produce an audible strike.
    local resting=if b then (.24+12*s.dt)*reduced(a,b) else 0
    if rise>(a.threshold or .32)+resting then
        if k=="bell" then ring(s,a,b,rise)
        elseif k=="switch" and (s.cool[a] or 0)<=s.time then
            s.cool[a]=s.time+.32
            activate(s,a,nil,b)
        end
    end
    if k=="conveyor" and a.active and b and not b.fixed then
        local f=pose(s,a)
        local p=pose(s,b).p
        local h=dot(sub(p,f.p),f.u)
        if h<a.h*.4 then return end
        local at=add(p,mul(f.u,a.h*.5-h))
        local slip=dot(sub(velocity(s,b,at),velocity(s,a,at)),f.d)
        local mu=math.sqrt(s.props[a].friction*s.props[b].friction)
        local grip=math.min(180*power(a),(n/s.dt)*mu*3)
        local force=math.clamp(((a.speed or 2.6)*power(a)-slip)*b.mass*14,-grip,grip)
        if math.abs(force)>.001 then
            push(s,b,mul(f.d,force),at)
            push(s,a,mul(f.d,-force),at)
            emit(s,"convey",a,b,force)
        end
    end
end

-- Apertures are mathematical ports. The native ray still decides occlusion,
-- including a loose obstruction inside a hollow compound or between machines.
local function ray(s,p,u,d,o)
    return s.world:raycast(p.x,p.y,p.z,u.x,u.y,u.z,d,o.body)
end
local function aperture(s,o,sign)
    local f=pose(s,o)
    local outward=mul(f.u,sign)
    local p=add(f.p,mul(outward,o.h*.5))
    if o.outlet and sign==1 and channel[kind(o)] then
        outward=unit(rotate(f,o.outlet))
    end
    return p,outward
end
local function intercept(s,p,u,limit,owner,water)
    local hit=ray(s,p,u,limit,owner)
    local best=if hit then hit.distance else limit
    local port,side,gain
    for _,o in s.ports do
        if o==owner or (not water and not channel[kind(o)]) then continue end
        local f=pose(s,o)
        local both=channel[kind(o)] and (not water or kind(o)~="funnel")
        for sign=1,(if both then -1 else 1),-2 do
            local q,n=aperture(s,o,sign)
            local facing=-dot(u,n)
            if facing<.18 then continue end
            local t=dot(sub(p,q),n)/facing
            if t<-.015 or t>best+.008 then continue end
            local offset=sub(add(p,mul(u,t)),q)
            local rx,rz=dot(offset,f.r),dot(offset,f.d)
            local threshold=if channel[kind(o)] then .46 else .48
            if o.outlet and sign==1 then
                if len(offset)>math.min(o.w,o.d)*threshold then continue end
            elseif math.abs(rx)>o.w*threshold or math.abs(rz)>o.d*threshold then continue end
            port,side,gain,best=o,sign,facing,math.max(0,t)
        end
    end
    return add(p,mul(u,best)),port,side,gain,hit,best
end
local function exit(s,o,side,p)
    local q,u=aperture(s,o,-side)
    local delta=sub(q,p)
    local blocker=ray(s,p,unit(delta),len(delta),o)
    if blocker then return nil,nil,blocker end
    return add(q,mul(u,.006)),u
end

local function stream(s,fan,p,u,intensity,force,width,speed)
    local owner=fan
    for _=1,6 do
        local q,port,side,gain,hit,d=intercept(s,p,u,7,owner,false)
        if d>.001 then
            table.insert(s.jets,{p=p,u=u,d=d,width=width,intensity=intensity,fan=fan})
            segment(s,"air",p,q,intensity,fan)
        end
        local decay=1/(1+.16*d+.035*d*d)
        force*=decay
        intensity*=decay
        if port then
            local origin,dir,blocker=exit(s,port,side,q)
            if origin then
                local efficiency=.91*gain
                push(s,port,mul(sub(u,mul(dir,efficiency)),force),q)
                p,u,owner=origin,dir,port
                width=math.min(port.w,port.d)*.38
                intensity*=efficiency
                force*=efficiency
                if intensity<.01 then break end
                continue
            end
            hit=blocker
        end
        if hit then
            local target=s.byBody[hit.id]
            if target and target~=fan then
                -- A light prop cannot outrun the jet just because several
                -- samples land on it. Rapier updates velocity after each impulse.
                local slip=speed*decay-dot(velocity(s,target,hit),u)
                force=math.min(force,math.max(0,slip)*target.mass*.48/s.dt)
                if force>.001 then
                    push(s,target,mul(u,force),hit)
                    emit(s,"thrust",fan,target,force)
                end
            end
        end
        break
    end
end
local function blow(s,o)
    local f=pose(s,o)
    local outlet=add(f.p,mul(f.d,o.d*.5+.004))
    local speed=(o.speed or 18)*power(o)
    local axial=dot(velocity(s,o,outlet),f.d)
    local thrust=(o.thrust or 85)*power(o)*math.clamp(1+axial/math.max(.1,speed),0,1)
    push(s,o,mul(f.d,-thrust),outlet)
    -- Centre sample carries a third of the momentum. The other eight account
    -- independently for edge clipping, partial blockage and offset intakes.
    local radius=.32*math.min(o.w,o.h)
    for i=0,8 do
        local angle=math.pi*i*.25
        local r=if i==0 then zero else add(mul(f.r,math.cos(angle)),mul(f.u,math.sin(angle)))
        local share=if i==0 then 1/3 else 1/12
        stream(s,o,add(outlet,mul(r,radius)),unit(add(f.d,mul(r,.072))),
            speed*share,thrust*share,radius*1.35,speed)
    end
end
function Rig:air(x,y,z)
    local p,total=v(x,y,z),zero
    for _,jet in self.jets do
        local delta=sub(p,jet.p)
        local t=dot(delta,jet.u)
        if t<0 or t>jet.d then continue end
        local r=len(sub(delta,mul(jet.u,t)))/math.max(.01,jet.width+.11*t)
        if r<1 then
            local magnitude=jet.intensity*(1-r*r)/(1+.16*t+.035*t*t)
            total=add(total,mul(jet.u,magnitude))
        end
    end
    local n=unit(total)
    return len(total),n.x,n.y,n.z
end

local function pour(s,a,p,amount)
    local owner=a
    a.liquid-=amount
    for _=1,6 do
        local q,o,side=intercept(s,p,down,16,owner,true)
        segment(s,"water",p,q,amount/s.dt,a)
        if not o or o==a then break end
        if channel[kind(o)] then
            local out=exit(s,o,side,q)
            if not out or out.y>=q.y-.005 then break end
            segment(s,"water",q,out,amount/s.dt,a)
            owner,p=o,out
        else
            local kept=math.min(amount,math.max(0,o.capacity-o.liquid))
            if kept>0 then
                o.liquid+=kept
                emit(s,"transfer",a,o,kept)
                amount-=kept
            end
            break
        end
    end
    if amount>0 then emit(s,"spill",a,nil,amount) end
end
local function water(s,o,available)
    local f=pose(s,o)
    local tilt=math.sqrt(math.max(0,1-f.u.y*f.u.y))
    local free=math.clamp(1-.55*math.max(o.w,o.d)*tilt/(o.h*math.max(.01,f.u.y)),0,1)
    if f.u.y<=0 then free=0 end
    local excess=math.max(0,available-o.capacity*free)
    local lip=add(f.p,mul(f.u,o.h*.5))
    if excess>0 then
        local side=if tilt<.001 then Z else unit(v(-f.r.y,0,-f.d.y))
        local distance=.51/math.max(math.abs(side.x)/o.w,math.abs(side.z)/o.d)
        local p=add(lip,mul(rotate(f,side),distance))
        pour(s,o,p,math.min(excess,math.max(2,o.capacity*1.5)*s.dt))
    elseif o.active then
        local reach=o.spout or math.clamp(o.d*.35,.1,.4)
        local base=add(lip,mul(f.d,o.d*.5))
        local amount=math.min(available,math.max(0,o.rate or 3)*power(o)*s.dt)
        if amount>0 then
            local tip=add(base,mul(f.d,reach))
            segment(s,"water",base,tip,amount/s.dt,o)
            pour(s,o,tip,amount)
        end
    end
end

function Rig:step(dt,contacts)
    assert(dt>0,"expected a positive solver interval")
    self.dt=dt
    self.time+=dt
    table.clear(self.frames)
    table.clear(self.ports)
    table.clear(self.jets)
    table.clear(self.segments)
    local wet={}
    for _,o in self.objects do
        if o.broken then
            if (o.liquid or 0)>0 then
                emit(self,"spill",o,nil,o.liquid)
                o.liquid=0
            end
        elseif channel[kind(o)] or o.capacity then
            table.insert(self.ports,o)
            if (o.liquid or 0)>0 then wet[o]=o.liquid end
        end
    end
    for i=#self.links,1,-1 do
        local l=self.links[i]
        if l.a.broken or l.b.broken or (l.pulley and l.pulley.broken) then
            unhook(self,i,"snap",0)
        else
            l.load=load(self,l)
            if l.load>l.strength then unhook(self,i,"snap",l.load) end
        end
    end
    local previous=self.impacts
    self.impacts={}
    for _,c in contacts or self.world:contacts() do
        if c.sensor then continue end
        local a,b=self.byBody[c.a],self.byBody[c.b]
        if not ((a and (kind(a)=="bell" or kind(a)=="switch" or kind(a)=="conveyor"))
            or (b and (kind(b)=="bell" or kind(b)=="switch" or kind(b)=="conveyor"))) then continue end
        local key=tostring(c.a).."/"..tostring(c.b)
        local n=math.max(0,c.impulse-(previous[key] or 0))
        self.impacts[key]=c.impulse
        contact(self,a,b,c.impulse,n)
        contact(self,b,a,c.impulse,n)
    end
    for _,o in self.objects do
        if o.active and not o.broken then
            if kind(o)=="fan" then blow(self,o)
            elseif kind(o)=="motor" then transmit(self,o) end
        end
        -- Snapshot limits prevent newly received liquid travelling through an
        -- arbitrary number of active reservoirs in one tick due to list order.
        if wet[o] then water(self,o,wet[o]) end
    end
    for _,o in self.objects do payload(self,o) end
    local events=self.events
    self.events={}
    return events
end

local function new(world,objects)
    local s=setmetatable({world=world,objects={},byBody={},props={},links={},events={},frames={},
        impacts={},cool={},time=0,ports={},jets={},segments={},wet={}},Rig)
    for _,o in objects or {} do s:add(o) end
    return s
end
return {new=new}

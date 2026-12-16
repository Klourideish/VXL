-- Visual effects live on a caller-supplied clock. No module-global active particles,
-- host handles, random state or mutable render buffers are shared by actors.
local FX = {}
local Frame, Pool = {}, {}
Frame.__index, Pool.__index = Frame, Pool
local clamp, sqrt, cos, sin, tau = math.clamp, math.sqrt, math.cos, math.sin, 2*math.pi
local ZERO, empty = table.freeze({0,0,0}), table.freeze({})

local function number(v,name,lo,hi)
    assert(type(v)=="number" and v>=lo and v<=hi,"FX invalid "..name)
    return v
end
local function integer(v,name,lo,hi)
    assert(number(v,name,lo,hi)%1==0,"FX fractional "..name)
    return v
end
local function rgb(c)
    assert(type(c)=="string" and #c==7 and c:match("^#%x+$"),"FX expects #RRGGBB")
    return c
end
local function point(v)
    return table.freeze({number(v[1],"x",-1e7,1e7),number(v[2],"y",-1e7,1e7),number(v[3] or 0,"z",-1e7,1e7)})
end
-- Products are below 2^53, so low bits survive Luau's number representation.
local function mix(x)
    local a = bit32.bxor(x,bit32.rshift(x,16))*65521
    local b = bit32.bxor(a,bit32.rshift(a,13))*32771
    return bit32.bxor(b,bit32.rshift(b,16))
end
local function noise(seed,i,k)
    return mix(seed+mix(i+mix(k+131)*31)*47)/4294967296
end
function FX.random(seed,i,k)
    return noise(integer(seed,"seed",0,4294967295),integer(i,"index",0,4294967295),
        integer(k or 0,"channel",0,4294967295))
end

-- Curve knots are normalised by lifespan. Colours interpolate in the same
-- encoded byte space as other authored Luau ramps.
local function curve(v,key,lo,hi)
    local function check(x)
        if key=="color" then return rgb(x) end
        return number(x,key,lo,hi)
    end
    if type(v)~="table" then return check(v) end
    integer(#v,key.." knot count",1,64)
    local out,last={},-1
    for i,p in ipairs(v) do
        local t=number(p[1],key.." knot",0,1)
        assert(t>last,"FX "..key.." knot order")
        out[i]=table.freeze({t,check(p[2])})
        last=t
    end
    return table.freeze(out)
end
local function sample(v,t)
    if type(v)~="table" then return v end
    if t<=v[1][1] then return v[1][2] end
    for j=2,#v do
        local a,b=v[j-1],v[j]
        if t<=b[1] then
            local u=(t-a[1])/(b[1]-a[1])
            if type(a[2])=="number" then return math.lerp(a[2],b[2],u) end
            local function ch(k)
                return math.round(math.lerp(tonumber(a[2]:sub(k,k+1),16),tonumber(b[2]:sub(k,k+1),16),u))
            end
            return string.format("#%02X%02X%02X",ch(2),ch(4),ch(6))
        end
    end
    return v[#v][2]
end

-- Shape, colour, speed, initial radius, final radius, initial opacity, emission.
local styles={
    sparks={"streak","#FFD674",2.8,.035,.003,1,1},
    smoke={"disc","#BFC6CF",.3,.12,.42,.24,0},
    dust={"disc","#CEB69A",.7,.06,.25,.39,0},
    fire={"disc","#FF8129",.65,.18,.02,.84,1},
    embers={"disc","#FFCE64",.72,.022,.005,1,1},
    debris={"chip","#AA8470",1.8,.07,.018,1,0},
    flash={"disc","#FFF5C5",0,.38,.04,1,1},
    shockwave={"ring","#FFC864",0,.08,1,.92,1},
    ring={"ring","#FFFFFF",0,.04,1,1,.8},
    beam={"beam","#D0FBFF",0,.04,.04,1,1},
    arc={"arc","#82CCFF",0,.03,.03,1,1},
    sprite={"sprite","#FFFFFF",0,.15,.15,1,0},
    mesh={"mesh","#FFFFFF",0,1,1,1,0},
    particle={"disc","#FFFFFF",1,.06,.01,1,0},
    light={"light","#FFCE66",0,1,1,1,1},
}
local function ramp(first,last) return {{0,first},{1,last}} end
local function layer(d,delay)
    local p=assert(styles[d.kind],"FX unknown layer "..tostring(d.kind))
    local shape=p[1]
    if shape=="mesh" then assert(d.mesh,"FX missing mesh") end
    if shape=="sprite" then assert(d.sprite or d.mesh,"FX missing sprite image or surface") end
    local single=shape=="beam" or shape=="arc" or shape=="light"
    local segments=if shape=="arc" then integer(d.segments or 10,"segments",2,128) else 1
    local count=integer(d.count or 1,"count",1,if single then 1 else 4096)
    local peak=math.max(p[4],p[5])
    return table.freeze({
        kind=d.kind,shape=shape,mesh=d.mesh,sprite=d.sprite,delay=delay,
        count=count,segments=segments,life=number(d.life or .5,"life",.000001,86400),
        interval=number(d.interval or 0,"interval",0,86400),socket=d.socket,follow=d.follow==true,
        velocity=point(d.velocity or ZERO),acceleration=point(d.acceleration or ZERO),
        offset=point(d.offset or ZERO),speed=number(d.speed or p[3],"speed",0,1e6),
        spread=number(d.spread or (if shape=="arc" then .12 else tau),"spread",0,1e6),
        angle=number(d.angle or 0,"angle",-1e6,1e6),depth=number(d.depth or 0,"depth",0,1e6),
        length=number(d.length or .06,"length",0,1e6),spin=number(d.spin or 0,"spin",-1e6,1e6),
        color=curve(d.color or p[2],"color"),size=curve(d.size or peak,"size",0,1e6),
        scale=curve(d.scale or (if type(d.size)=="table" then 1 else ramp(p[4]/peak,p[5]/peak)),"scale",0,1e6),
        alpha=curve(d.alpha or ramp(p[6],0),"alpha",0,1),
        emissive=curve(d.emissive or p[7],"emissive",0,1),light=curve(d.light or (1-p[7]),"light",0,1),
        rotation=curve(d.rotation or 0,"rotation",-1e6,1e6),morph=curve(d.morph or 0,"morph",-1e6,1e6),
        roughness=curve(d.roughness or .65,"roughness",0,1),specular=curve(d.specular or 0,"specular",0,1),
        intensity=curve(d.intensity or 1,"intensity",0,4),horizontal=d.horizontal==true,
    })
end

local definitions=setmetatable({}, {__mode="k"})
function FX.define(layers)
    integer(#layers,"layer count",1,128)
    local rows,duration,cost={},0,0
    local function add(row)
        cost+=row.count*row.segments
        assert(cost<=8192 and #rows<128,"FX sequence too large")
        rows[#rows+1]=row
        duration=math.max(duration,row.delay+row.life+(row.count-1)*row.interval)
    end
    for _,d in ipairs(layers) do
        local delay=number(d.delay or 0,"delay",-86400,86400)
        if d.effect then
            assert(definitions[d.effect],"FX sequence needs a compiled effect")
            for _,row in ipairs(d.effect.layers) do
                local copy=table.clone(row)
                copy.delay=number(copy.delay+delay,"combined delay",-86400,86400)
                add(table.freeze(copy))
            end
        else add(layer(d,delay)) end
    end
    local def=table.freeze({layers=table.freeze(rows),duration=duration,cost=cost})
    definitions[def]=true
    return def
end

function FX.frame(budget)
    local b=budget or empty
    local n=integer(b.limit or 512,"limit",0,8192)
    return setmetatable({limit=n,transparent=integer(b.transparent or n,"transparent",0,8192),
        lightLimit=integer(b.lights or 0,"lights",0,32),workLimit=integer(b.work or math.max(n*4,256),"work",1,65536),
        count=0,work=0,translucent=0,dropped=0,droppedLights=0,overflow=0,peak=0,rows={},lights={}},Frame)
end
function Frame:reset()
    -- Keep bounded scratch but release external handles even if this frame is empty.
    for i=1,self.count do
        local r=self.rows[i]
        r.mesh,r.sprite,r.before,r.after=nil,nil,nil,nil
    end
    self.count,self.work,self.translucent,self.dropped,self.droppedLights,self.overflow=0,0,0,0,0,0
    table.clear(self.lights)
end
local function take(frame,transparent,shape,x,y,z,size,color,alpha)
    if alpha<=0 or size<=0 then return end
    if frame.count>=frame.limit or (transparent and frame.translucent>=frame.transparent) then
        frame.dropped+=1
        return
    end
    local i=frame.count+1
    frame.count=i
    frame.peak=math.max(frame.peak,i)
    if transparent then frame.translucent+=1 end
    local r=frame.rows[i]
    if not r then
        r={model=table.create(16,0),style={}}
        frame.rows[i]=r
    end
    r.shape,r.x,r.y,r.z,r.size,r.rotation=shape,x,y,z,size,0
    r.color,r.alpha,r.horizontal=color,clamp(alpha,0,1),false
    r.x2,r.y2,r.z2=nil,nil,nil
    local o=r.style
    o.color=color..string.format("%02X",math.round(255*r.alpha))
    o.transparent,o.light,o.emissive,o.specular,o.roughness,o.morph=transparent,0,1,0,nil,nil
    return r
end
function Frame:mesh(mesh,model,color,alpha,style)
    assert(mesh and #model==16,"FX mesh requires geometry and an affine matrix")
    local o=style or empty
    local r=take(self,o.transparent~=false or alpha<1,"placed",model[13],model[14],model[15],1,rgb(color),alpha)
    if not r then return false end
    r.mesh=mesh
    table.move(model,1,16,1,r.model)
    r.style.light,r.style.emissive,r.style.specular=o.light,o.emissive,o.specular
    r.style.roughness,r.style.morph=o.roughness,o.morph
    return true
end
function Frame:light(position,color,intensity,range)
    if intensity<=0 or range<=.01 then return false end
    number(intensity,"light intensity",0,16)
    number(range,"light range",.01,1e7)
    if #self.lights>=self.lightLimit then self.droppedLights+=1 return false end
    self.lights[#self.lights+1]={position=point(position),color=rgb(color),intensity=intensity,range=range,shadow=false}
    return true
end
function Frame:each(visit)
    for i=1,self.count do visit(self.rows[i]) end
end
local function line(frame,x,y,z,a,b,c,width,color,alpha,previous)
    if (a-x)^2+(b-y)^2+(c-z)^2<1e-16 then return end
    local r=take(frame,true,"line",x,y,z,width,color,alpha)
    if r then
        r.x2,r.y2,r.z2=a,b,c
        if previous then previous.after,r.before=r,previous end
    end
    return r
end
function Frame:trail(points,width,color,alpha)
    -- Oldest first. False entries break a strip on a cut or teleport.
    integer(#points,"trail length",0,4097)
    rgb(color)
    local previous
    for i=2,#points do
        local a,b=points[i-1],points[i]
        if a and b then
            local u=(i-1)/(#points-1)
            previous=line(self,a[1],a[2],a[3] or 0,b[1],b[2],b[3] or 0,width*sqrt(u),color,(alpha or 1)*u,previous)
        else previous=nil end
    end
end
function Frame:echo(mesh,models,color,alpha,style)
    integer(#models,"echo length",0,128)
    for i,m in ipairs(models) do
        if m then self:mesh(mesh,m,color,alpha*(i/#models)^2,style) end
    end
end

local function finish(r,d,u,t)
    if r then
        r.mesh,r.sprite,r.horizontal=d.mesh,d.sprite,d.horizontal
        r.rotation=sample(d.rotation,u)+d.spin*t
        local o=r.style
        o.light,o.emissive=sample(d.light,u),sample(d.emissive,u)
        o.specular,o.roughness,o.morph=sample(d.specular,u),sample(d.roughness,u),sample(d.morph,u)
    end
end

local function connection(frame,d,age,u,seed,x,y,z,to,size,color,alpha)
    local dx,dy,dz=to[1]-x,to[2]-y,(to[3] or 0)-z
    if dx*dx+dy*dy+dz*dz<1e-16 then return end
    local px,py,pz=-dy,dx,0
    local m=sqrt(px*px+py*py)
    if m<1e-8 then px,py,m=1,0,1 end
    local a,b,c=x,y,z
    local previous
    for j=1,d.segments do
        local f=j/d.segments
        local r=if j==d.segments then 0 else (noise(seed,j,math.floor(age*20))-.5)*2*d.spread/m
        local xx,yy,zz=x+dx*f+px*r,y+dy*f+py*r,z+dz*f
        previous=line(frame,a,b,c,xx,yy,zz,size,color,alpha,previous)
        finish(previous,d,u,age)
        a,b,c=xx,yy,zz
    end
end

local function emit(frame,d,t,seed,i,origin,to)
    local u=t/d.life
    local color,alpha=sample(d.color,u),sample(d.alpha,u)
    local size=sample(d.size,u)*sample(d.scale,u)
    if alpha<=0 or size<=0 then return end
    local angle=d.angle+d.spread*(noise(seed,i,0)-.5)
    local speed=d.speed*(.55+.45*noise(seed,i,1))
    local v,a,o=d.velocity,d.acceleration,d.offset
    local vx,vy,vz=v[1]+speed*cos(angle),v[2]+speed*sin(angle),v[3]+d.depth*(2*noise(seed,i,2)-1)
    local h=.5*t*t
    local x=origin[1]+o[1]+vx*t+a[1]*h
    local y=origin[2]+o[2]+vy*t+a[2]*h
    local z=(origin[3] or 0)+o[3]+vz*t+a[3]*h
    if d.shape=="light" then
        frame:light({x,y,z},color,alpha*sample(d.intensity,u),size)
    elseif d.shape=="beam" or d.shape=="arc" then
        connection(frame,d,t,u,seed,x,y,z,assert(to,"FX beam needs target"),size,color,alpha)
    elseif d.shape=="streak" then
        local k=math.min(t,d.length)
        local back=k*(t-.5*k)
        finish(line(frame,x-vx*k-a[1]*back,y-vy*k-a[2]*back,z-vz*k-a[3]*back,x,y,z,size,color,alpha),d,u,t)
    else
        finish(take(frame,true,d.shape,x,y,z,size,color,alpha),d,u,t)
    end
end

function Frame:sample(def,age,context)
    assert(definitions[def],"FX expected a compiled sequence")
    number(age,"age",-1e9,1e9)
    local ctx=context or empty
    local seed=integer(ctx.seed or 0,"seed",0,4294967295)
    for k,d in ipairs(def.layers) do
        local elapsed=age-d.delay
        if elapsed<0 or elapsed>=d.life+(d.count-1)*d.interval then continue end
        local first,last=0,d.count-1
        -- A rate emitter may be almost exhausted on seek. Visit only its
        -- potentially active births, then test the precise half-open interval.
        if d.interval>0 then
            first=math.max(0,math.floor((elapsed-d.life)/d.interval))
            last=math.min(last,math.ceil(elapsed/d.interval))
        end
        local layerSeed=mix(seed+mix(k)*31)
        local cached,lastTime
        for i=first,last do
            local t=elapsed-d.interval*i
            if t<0 or t>=d.life then continue end
            if self.work+d.segments>self.workLimit then
                self.overflow+=1
                return
            end
            self.work+=d.segments
            local origin
            if d.socket then
                -- Historical lookups must use a pure reader. Missing samples
                -- break the effect at a teleport instead of jumping to zero.
                local at=if d.follow then age else d.delay+i*d.interval
                if at~=lastTime then
                    cached=assert(ctx.at,"FX socket requires context.at")(d.socket,at)
                    lastTime=at
                end
                origin=cached
            elseif d.follow then origin=ctx.current or ctx.origin
            else origin=ctx.origin or ZERO end
            if origin then emit(self,d,t,layerSeed,i,origin,ctx.target) end
        end
    end
end

-- Fixed tick stateful particles for simple environmental rebounds. Keep
-- accepted birth order on compaction so compositing remains deterministic.
function FX.pool(options)
    local opts=options or empty
    return setmetatable({rows={},free={},count=0,tick=0,dropped=0,peak=0,
        limit=integer(opts.limit or 256,"pool limit",1,4096),
        hz=integer(opts.hz or 120,"pool hz",1,1000),
        floor=if opts.floor then number(opts.floor,"floor",-1e7,1e7) else nil,
        bounce=number(opts.bounce or .36,"bounce",0,1),
    },Pool)
end
function Pool:spawn(p)
    if self.count>=self.limit then self.dropped+=1 return false end
    local life=number(p.life or 1,"particle life",.000001,86400)
    local x,v,a=point(p.origin or ZERO),point(p.velocity or ZERO),point(p.acceleration or ZERO)
    local color,size=rgb(p.color or "#FFFFFF"),number(p.size or .06,"particle size",.000001,1e6)
    local spin=number(p.spin or 0,"particle spin",-1e6,1e6)
    local r=table.remove(self.free) or {}
    r.x,r.y,r.z,r.vx,r.vy,r.vz=x[1],x[2],x[3],v[1],v[2],v[3]
    r.px,r.py,r.pz=r.x,r.y,r.z
    r.ax,r.ay,r.az=a[1],a[2],a[3]
    r.spin,r.size,r.color,r.mesh=spin,size,color,p.mesh
    r.born,r.ticks=self.tick,math.ceil(life*self.hz)
    self.count+=1
    self.peak=math.max(self.peak,self.count)
    self.rows[self.count]=r
    return true
end
function Pool:step(ticks)
    integer(ticks,"step ticks",0,4096)
    assert(ticks*self.count<=262144,"FX split large advances into chunks")
    local dt=1/self.hz
    for _=1,ticks do
        self.tick+=1
        local n=0
        for i=1,self.count do
            local r=self.rows[i]
            if self.tick-r.born>=r.ticks then
                r.mesh=nil
                self.free[#self.free+1]=r
            else
                r.px,r.py,r.pz=r.x,r.y,r.z
                r.vx,r.vy,r.vz=r.vx+r.ax*dt,r.vy+r.ay*dt,r.vz+r.az*dt
                r.x,r.y,r.z=r.x+r.vx*dt,r.y+r.vy*dt,r.z+r.vz*dt
                if self.floor and r.y<self.floor then
                    r.y,r.vy=self.floor,math.abs(r.vy)*self.bounce
                end
                n+=1
                self.rows[n]=r
            end
        end
        for i=n+1,self.count do self.rows[i]=nil end
        self.count=n
    end
end
function Pool:sample(frame,fraction)
    local k=number(fraction or 1,"fraction",0,1)
    for _,p in ipairs(self.rows) do
        local t=math.max(0,self.tick-p.born-1+k)
        local r=take(frame,true,if p.mesh then "mesh" else "disc",
            math.lerp(p.px,p.x,k),math.lerp(p.py,p.y,k),math.lerp(p.pz,p.z,k),p.size,p.color,1-t/p.ticks)
        if r then r.mesh,r.rotation=p.mesh,p.spin*t/self.hz end
    end
end
local snapshots=setmetatable({}, {__mode="k"})
function Pool:snapshot()
    local rows={}
    for i,p in ipairs(self.rows) do rows[i]=table.freeze(table.clone(p)) end
    local snapshot=table.freeze({rows=table.freeze(rows),tick=self.tick,dropped=self.dropped,peak=self.peak,
        hz=self.hz,floor=self.floor,limit=self.limit,bounce=self.bounce})
    snapshots[snapshot]=true
    return snapshot
end
function Pool:restore(s)
    assert(snapshots[s] and s.hz==self.hz and s.floor==self.floor and s.limit==self.limit and s.bounce==self.bounce,
        "FX snapshot does not match pool")
    self.tick,self.count,self.dropped,self.peak=s.tick,#s.rows,s.dropped,s.peak
    table.clear(self.rows)
    table.clear(self.free)
    for i,p in ipairs(s.rows) do self.rows[i]=table.clone(p) end
end

-- A frame can be drawn through several cameras. View budgets apply to the
-- resulting commands only, never to the accepted particles or their timelines.
local function submit(frame,view,paint)
    local left=number(view.area or 1e12,"area budget",0,1e12)
    local limit=integer(view.limit or frame.limit,"view limit",0,8192)
    local count,culled,cost=0,0,0
    assert(not view.area or view.measure,"FX area requires measure")
    for i=1,frame.count do
        local r=frame.rows[i]
        if count>=limit then culled+=frame.count-i+1 break end
        if view.visible and not view.visible(r) then culled+=1 continue end
        local area=if view.measure then number(view.measure(r),"projected area",0,1e12) else 0
        if area>left then culled+=1 continue end
        if (view.paint and view.paint(r)) or paint(r) then
            count+=1
            left-=area
            cost+=area
        end
    end
    return count,culled,cost
end

local V,unit,dot,cross=vector.create,vector.normalize,vector.dot,vector.cross
local X,Y,Z=V(1,0,0),V(0,1,0),V(0,0,1)
local function perpendicular(normal,up)
    local side=cross(up,normal)
    if dot(side,side)<1e-10 then side=cross(if math.abs(normal.y)<.9 then Y else X,normal) end
    return unit(side)
end
local function sideOf(r,front)
    return perpendicular(unit(V(r.x2-r.x,r.y2-r.y,r.z2-r.z)),front)
end
local function join(a,b,front)
    local x,y=sideOf(a,front),sideOf(b,front)
    local sum=x+y
    -- Keep reversals finite and stop acute corners growing long spikes.
    if dot(sum,sum)<1e-8 then return x*(a.size*.5) end
    local normal=unit(sum)
    return normal*(.25*(a.size+b.size)/math.max(.5,dot(normal,x)))
end
local function edges(r,front)
    local side=sideOf(r,front)*(.5*r.size)
    return if r.before then join(r.before,r,front) else side,
        if r.after then join(r,r.after,front) else side
end
local function canvas(r)
    local x,y,w,c=r.x,r.y,r.size,r.style.color
    if r.shape=="line" then
        if x==r.x2 and y==r.y2 then return false end
        if r.before or r.after then
            local a,b=edges(r,Z)
            vxl.polygon({x-a.x,y-a.y,r.x2-b.x,r.y2-b.y,r.x2+b.x,r.y2+b.y,x+a.x,y+a.y},c)
        else vxl.line(x,y,r.x2,r.y2,w,c) end
    elseif r.shape=="ring" then
        vxl.push()
        vxl.translate(x,y)
        vxl.scale(w)
        vxl.path("M1 0 A1 1 0 0 1 -1 0 A1 1 0 0 1 1 0 Z",c,.13)
        vxl.pop()
    elseif r.shape=="chip" or r.sprite then
        vxl.push()
        vxl.translate(x,y)
        vxl.rotate(r.rotation)
        if r.sprite then r.sprite:draw(-w,-w,w*2,w*2)
        else vxl.rect(-w,-.6*w,2*w,1.2*w,c) end
        vxl.pop()
    elseif r.mesh then return false
    else vxl.circle(x,y,w,c) end
    return true
end
function Frame:draw2d(view)
    return submit(self,view or empty,canvas)
end

-- Four small shared geometries. The ribbon maps X to half the segment,
-- Y and Z to its independent start and end edges. Neighbours can therefore
-- share exact mitered corners without updating a mesh or skin palette.
function FX.geometry(S)
    local disc,ring,faces,rim={0,0,0},{},{},{}
    local n=24
    for i=0,n-1 do
        local x,y=cos(tau*i/n),sin(tau*i/n)
        local a,b=2*i+1,2*((i+1)%n)+1
        local j=3*i
        disc[j+4],disc[j+5],disc[j+6]=x,y,0
        faces[j+1],faces[j+2],faces[j+3]=1,i+2,(i+1)%n+2
        j*=2
        ring[j+1],ring[j+2],ring[j+3]=x,y,0
        ring[j+4],ring[j+5],ring[j+6]=x*.87,y*.87,0
        rim[j+1],rim[j+2],rim[j+3]=a,b,a+1
        rim[j+4],rim[j+5],rim[j+6]=b,b+1,a+1
    end
    return table.freeze({disc=S.mesh(disc,faces),ring=S.mesh(ring,rim),
        ribbon=S.mesh({-1,-1,0,1,0,-1,1,0,1,-1,1,0},{1,2,3,1,3,4}),
        chip=S.mesh({-1,-1,0,1,-1,0,1,1,0,-1,1,0},{1,2,3,1,3,4})})
end

local function matrix(m,u,v,w,x,y,z)
    m[1],m[2],m[3],m[4]=u.x,u.y,u.z,0
    m[5],m[6],m[7],m[8]=v.x,v.y,v.z,0
    m[9],m[10],m[11],m[12]=w.x,w.y,w.z,0
    m[13],m[14],m[15],m[16]=x,y,z,1
end
function Frame:draw3d(S,geometry,camera)
    local view=camera or empty
    local front=if view.forward then -V(unpack(view.forward)) else Z
    assert(dot(front,front)>1e-12,"FX invalid camera forward")
    front=unit(front)
    local right=perpendicular(front,if view.up then V(unpack(view.up)) else Y)
    local up=cross(front,right)
    local model=table.create(16,0)
    return submit(self,view,function(r)
        if r.shape=="placed" then
            S.draw(r.mesh,r.model,r.style)
            return true
        end
        local mesh=r.mesh
        if not mesh then
            if r.sprite then return false end
            local kit=assert(geometry,"FX draw3d needs prepared geometry")
            mesh=if r.shape=="line" then kit.ribbon else kit[r.shape]
        end
        local x,y,z,w=r.x,r.y,r.z,r.size
        if r.shape=="line" then
            local half=V(r.x2-x,r.y2-y,r.z2-z)*.5
            local a,b=edges(r,front)
            matrix(model,half,a,b,x+half.x,y+half.y,z+half.z)
        else
            local a,b,c=right,up,front
            if r.horizontal then a,b,c=X,-Z,Y
            elseif r.shape=="mesh" then a,b,c=X,Y,Z end
            local cs,sn=cos(r.rotation)*w,sin(r.rotation)*w
            matrix(model,a*cs+b*sn,(b*cs-a*sn)*(if r.shape=="chip" then .6 else 1),c*w,x,y,z)
        end
        S.draw(mesh,model,r.style)
        return true
    end)
end

return table.freeze(FX)

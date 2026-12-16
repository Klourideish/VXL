-- Indexed construction for spatial-render. Builders own their buffers and budgets.
local Spatial=require("spatial-render")
local Material=require("spatial-material")
local K={source=".vxl/modules/spatial-builder@0.1/main.luau"}
local B={}
B.__index=B
local tau,sin,cos=2*math.pi,math.sin,math.cos
K.X,K.Y,K.Z=table.freeze({1,0,0}),table.freeze({0,1,0}),table.freeze({0,0,1})

local function segments(n,minimum)
    assert(n>=minimum and n%1==0,"invalid spatial-builder segment count")
    return n
end
function K.new(options)
    local o=options or {}
    local budget=if o.yield_every then segments(o.yield_every,1) else nil
    return setmetatable({p={},c={},i={},uv={},budget=budget,left=budget,
        density=o.density,legacy=o.legacy},B)
end

local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b)
    return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]}
end
local function unit(a)
    local d=math.sqrt(a[1]^2+a[2]^2+a[3]^2)
    assert(d>0 and d<math.huge,"spatial-builder needs a nonzero finite direction")
    return {a[1]/d,a[2]/d,a[3]/d}
end
local function basis(w,guide)
    local side=guide and cross(guide,w)
    if not side or dot(side,side)<1e-18 then
        side=cross(if math.abs(w[2])<.92 then K.Y else K.Z,w)
    end
    local u=unit(side)
    return u,cross(w,u)
end
local function offset(p,u,v,w,x,y,z)
    return p[1]+x*u[1]+y*v[1]+z*w[1],p[2]+x*u[2]+y*v[2]+z*w[2],p[3]+x*u[3]+y*v[3]+z*w[3]
end
function K.mix(a,b,t)
    local ca,cb=tonumber(a:sub(2,7),16),tonumber(b:sub(2,7),16)
    local function channel(s)
        return math.clamp(math.round(math.lerp(math.floor(ca/s)%256,math.floor(cb/s)%256,t)),0,255)
    end
    return string.format("#%02X%02X%02X",channel(65536),channel(256),channel(1))
end
function K.power(a,b) return math.sign(a)*math.abs(a)^b end
function K.curve(n,f)
    local path=table.create(segments(n,1)+1)
    for i=0,n do path[i+1]={f(i/n)} end
    return path
end
function K.bezier(a,b,c,d,n)
    return K.curve(n or 14,function(t)
        local s=1-t
        local function ch(k) return a[k]*s^3+3*b[k]*s*s*t+3*c[k]*s*t*t+d[k]*t^3 end
        return ch(1),ch(2),ch(3)
    end)
end

function B:v(x,y,z,c,u,v)
    local p,uv=self.p,self.uv
    local i=#self.c+1
    p[#p+1],p[#p+2],p[#p+3]=x,y,z
    self.c[i]=c
    uv[#uv+1],uv[#uv+2]=u or x,v or z
    if self.left then
        self.left-=1
        if self.left==0 then self.left=self.budget coroutine.yield() end
    end
    return i
end
function B:tri(a,b,c)
    local i=self.i
    i[#i+1],i[#i+2],i[#i+3]=a,b,c
end
function B:face(c,...)
    local base=#self.c
    for i=1,select("#",...) do
        local p=select(i,...)
        self:v(p[1],p[2],p[3],p[4] or c,p[5],p[6])
        if i>=3 then self:tri(base+1,base+i-1,base+i) end
    end
end

-- Preserve exact attachment parameters even when not on the lower density lattice.
-- Endpoints are implicit. The normal uniform case needs no parameter array.
local function axis(n,count,wrap,locked,marks)
    segments(n,if wrap then 3 else 1)
    count=if locked then n else segments(count,if wrap then 3 else 1)
    assert(count<=n,"density exceeds the authored segments")
    if not marks then return count,nil end
    local values=table.create(count+1)
    for i=0,count do values[i+1]=i/count end
    local seen={}
    for _,k in marks do
        assert(k%1==0 and k>=0 and k<=n,"invalid spatial-builder landmark")
        if not seen[k] and (k*count)%n~=0 then
            seen[k]=true
            -- A rounded index may already be represented by a nearby sample.
            -- Snap it instead of creating duplicate sections in a sweep.
            local i=math.round(k*count/n)
            if math.round((i/count)*n)==k then values[i+1]=k/n
            else table.insert(values,k/n) end
        end
    end
    table.sort(values)
    return #values-1,values
end
local function strip(self,a,b,n,nx,reverse)
    local indices=self.i
    local k=#indices
    for i=0,n-1 do
        local next=(i+1)%nx
        local p,q,r,s=a+i,a+next,b+next,b+i
        if reverse then q,s=s,q end
        indices[k+1],indices[k+2],indices[k+3]=p,q,r
        indices[k+4],indices[k+5],indices[k+6]=p,r,s
        k+=6
    end
end
function B:grid(n,m,fn,closed,loop,sampling)
    local cols,rows=n,m
    if self.density then cols,rows=self.density(n,m) end
    local nx,us=axis(n,cols,closed,sampling and sampling.lock_u,sampling and sampling.columns)
    local ny,vs=axis(m,rows,loop,sampling and sampling.lock_v,sampling and sampling.rows)
    local width=nx+(if closed then 0 else 1)
    local base=#self.c+1
    local reverse=sampling and sampling.reverse
    for j=0,ny-(if loop then 1 else 0) do
        local v=if vs then vs[j+1] else j/ny
        local row=if ny==m and not vs then j+1 else math.round(v*m)+1
        for i=0,width-1 do
            local u=if us then us[i+1] else i/nx
            self:v(fn(u,v,if nx==n and not us then i+1 else math.round(u*n)+1,row))
        end
        if j>0 then strip(self,base+(j-1)*width,base+j*width,nx,width,reverse) end
    end
    if loop then strip(self,base+(ny-1)*width,base,nx,width,reverse) end
end
function B:loft(n,sections,point,closed,sampling)
    local opts=if sampling then table.clone(sampling) else {}
    opts.lock_v=true
    self:grid(n,#sections-1,function(u,_,i,j)
        return point(sections[j],u,i,j)
    end,closed,false,opts)
end
function B:oval(c,x,y,z,rx,ry,rz,n,power)
    n=n or 16
    self:grid(n,math.ceil(n*.55),function(u,v)
        local a,b=tau*u,math.pi*(v-.5)
        local dx,dy,dz=cos(a)*cos(b),sin(b),sin(a)*cos(b)
        if power then dx,dy,dz=K.power(dx,power),K.power(dy,power),K.power(dz,power) end
        return x+rx*dx,y+ry*dy,z+rz*dz,c
    end,true,false,{reverse=not self.legacy})
end
function B:turn(c,p,w,profile,n)
    w=unit(w)
    local u,v=basis(w)
    self:loft(n or 24,profile,function(row,t)
        local a=t*tau
        local x,y,z=offset(p,u,v,w,cos(a)*row[2],sin(a)*row[2],row[1])
        return x,y,z,row[3] or c
    end,true)
end
function B:disc(c,p,w,r,h,n)
    local b=math.min(r*.18,h*.23)
    self:turn(c,p,w,{{0,0},{0,r-b},{b,r},{h-b,r},{h,r-b},{h,0}},n)
end
function B:ring(c,p,w,r,d,n,m)
    w=unit(w)
    local u,v=basis(w)
    m=m or 8
    self:grid(n or 24,m,function(t,s,_,j)
        local a,b=t*tau,if self.legacy then tau*(j-1)/m else tau*s
        local radius=r+cos(b)*d
        local x,y,z=offset(p,u,v,w,cos(a)*radius,sin(a)*radius,sin(b)*d)
        return x,y,z,c
    end,true,not self.legacy)
end
function B:rod(c,p,q,r,n,r2)
    local w=sub(q,p)
    local d=math.sqrt(w[1]^2+w[2]^2+w[3]^2)
    self:turn(c,p,w,{{0,0},{0,r},{d,r2 or r},{d,0}},n or 10)
end

-- At cusps prefer the outgoing direction. Carry a valid frame over repeated
-- samples. Only an initial run of identical points needs a forward search.
local function tangent(path,j,previous)
    local prev,next=path[math.max(j-1,1)],path[math.min(j+1,#path)]
    local d=sub(next,prev)
    if dot(d,d)==0 then
        d=sub(next,path[j])
        if dot(d,d)==0 then
            if previous then return previous end
            for i=j+2,#path do
                d=sub(path[i],path[j])
                if dot(d,d)>0 then break end
            end
        end
    end
    return unit(d)
end
local function transport(u,w,t)
    -- Shortest rotation w -> t, written in the tangent plane. At a reversal
    -- the rotation is ambiguous. Keep u and flip the binormal instead.
    local den=1+dot(w,t)
    local amount=if den>1e-8 then dot(u,t)/den else 0
    local side={}
    for i=1,3 do side[i]=u[i]-amount*(w[i]+t[i]) end
    local up=unit(cross(t,side))
    return cross(up,t),up
end
function B:sweep(n,path,section,guide,sampling)
    local u,v,w
    self:grid(n,#path-1,function(t,f,i,j)
        if t==0 then
            local next=tangent(path,j,w)
            if self.legacy or not w then u,v=basis(next,v or guide)
            else u,v=transport(u,w,next) end
            w=next
        end
        local x,y,c,s,r=section(t,f,i,j)
        local px,py,pz=offset(path[j],u,v,w,x,y,0)
        return px,py,pz,c,s,r
    end,true,false,sampling)
end
function B:pipe(c,path,r,n)
    self:sweep(n or 8,path,function(t,f,_,j)
        local d=if type(r)=="number" then r else r(f)
        return d*cos(t*tau),d*sin(t*tau),path[j][4] or c
    end)
end
function B:finish(surface,flat)
    local mesh=Spatial.mesh(self.p,self.i,self.c,{smooth=not flat,normals=self.normals,
        joints=self.joints,weights=self.weights,correction=self.correction})
    if surface then mesh=Material.bind(mesh,surface,self.uv) end
    return mesh,#self.i/3,#self.c
end
function B:correct(x,y,z)
    self.correction=self.correction or {}
    local n=#self.correction
    self.correction[n+1],self.correction[n+2],self.correction[n+3]=x,y,z
end
-- Two-way blend along a parametrised centreline.
function K.weight(b,t,n)
    b.joints,b.weights=b.joints or {},b.weights or {}
    local v=math.clamp(t*n,0,n-.00001)
    local j=math.floor(v)
    local offset=#b.joints
    b.joints[offset+1],b.joints[offset+2],b.joints[offset+3],b.joints[offset+4]=j+1,j+2,0,0
    b.weights[offset+1],b.weights[offset+2],b.weights[offset+3],b.weights[offset+4]=1-v+j,v-j,0,0
end
return K

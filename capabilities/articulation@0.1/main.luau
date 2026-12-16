-- Public data uses XYZ triples and column-major affine matrices throughout.
-- No module-level mutable scratch. A pose or support lock belongs to its caller.
local Spatial = require("spatial-render")
local Path = require("spatial-path")
local A = {source = ".vxl/modules/articulation@0.1/main.luau"}
local sin, cos, pi, abs, sqrt, clamp = math.sin, math.cos, math.pi, math.abs, math.sqrt, math.clamp
local X, Y, Z = {1,0,0}, {0,1,0}, {0,0,1}
local eps = 1e-10

local function finite(x)
    return type(x) == "number" and abs(x) < math.huge
end
local function positive(x)
    return finite(x) and x > eps and x <= 1e10
end
local function xyz(p)
    assert(#p == 3 and abs(p[1]) <= 1e10 and abs(p[2]) <= 1e10 and abs(p[3]) <= 1e10,
        "expected a finite XYZ triple in working range")
    return p
end
local function count(n, lo, hi)
    if n % 1 ~= 0 or n < lo or n > hi then error("expected an integer count in "..lo..".."..hi,2) end
    return n
end
local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function move(a,b,t) return {a[1]+b[1]*t,a[2]+b[2]*t,a[3]+b[3]*t} end
local function scale(a,t) return {a[1]*t,a[2]*t,a[3]*t} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function length(a) return sqrt(dot(a,a)) end
local function cross(a,b)
    return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]}
end
local function unit(p)
    local n = length(p)
    assert(n > eps and n < math.huge, "zero or invalid direction")
    return scale(p,1/n)
end
local function plane(p,axis)
    return move(p,axis,-dot(p,axis))
end
local function perpendicular(pole,axis)
    local offset = plane(pole,axis)
    if length(offset) > eps*math.max(1,length(pole)) then return unit(offset),false end
    -- Deterministic even on a direct seek to a parallel pole.
    local a,b,c = abs(axis[1]),abs(axis[2]),abs(axis[3])
    local fallback = if a<=b and a<=c then X elseif b<=c then Y else Z
    return unit(plane(fallback,axis)),true
end

local function affine(m)
    assert(#m == 16 and m[4]==0 and m[8]==0 and m[12]==0 and m[16]==1,
        "expected a column-major affine matrix")
    for i=1,16 do if not finite(m[i]) then error("nonfinite matrix element "..i,2) end end
    return m
end
function A.transform(model)
    if model and model[1] ~= nil then return table.clone(affine(model)) end
    return Spatial.transform(model or {})
end

-- Preserve the authored multiplication order of Kip, Monty and Calder.
-- This is Rz(roll) Ry(yaw) Rx(pitch) S, distinct from Spatial.transform.
function A.zyx(x,y,z,roll,yaw,pitch,sx,sy,sz)
    local ca,sa = cos(roll or 0),sin(roll or 0)
    local cb,sb = cos(yaw or 0),sin(yaw or 0)
    local cc,sc = cos(pitch or 0),sin(pitch or 0)
    local u,v,w = sx or 1,sy or 1,sz or 1
    return {ca*cb*u,sa*cb*u,-sb*u,0,
        (ca*sb*sc-sa*cc)*v,(sa*sb*sc+ca*cc)*v,cb*sc*v,0,
        (ca*sb*cc+sa*sc)*w,(sa*sb*cc-ca*sc)*w,cb*cc*w,0,x,y,z,1}
end
local function product(a,b,m)
    for i=1,3 do
        for j=0,12,4 do
            m[i+j]=a[i]*b[j+1]+a[i+4]*b[j+2]+a[i+8]*b[j+3]+(if j==12 then a[12+i] else 0)
        end
    end
    m[4],m[8],m[12],m[16]=0,0,0,1
    return m
end
function A.compose(a,b)
    return product(a,b,table.create(16,0))
end
function A.point(m,x,y,z)
    return {m[13]+m[1]*x+m[5]*y+m[9]*z,m[14]+m[2]*x+m[6]*y+m[10]*z,m[15]+m[3]*x+m[7]*y+m[11]*z}
end
function A.vector(m,x,y,z)
    return {m[1]*x+m[5]*y+m[9]*z,m[2]*x+m[6]*y+m[10]*z,m[3]*x+m[7]*y+m[11]*z}
end
local function basis(m)
    affine(m)
    return {m[1],m[2],m[3]},{m[5],m[6],m[7]},{m[9],m[10],m[11]}
end
function A.inspect(m)
    local x,y,z=basis(m)
    local det=dot(x,cross(y,z))
    local skew=math.max(abs(dot(x,y)),abs(dot(y,z)),abs(dot(z,x)))
    local stretch=math.max(abs(dot(x,x)-1),abs(dot(y,y)-1),abs(dot(z,z)-1))
    assert(finite(det) and finite(skew) and finite(stretch),"matrix outside working range")
    return {determinant=det,orthogonality=skew,scale_error=stretch,
        rigid=det>0 and skew<=.001 and stretch<=.001}
end
function A.inverse(m)
    local x,y,z=basis(m)
    local a,b,c=cross(y,z),cross(z,x),cross(x,y)
    local d=dot(x,a)
    assert(finite(d) and abs(d)>eps*length(x)*length(y)*length(z),"singular bind or support frame")
    local p={m[13],m[14],m[15]}
    return affine({a[1]/d,b[1]/d,c[1]/d,0,a[2]/d,b[2]/d,c[2]/d,0,a[3]/d,b[3]/d,c[3]/d,0,
        -dot(p,a)/d,-dot(p,b)/d,-dot(p,c)/d,1})
end
function A.inverse_bind(rest)
    local inverse=table.create(count(#rest,1,128))
    for i=1,#rest do inverse[i]=table.freeze(A.inverse(rest[i])) end
    return table.freeze(inverse)
end
function A.palette(bind,posed,out)
    count(#bind,1,128)
    assert(#bind==#posed and out~=bind and out~=posed,"palette size mismatch or aliased output")
    if out then
        local seen={[out]=true,[bind]=true,[posed]=true}
        for i=1,#bind do seen[bind[i]]=true seen[posed[i]]=true end
        for i=1,#bind do
            local row=out[i]
            if row then
                assert(not seen[row],"palette output row aliases another row or input")
                seen[row]=true
            end
        end
    end
    local rows=out or table.create(#bind)
    for i=1,#bind do
        local row=rows[i] or table.create(16,0)
        rows[i]=product(posed[i],bind[i],row)
    end
    for i=#rows,#bind+1,-1 do rows[i]=nil end
    return rows
end

-- Two-link geometry in the plane of the target and pole directions.
-- Flexion is zero at full extension. Scale both links only at the far limit.
function A.two_link(root,target,a,b,options)
    local o=options or {}
    local bend=o.bend or 1
    local extension=o.extension or 1
    local lo,hi=o.min_angle or 0,o.max_angle or pi
    assert(positive(a) and positive(b),"links need finite positive lengths")
    assert(bend==1 or bend==-1,"bend must be 1 or -1")
    assert(lo>=0 and lo<=hi and hi<=pi,"flexion must be ordered in 0..pi")
    assert(extension>=1 and extension<=1e4,"extension is a maximum length ratio >= 1")
    assert((o.min_reach==nil or (finite(o.min_reach) and o.min_reach>=0))
        and (o.max_reach==nil or (finite(o.max_reach) and o.max_reach>=0)), "invalid reach bound")
    local function span(angle)
        -- The half-angle form preserves precision for equal links near full fold.
        if angle==pi then return abs(a-b) end
        return sqrt((a-b)^2+4*a*b*cos(.5*angle)^2)
    end
    local restMax=span(lo)
    local near=math.max(span(hi),o.min_reach or 0)
    local far=math.min(restMax*extension,o.max_reach or math.huge)
    assert(near<=far and finite(near) and finite(far),"infeasible reach interval")
    local delta=sub(xyz(target),xyz(root))
    local distance=length(delta)
    local axis=if distance>eps then scale(delta,1/distance) else unit(xyz(o.axis or Y))
    local side,fallback=perpendicular(xyz(o.pole or Z),axis)
    local d=clamp(distance,near,far)
    local stretch=if restMax>0 then math.max(1,d/restMax) else 1
    a*=stretch b*=stretch
    local along=if d==0 then 0 else clamp(((a-b)*(a+b)+d*d)/(2*d),-a,a)
    local h=sqrt(math.max(0,(a-along)*(a+along)))
    local mid=move(move(root,axis,along),side,bend*h)
    local tip=move(root,axis,d)
    local angle=math.acos(clamp((d*d-a*a-b*b)/(2*a*b),-1,1))
    return mid,tip,{distance=distance,reach=d,residual=length(sub(tip,target)),flexion=angle,
        stretch=stretch,limited=distance<near or distance>far,axis_fallback=distance<=eps,pole_fallback=fallback}
end

-- Quaternion order is x,y,z,w. Swing first in the product swing * twist.
local function qmul(a,b)
    local x,y,z,w=a[1],a[2],a[3],a[4]
    local i,j,k,r=b[1],b[2],b[3],b[4]
    return {w*i+x*r+y*k-z*j,w*j-x*k+y*r+z*i,w*k+x*j-y*i+z*r,w*r-x*i-y*j-z*k}
end
function A.limit_rotation(q,axis,limits)
    local cone=limits.swing or pi
    local lo,hi=limits.twist_min or -pi,limits.twist_max or pi
    assert(cone>=0 and cone<=pi and -pi<=lo and lo<=hi and hi<=pi,"invalid swing or twist interval")
    axis=unit(xyz(axis))
    local n=sqrt(dot(q,q)+q[4]*q[4])
    assert(n>eps and finite(n),"invalid rotation quaternion")
    -- q and -q choose the same branch, even at a half turn.
    local positive=q[4]>0 or (q[4]==0 and (q[1]>0 or (q[1]==0 and (q[2]>0 or (q[2]==0 and q[3]>=0)))))
    if not positive then n=-n end
    q={q[1]/n,q[2]/n,q[3]/n,q[4]/n}
    local z=dot(q,axis)
    local singular=z*z+q[4]^2<=eps^2
    local twist=if singular then 0 else math.atan2(z,q[4])
    local function around(a,t)
        local s=sin(t)
        return {a[1]*s,a[2]*s,a[3]*s,cos(t)}
    end
    local swing=qmul(q,around(axis,-twist))
    local angle=2*math.atan2(length(swing),math.max(0,swing[4]))
    local limited=angle>cone or 2*twist<lo or 2*twist>hi
    if angle>cone then
        swing=if length(swing)>eps then around(unit(swing),cone*.5) else {0,0,0,1}
    end
    twist=clamp(2*twist,lo,hi)
    return qmul(swing,around(axis,.5*twist)),{
        swing=math.min(angle,cone),twist=twist,limited=limited,singular=singular}
end

-- Fixed-root backward/forward projections. A cone measures unsigned flexion.
-- A hinge measures the signed turn in the specified plane instead.
local function constrain(dir,prior,limit,pole)
    if limit.hinge then
        local normal=limit.hinge
        local u=perpendicular(prior,normal)
        local v=cross(normal,u)
        local projected=plane(dir,normal)
        local turn=if length(projected)<=eps then 0 else math.atan2(dot(v,projected),dot(u,projected))
        turn=clamp(turn,limit.lo,limit.hi)
        return move(scale(u,cos(turn)),v,sin(turn))
    end
    local turn=math.acos(clamp(dot(prior,dir),-1,1))
    if limit.lo<=turn and turn<=limit.hi then return dir end
    local lateral=plane(dir,prior)
    local v=if length(lateral)>eps then unit(lateral) else perpendicular(pole,prior)
    turn=clamp(turn,limit.lo,limit.hi)
    return move(scale(prior,cos(turn)),v,sin(turn))
end
function A.chain(points,target,options)
    local o=options or {}
    local n=count(#points,2,64)
    local cap=count(o.iterations or 12,1,64)
    local tolerance=o.tolerance or 1e-5
    assert(positive(tolerance),"invalid chain tolerance")
    local pole=xyz(o.pole or Z)
    local limits={}
    for i,r in o.limits or {} do
        count(i,2,n-1)
        local left=if r.hinge then -pi else 0
        local lo,hi=r.min_angle or left,r.max_angle or pi
        assert(lo>=left and lo<=hi and hi<=pi,"invalid limits at joint "..i)
        limits[i]={lo=lo,hi=hi,hinge=if r.hinge then unit(xyz(r.hinge)) else nil}
    end
    local joints,lengths,rest={}, {}, {}
    local span=0
    for i=1,n do
        joints[i]=table.clone(xyz(points[i]))
        if i==1 then continue end
        local d=sub(joints[i],joints[i-1])
        local size=length(d)
        assert(size>eps,"zero length at link "..(i-1))
        span+=size
        lengths[i-1],rest[i-1]=size,scale(d,1/size)
    end
    local root=joints[1]
    local delta=sub(xyz(target),root)
    local distance=length(delta)
    local axis=if distance>eps then unit(delta) else rest[1]
    -- Break a straight chain's symmetry toward the pole only when needed.
    local straight=true
    for i=2,n do
        if length(plane(sub(joints[i],root),axis))>eps*span then straight=false break end
    end
    if straight and distance<span and length(sub(target,joints[n]))>tolerance then
        local across=perpendicular(pole,axis)
        for i=2,n-1 do joints[i]=move(joints[i],across,.1*span*sin(pi*(i-1)/(n-1))) end
    end
    local best,err,iterations=nil,math.huge,0
    for pass=1,cap do
        iterations=pass
        if distance<span then
            joints[n]=target
            for i=n-1,2,-1 do
                local d=sub(joints[i+1],joints[i])
                local u=if length(d)>eps then unit(d) else rest[i]
                joints[i]=move(joints[i+1],u,-lengths[i])
            end
        end
        local prior
        for i=1,n-1 do
            local d=sub(joints[i+1],joints[i])
            local u=if distance>=span then axis elseif length(d)>eps then unit(d) else rest[i]
            if limits[i] then u=constrain(u,prior,limits[i],pole) end
            joints[i+1]=move(joints[i],u,lengths[i])
            prior=u
        end
        local residual=length(sub(target,joints[n]))
        if residual<err then best,err=table.clone(joints),residual end
        if err<=tolerance or distance>=span then break end
    end
    local deviation=0
    for i=1,n-1 do deviation=math.max(deviation,abs(length(sub(best[i+1],best[i]))-lengths[i])) end
    return best,{iterations=iterations,residual=err,converged=err<=tolerance,max_link_error=deviation}
end

-- Flexible stations. +Y follows the path, +Z carries the seam. Roll is
-- absolute with respect to the transported seam rather than cumulative.
local function frame(x,y,z,p)
    return {x[1],x[2],x[3],0,y[1],y[2],y[3],0,z[1],z[2],z[3],0,p[1],p[2],p[3],1}
end
function A.frames(points,options)
    local o=options or {}
    local n=count(#points,2,128)
    local tangents=o.tangents
    assert(not tangents or #tangents==n,"supply a tangent per station")
    local dirs,arc={}, {0}
    for i=1,n do
        xyz(points[i])
        if i==1 then continue end
        local edge=sub(points[i],points[i-1])
        local size=length(edge)
        assert(size>eps,"collapsed span at station "..i)
        dirs[i-1],arc[i]=scale(edge,1/size),arc[i-1]+size
    end
    local out={}
    local prev,seam,fallback=nil,nil,false
    for i=1,n do
        local y=if tangents then xyz(tangents[i])
            elseif i==1 then dirs[1] elseif i==n then dirs[n-1] else move(dirs[i-1],dirs[i],1)
        assert(length(y)>eps,"reversal or stationary tangent at station "..i)
        y=unit(y)
        if prev then
            -- Minimal rotation by half-angle reflection, as for spatial-surface rails.
            local sum=move(prev,y,1)
            assert(length(sum)>eps,"reversing transport at station "..i)
            seam=unit(plane(move(seam,sum,-2*dot(seam,sum)/dot(sum,sum)),y))
        else
            seam,fallback=perpendicular(xyz(o.guide or Z),y)
        end
        local z=seam
        if o.roll then
            local angle=o.roll(arc[i]/arc[n])
            assert(finite(angle),"nonfinite roll at station "..i)
            z=move(scale(seam,cos(angle)),cross(y,seam),sin(angle))
        end
        out[i]=frame(cross(y,z),y,z,points[i])
        prev=y
    end
    return out,{length=arc[n],fallback=fallback}
end
function A.spline(points,intervals,options)
    count(intervals,1,127)
    count(#points,2,128)
    local o=table.clone(options or {})
    assert(not o.tangents,"spline tangents come from spatial-path")
    local path=Path.new(points,o.resolution)
    local samples={}
    o.tangents={}
    for i=0,intervals do
        local x,y,z,dx,dy,dz=Path.sample(path,path.length*i/intervals)
        samples[i+1],o.tangents[i+1]={x,y,z},{dx,dy,dz}
    end
    return A.frames(samples,o)
end

-- Calder's direct fixed-reference profile. The output includes inverse bind
-- for a straight +Y rail from 0 through 1. The tangents need both end margins.
function A.flow(intervals,path,side)
    count(intervals,1,127)
    local s=side or 1
    assert(s==-1 or s==1,"expected side +/-1")
    local rows=table.create(intervals+1)
    for row=0,intervals do
        local u=row/intervals
        local x,y,z=path(u)
        local a,b,c=path(u-.004)
        local d,e,f=path(u+.004)
        local dx,dy,dz=d-a,e-b,f-c
        local n=sqrt(dx*dx+dy*dy+dz*dz)
        if not (finite(x) and finite(y) and finite(z) and n>eps and n<math.huge) then
            error("stationary or invalid flow at station "..(row+1),2)
        end
        local inv=1/n
        local i,j,k=dx*inv,dy*inv,dz*inv
        if 1+s*i>eps then
            local factor=k/(1+s*i)
            a,b,c=-(i+s)*factor,-j*factor,1-k*factor
        else
            -- No unique minimal rotation at the antipode. Preserve the +Z seam.
            local seam=perpendicular(Z,{i,j,k})
            a,b,c=seam[1],seam[2],seam[3]
        end
        rows[row+1]={j*c-k*b,k*a-i*c,i*b-j*a,0,i,j,k,0,a,b,c,0,x-u*i,y-u*j,z-u*k,1}
    end
    return rows
end

-- Bind-time weighting. Callers choose eligible segments per region. Explicit
-- overrides replace all generated influences and cannot be silently trimmed.
function A.weights(p,segments,override)
    xyz(p)
    local values,ids,total={}, {},0
    local function add(j,w)
        count(j,1,128)
        assert(w>=0 and finite(w),"invalid influence at joint "..j)
        if w>0 then
            if not values[j] then table.insert(ids,j) end
            values[j]=(values[j] or 0)+w
        end
    end
    if override then
        for j,w in override do add(j,w) end
        assert(#ids<=4,"at most four positive weight overrides")
    else
        count(#segments,1,128)
        for i=1,#segments do
            local seg=segments[i]
            assert(positive(seg.radius),"invalid weight radius at segment "..i)
            local dir=sub(xyz(seg.b),xyz(seg.a))
            local offset=sub(p,seg.a)
            local d=dot(dir,dir)
            local t=if d>eps*eps then clamp(dot(offset,dir)/d,0,1) else 0
            local dist=length(move(offset,dir,-t))
            add(seg.joint,math.max(0,1-dist/seg.radius)^2)
        end
    end
    table.sort(ids,function(i,j)
        if values[i]==values[j] then return i<j end
        return values[i]>values[j]
    end)
    local joints,weights,kept={0,0,0,0},{0,0,0,0},0
    for i,j in ids do
        total+=values[j]
        if i<=4 then joints[i]=j kept+=values[j] end
    end
    assert(kept>0 and finite(total),"no valid weight coverage, check radius or provide an override")
    for i=1,math.min(4,#ids) do weights[i]=values[ids[i]]/kept end
    return joints,weights,(total-kept)/total
end

local function generationId(g)
    assert(finite(g) and g>=0 and g<=9007199254740991 and g%1==0,"invalid support generation")
    return g
end
function A.pin(support,world,generation)
    local offset=A.point(A.inverse(support),unpack(xyz(world)))
    return table.freeze({offset=table.freeze(offset),generation=generationId(generation)})
end
function A.follow(lock,support,generation)
    if not support then return nil,"missing" end
    if generationId(generation)~=lock.generation then return nil,"replaced" end
    return A.point(affine(support),unpack(lock.offset)),nil
end
function A.plant(lock,desired,weight,support,generation,breakDistance)
    xyz(desired)
    assert(weight>=0 and weight<=1,"invalid plant weight")
    assert(breakDistance==nil or positive(breakDistance),"invalid release distance")
    if weight==0 then return table.clone(desired),nil,"released" end
    if not support then return table.clone(desired),nil,"missing" end
    if not lock then return table.clone(desired),A.pin(support,desired,generation),"acquired" end
    local at,why=A.follow(lock,support,generation)
    if not at then return table.clone(desired),nil,why end
    local delta=sub(at,desired)
    if breakDistance and length(delta)>breakDistance then return table.clone(desired),nil,"overreach" end
    return if weight==1 then at else move(desired,delta,weight),lock,"held"
end
function A.contact(target,actual,normal)
    local delta=sub(xyz(actual),xyz(target))
    local n=unit(xyz(normal))
    local gap=dot(delta,n)
    return {gap=gap,slip=length(move(delta,n,-gap)),distance=length(delta)}
end

return table.freeze(A)

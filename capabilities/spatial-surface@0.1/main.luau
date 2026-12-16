-- Authoring extension. Leave spatial-builder@0.1 and the identity of its prepared meshes intact.
local Base=require("spatial-builder")
local original=Base.new()
local S=table.clone(Base)
S.source=".vxl/modules/spatial-surface@0.1/main.luau"
S.sources=table.freeze({Base.source,S.source})
local B={}
local tau=2*math.pi

local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b)
    return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]}
end
local function length(a) return math.sqrt(dot(a,a)) end
local function unit(a,why)
    local d=length(a)
    assert(d>0 and d<math.huge,why or "invalid direction")
    return {a[1]/d,a[2]/d,a[3]/d}
end
local function basis(w,guide)
    local side=guide and cross(guide,w)
    if not side or dot(side,side)<1e-18 then
        side=cross(if math.abs(w[2])<.92 then Base.Y else Base.Z,w)
    end
    return unit(side)
end
local function plane(p,a,b,x,y)
    return p[1]+x*a[1]+y*b[1],p[2]+x*a[2]+y*b[2],p[3]+x*a[3]+y*b[3]
end
local function position(b,id)
    local k=3*id
    return {b.p[k-2],b.p[k-1],b.p[k]}
end
local function count(n,minimum)
    assert(n%1==0 and n>=minimum and n<=65536,"invalid surface segment count")
    return n
end
local function capacity(b,n,t)
    assert(#b.c+n<=65536 and #b.i+3*t<=196608,
        "surface exceeds spatial.mesh limits, split the region or increase tolerance")
end
local function vertex(b,id)
    assert(id%1==0 and id>=1 and id<=#b.c,"vertex index out of bounds")
end

function S.new(options)
    local b=Base.new(options)
    for k,f in B do b[k]=f end
    b.topology,b.regions,b.anchors,b.boundaries,b.protected={},{},{},{},{}
    return b
end
function B:v(x,y,z,c,s,t)
    if self._generated and self.normals==self._generated then self.normals,self._generated=nil,nil end
    if not c or not (math.abs(x)<math.huge and math.abs(y)<math.huge and math.abs(z)<math.huge
        and (s==nil or math.abs(s)<math.huge) and (t==nil or math.abs(t)<math.huge)) then
        error("missing colour or nonfinite vertex "..(#self.c+1).." in "..(self._region and self._region.name or "surface"))
    end
    local id=original.v(self,x,y,z,c,s,t)
    self.topology[id]=id
    return id
end
function B:beginRegion(name)
    assert(type(name)=="string" and #name>0,"expected a named region")
    assert(not self._region,"close the active region before starting another")
    self._region={name=name,first=#self.i/3+1}
end
function B:endRegion()
    local region=assert(self._region,"no active region")
    region.count=#self.i/3-region.first+1
    assert(region.count>0,"empty region: "..region.name)
    table.insert(self.regions,table.freeze(region))
    self._region=nil
end
function B:anchor(name,id)
    assert(type(name)=="string" and #name>0 and not self.anchors[name],"anchor needs a unique name")
    vertex(self,id)
    self.anchors[name]=id
    self.protected[id]=true
end
function B:boundary(name,indices,kind)
    assert(type(name)=="string" and #name>0 and not self.boundaries[name],"boundary needs a unique name")
    assert(#indices>=2,"expected at least two boundary vertices")
    for _,id in indices do vertex(self,id) end
    for _,id in indices do self.protected[id]=true end
    self.boundaries[name]=table.freeze({kind=kind or "boundary",indices=table.freeze(table.clone(indices))})
end
-- Duplicate a render vertex at an authored UV discontinuity. Never infer
-- identity from position alone. Keep every active deformation channel.
function B:split(id,s,t)
    vertex(self,id)
    local p=position(self,id)
    local copy=self:v(p[1],p[2],p[3],self.c[id],s,t)
    for _,pair in {{self.joints,4},{self.weights,4},{self.correction,3},{self.normals,3}} do
        local data,width=pair[1],pair[2]
        if data then
            assert(#data==(copy-1)*width,"complete vertex channels before splitting a seam")
            table.move(data,(id-1)*width+1,id*width,(copy-1)*width+1)
        end
    end
    self.topology[copy]=self.topology[id]
    self.protected[id],self.protected[copy]=true,true
    self._split=true
    return copy
end
-- Match the area weighting of spatial.mesh across explicitly shared IDs.
function B:shade()
    if self.normals and self.normals~=self._generated then return self.normals end
    local p,indices=self.p,self.i
    local sums,normals=table.create(#p,0),table.create(#p)
    for i=1,#indices,3 do
        local a,b,c=3*indices[i],3*indices[i+1],3*indices[i+2]
        local x,y,z=p[b-2]-p[a-2],p[b-1]-p[a-1],p[b]-p[a]
        local u,v,w=p[c-2]-p[a-2],p[c-1]-p[a-1],p[c]-p[a]
        local nx,ny,nz=y*w-z*v,z*u-x*w,x*v-y*u
        for j=i,i+2 do
            local k=3*self.topology[indices[j]]
            sums[k-2]+=nx
            sums[k-1]+=ny
            sums[k]+=nz
        end
    end
    for i,id in self.topology do
        local k=3*id
        local x,y,z=sums[k-2],sums[k-1],sums[k]
        local norm=math.sqrt(x*x+y*y+z*z)
        if not (norm>0 and norm<math.huge) then
            error("cannot smooth vertex "..i..", check winding, collapsed faces or supply authored normals")
        end
        normals[3*i-2],normals[3*i-1],normals[3*i]=x/norm,y/norm,z/norm
    end
    self.normals,self._generated=normals,normals
    return normals
end
function B:finish(surface,flat)
    assert(not self._region,"close the active region before finish")
    if self.normals==self._generated then self.normals=nil end
    if self._split and not flat and not self.normals then self:shade() end
    return original.finish(self,surface,flat)
end

function B:fan(hub,ring,reverse)
    vertex(self,hub)
    assert(#ring>=3,"a fan needs a complete ring")
    capacity(self,0,#ring)
    local used={[hub]=true}
    for _,id in ring do
        vertex(self,id)
        assert(not used[id],"fan repeats a vertex index")
        used[id]=true
    end
    for i,id in ring do
        local nextId=ring[i%#ring+1]
        if reverse then self:tri(hub,nextId,id) else self:tri(hub,id,nextId) end
    end
end
local function strip(b,a,d,n,reverse)
    for i=1,n do
        local j=i%#a+1
        local p,q,r,s=a[i],a[j],d[j],d[i]
        if reverse then q,s=s,q end
        b:tri(p,q,r)
        b:tri(p,r,s)
    end
end
local function rings(b,n,m,singular,point,reverse)
    local prev
    for j=0,m do
        local row={}
        if singular(j) then
            row[1]=b:v(point(0,j))
        else
            for i=0,n-1 do row[i+1]=b:v(point(tau*i/n,j)) end
        end
        if prev then
            if #prev==1 then
                if #row>1 then b:fan(prev[1],row,not reverse) end
            elseif #row==1 then
                b:fan(row[1],prev,reverse)
            else
                strip(b,prev,row,n,reverse)
            end
        end
        prev=row
    end
end
local function density(b,n,m,lock)
    count(n,3) count(m,1)
    if not b.density then return n,m end
    local cols,rows=b.density(n,m)
    if lock then rows=m end
    assert(cols<=n and rows<=m,"density exceeds authored samples")
    return count(cols,3),count(rows,1)
end
function B:turn(color,origin,axis,profile,n)
    if self.legacy then return original.turn(self,color,origin,axis,profile,n) end
    local w=unit(axis)
    local a=basis(w)
    local d=cross(w,a)
    local cols,rows=density(self,n or 24,#profile-1,true)
    local poles=0
    for j,row in profile do
        assert(row[2]>=0 and row[2]<math.huge and math.abs(row[1])<math.huge,"invalid turn row "..j)
        if row[2]==0 then
            assert(j==1 or j==#profile,"split the turn at interior pole "..j)
            poles+=1
        end
    end
    assert(#profile>poles,"turn has no positive radius")
    capacity(self,(#profile-poles)*cols+poles,(2*rows-poles)*cols)
    rings(self,cols,rows,function(j) return profile[j+1][2]==0 end,function(t,j)
        local row=profile[j+1]
        local x,y,z=plane(origin,a,d,math.cos(t)*row[2],math.sin(t)*row[2])
        return x+w[1]*row[1],y+w[2]*row[1],z+w[3]*row[1],row[3] or color
    end,false)
end
function B:rod(color,p,q,r,n,r2)
    if self.legacy then return original.rod(self,color,p,q,r,n,r2) end
    r2=r2 or r
    assert(r>=0 and r2>=0 and r+r2>0,"invalid rod radii")
    local w=sub(q,p)
    local d=length(w)
    local profile={{0,0}}
    if r>0 then table.insert(profile,{0,r}) end
    if r2>0 then table.insert(profile,{d,r2}) end
    table.insert(profile,{d,0})
    self:turn(color,p,w,profile,n or 10)
end
function B:oval(color,x,y,z,rx,ry,rz,n,power)
    if self.legacy then return original.oval(self,color,x,y,z,rx,ry,rz,n,power) end
    assert(rx>0 and ry>0 and rz>0 and (not power or power>0),"invalid oval scale")
    n=n or 16
    local cols,rows=density(self,n,math.ceil(n*.55),false)
    rows=math.max(2,rows)
    capacity(self,(rows-1)*cols+2,(2*rows-2)*cols)
    rings(self,cols,rows,function(j) return j==0 or j==rows end,function(t,j)
        if j==0 or j==rows then return x,y+(if j==0 then -ry else ry),z,color end
        local phi=math.pi*(j/rows-.5)
        local a,b,c=math.cos(t)*math.cos(phi),math.sin(phi),math.sin(t)*math.cos(phi)
        if power then a,b,c=S.power(a,power),S.power(b,power),S.power(c,power) end
        return x+rx*a,y+ry*b,z+rz*c,color
    end,true)
end

-- The sagitta of one chord of a regular n-gon is 2r sin²(pi/(2n)).
function S.segments(radius,tolerance)
    assert(radius>0 and radius<math.huge and tolerance>0 and tolerance<math.huge,"expected positive radius and tolerance")
    if tolerance>=radius*.5 then return 3 end
    return count(math.ceil(math.pi/(2*math.asin(math.sqrt(.5*(tolerance/radius))))),3)
end
local function policy(options)
    local depth=options.max_depth or 10
    local e=options.tolerance
    assert(e and e>0 and e<math.huge,"expected positive finite chord tolerance")
    assert(depth>=0 and depth<=16 and depth%1==0,"max_depth must be an integer from 0 through 16")
    return depth,e
end
local function schedule(marks)
    local values={0,1}
    local known={[0]=true,[1]=true}
    for _,t in marks or {} do
        assert(t>=0 and t<=1,"protected parameters must be in [0,1]")
        if not known[t] then
            known[t]=true
            table.insert(values,t)
        end
    end
    table.sort(values)
    return values,known
end
local function sampler(f)
    local cache={}
    return function(t)
        if not cache[t] then
            local x,y,z=f(t)
            assert(math.abs(x)<math.huge and math.abs(y)<math.huge and math.abs(z)<math.huge,
                "nonfinite curve sample at "..t)
            cache[t]={x,y,z}
        end
        return cache[t]
    end
end
local function blend(a,b,t)
    return {a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t}
end
local function deviation(sample,a,b,parametric)
    local p,q=sample(a),sample(b)
    local chord=sub(q,p)
    local den=dot(chord,chord)
    local worst,where=0,a
    for j=1,3 do
        local f=j*.25
        local t=a+(b-a)*f
        local v=sample(t)
        -- For patches, retain parametrisation. A straight edge with a varying
        -- speed can still change the shape of the interior Coons blend.
        if not parametric and den>0 then f=math.clamp(dot(sub(v,p),chord)/den,0,1) end
        local error=length(sub(v,blend(p,q,f)))
        if error>worst then worst,where=error,t end
    end
    return worst,where
end

function S.adaptive(point,options)
    local depth,tolerance=policy(options)
    local marks=schedule(options.marks)
    local sample=sampler(point)
    local path,parameters={sample(0)},{0}
    local maxError,worstT=0,0
    local function refine(a,b,left)
        local error,t=deviation(sample,a,b,false)
        local mid=(a+b)*.5
        if error>tolerance and left>0 and mid>a and mid<b then
            refine(a,mid,left-1)
            refine(mid,b,left-1)
        else
            assert(#path<65536,"adaptive curve exceeds 65536 vertices, increase tolerance")
            if error>maxError then maxError,worstT=error,t end
            table.insert(parameters,b)
            table.insert(path,sample(b))
        end
    end
    for j=2,#marks do refine(marks[j-1],marks[j],depth) end
    return path,{segments=#path-1,parameters=parameters,max_error=maxError,worst_t=worstT,limited=maxError>tolerance}
end

local function painted(b,p,color,u,v,i,j)
    local c,s,t=color
    if type(color)=="function" then c,s,t=color(u,v,i,j) end
    return b:v(p[1],p[2],p[3],c,s or u,t or v)
end
local function coons(edges)
    local bottom,top=sampler(edges.bottom),sampler(edges.top)
    local left,right=sampler(edges.left),sampler(edges.right)
    for i,channel in {bottom,top} do
        for j,across in {left,right} do
            local d=length(sub(channel(j-1),across(i-1)))
            assert(d<=1e-10,"incompatible Coons patch corner ("..(j-1)..","..(i-1).."), gap "..d)
        end
    end
    local function evaluate(u,v)
        if v==0 then return bottom(u) elseif v==1 then return top(u) end
        if u==0 then return left(v) elseif u==1 then return right(v) end
        local across=blend(bottom(u),top(u),v)
        local la=sub(left(v),blend(bottom(0),top(0),v))
        local ra=sub(right(v),blend(bottom(1),top(1),v))
        return {across[1]+(1-u)*la[1]+u*ra[1],
            across[2]+(1-u)*la[2]+u*ra[2],across[3]+(1-u)*la[3]+u*ra[3]}
    end
    return evaluate,bottom,top,left,right
end
local function bisect(params,flags)
    local next={0}
    for i=2,#params do
        local mid=(params[i-1]+params[i])*.5
        if flags[i] and mid>params[i-1] and mid<params[i] then table.insert(next,mid) end
        table.insert(next,params[i])
    end
    return next
end
function B:patch(edges,color,options)
    local depth,tol=policy(options)
    local us,marksU=schedule(options.u_marks)
    local vs,marksV=schedule(options.v_marks)
    local eval,bottom,top,left,right=coons(edges)
    local worst,worstU,worstV=0,0,0
    for level=0,depth do
        capacity(self,#us*#vs,2*(#us-1)*(#vs-1))
        local splitU,splitV,du={},{},{}
        worst=0
        for i=2,#us do
            du[i]=math.max(deviation(bottom,us[i-1],us[i],true),(deviation(top,us[i-1],us[i],true)))
        end
        local row={}
        for i,u in us do row[i]=eval(u,0) end
        for j=2,#vs do
            local dv=math.max(deviation(left,vs[j-1],vs[j],true),(deviation(right,vs[j-1],vs[j],true)))
            local nextRow={}
            for i,u in us do nextRow[i]=eval(u,vs[j]) end
            for i=2,#us do
                -- Edge interpolation error plus the worst diagonal departure
                -- of the bilinear cell. This catches a saddle with straight edges.
                local twist=.25*length(sub(sub(row[i],row[i-1]),sub(nextRow[i],nextRow[i-1])))
                local error=du[i]+dv+twist
                if error>worst then
                    worst,worstU,worstV=error,(us[i-1]+us[i])*.5,(vs[j-1]+vs[j])*.5
                end
                if error>tol and not (options.lock_u and du[i]>tol or options.lock_v and dv>tol) then
                    local u=if options.lock_u then 0 else du[i]+twist*.5
                    local v=if options.lock_v then 0 else dv+twist*.5
                    if u>=v and u>0 then splitU[i]=true end
                    if v>=u and v>0 then splitV[j]=true end
                end
            end
            row=nextRow
        end
        if worst<=tol or level==depth then break end
        local nu,nv=bisect(us,splitU),bisect(vs,splitV)
        if #nu==#us and #nv==#vs then break end
        us,vs=nu,nv
    end
    local prev
    for j,v in vs do
        local row={}
        for i,u in us do
            row[i]=painted(self,eval(u,v),color,u,v,i,j)
            if marksU[u] or marksV[v] then self.protected[row[i]]=true end
        end
        if prev then strip(self,prev,row,#us-1,options.reverse) end
        prev=row
    end
    return {us=us,vs=vs,max_error=worst,worst_u=worstU,worst_v=worstV,limited=worst>tol}
end

-- Build each sample once, including its deformation and shading data. Both
-- directions may have a final render-only copy across a UV discontinuity.
local function sheet(b,n,m,point,o,loop)
    local width=n+(if o.split then 1 else 0)
    capacity(b,width*(m+(if loop and o.split then 1 else 0)),2*n*(if loop then m else m-1))
    local rows,seamU,seamV={},{},{}
    for j=1,m do
        local row={}
        for i=1,n do row[i]=point(i,j) end
        local id=row[1]
        seamU[j]=id
        if o.split then
            row[n+1]=b:split(id,b.uv[2*id-1]+(o.u_period or 1),b.uv[2*id])
        end
        if j>1 then strip(b,rows[j-1],row,n,o.reverse) end
        rows[j]=row
    end
    for i=1,n do seamV[i]=rows[1][i] end
    if loop then
        local last=rows[1]
        if o.split then
            last={}
            for i,id in rows[1] do
                last[i]=b:split(id,b.uv[2*id-1],b.uv[2*id]+(o.v_period or 1))
            end
        end
        strip(b,rows[m],last,n,o.reverse)
    end
    return {columns=n,rows=m,seam_u=seamU,seam_v=seamV},rows
end

local function bisector(a,b,j)
    local t={a[1]+b[1],a[2]+b[2],a[3]+b[3]}
    assert(dot(t,t)>1e-16,"reversing rail at sample "..j)
    return unit(t)
end
-- Reflect a tangent-plane direction about the half-angle plane.
-- The normal component vanishes under exact arithmetic. Reproject each
-- step so that a long path never accumulates a skewed cross section.
local function transport(x,a,b,j)
    local h=bisector(a,b,j)
    local k=2*dot(h,x)
    local side={x[1]-k*h[1],x[2]-k*h[2],x[3]-k*h[3]}
    return unit(cross(cross(b,side),b))
end
function B:rail(n,path,section,options)
    count(n,3)
    local o=options or {}
    local m=#path
    -- Trigonometric recipes often evaluate 0 and 2*pi a few ulps apart.
    -- Only the redundant end sample of an explicitly closed path qualifies.
    if o.closed and m>=3 then
        local step=math.min(length(sub(path[2],path[1])),length(sub(path[m],path[m-1])))
        if length(sub(path[1],path[m]))<=step*1e-12 then m-=1 end
    end
    count(m,if o.closed then 3 else 2)
    local edges=if o.closed then m else m-1
    capacity(self,n*m,2*n*edges)
    local stations,dirs,span={0},{},0
    for j=1,edges do
        local delta=sub(path[j%m+1],path[j])
        dirs[j]=unit(delta,"invalid or zero-length rail segment "..j)
        local nextSpan=span+length(delta)
        assert(nextSpan>span,"rail segment below working precision at "..j)
        span=nextSpan
        stations[j+1]=span
    end
    local tangents,sides,mitres={},{},{}
    local limit=o.mitre_limit or 4
    if o.mitre then assert(limit>=1 and limit<math.huge,"invalid mitre limit") end
    for j=1,m do
        local a,d=dirs[(j-2)%m+1],dirs[j]
        local t=if a and d then bisector(a,d,j) else a or d
        tangents[j]=t
        if o.mitre and a and d then
            local ratio=1/dot(t,d)
            assert(ratio<=limit,"mitre exceeds limit at rail sample "..j..", ratio "..ratio)
            local change=sub(d,a)
            if dot(change,change)>1e-20 then
                mitres[j]={direction=unit(change),stretch=ratio-1}
            end
        end
        sides[j]=if j==1 then basis(t,o.guide) else transport(sides[j-1],tangents[j-1],t,j)
    end
    local roll=0
    if o.closed then
        local last=transport(sides[m],tangents[m],tangents[1],1)
        roll=math.atan2(dot(cross(last,sides[1]),tangents[1]),dot(last,sides[1]))
    end
    local x,y,v
    local report,rows=sheet(self,n,m,function(i,j)
        if i==1 then
            v=stations[j]/span
            local side,t=sides[j],tangents[j]
            x={plane({0,0,0},side,cross(t,side),math.cos(roll*v),math.sin(roll*v))}
            y=cross(t,x)
        end
        local u=(i-1)/n
        local dx,dy,c,s,r=section(u,v,i,j)
        local px,py,pz=plane(path[j],x,y,dx,dy)
        local mitre=mitres[j]
        if mitre then
            local d=mitre.direction
            local scale=mitre.stretch*(dx*dot(x,d)+dy*dot(y,d))
            px,py,pz=px+scale*d[1],py+scale*d[2],pz+scale*d[3]
        end
        return self:v(px,py,pz,c,s or u,r or v)
    end,o,o.closed)
    if o.mitre then
        for j=1,edges do
            for i=1,n do
                local travel=sub(position(self,rows[j%m+1][i]),position(self,rows[j][i]))
                assert(dot(travel,dirs[j])>0,"folded mitre at segment "..j..", column "..i)
            end
        end
    end
    report.length,report.correction=span,roll
    return report
end

-- Approximate phase matching for unlabelled rings, invariant to translation.
-- Keep the winding and bound work per candidate. For art-directed features,
-- authored marks always take precedence over geometric guesses.
local function phase(prev,points)
    local best,score=1,math.huge
    local probes=math.min(32,#prev-1,#points)
    for first=1,#points do
        local x,y,z,sum=0,0,0,0
        for i=0,probes-1 do
            local p=prev[math.floor((#prev-1)*i/probes)+1]
            local q=points[(first-1+math.floor(#points*i/probes))%#points+1]
            local a,b=prev[1],points[first]
            local dx=(p[1]-a[1])-(q[1]-b[1])
            local dy=(p[2]-a[2])-(q[2]-b[2])
            local dz=(p[3]-a[3])-(q[3]-b[3])
            x,y,z=x+dx,y+dy,z+dz
            sum+=dx*dx+dy*dy+dz*dz
        end
        local e=sum-(x*x+y*y+z*z)/probes
        if e<score then best,score=first,e end
    end
    return best
end

function B:matched(sections,color,options)
    local o=options or {}
    local m=count(#sections,2)
    local anchors=#(sections[1].marks or {})
    local spans=math.max(1,anchors)
    local rings,targets={},{}
    for j,section in sections do
        local points,marks=section.points,section.marks or {}
        local n=count(#points,3)
        capacity(self,n*m,2*n*(m-1))
        assert(#marks==anchors and anchors<=n,"wrong number of loft marks in ring "..j)
        local start=marks[1] or (if o.align and j>1 then phase(rings[j-1].samples,points) else 1)
        local cuts={1}
        for k,id in marks do
            assert(id%1==0 and id>=1 and id<=n,"invalid loft mark in ring "..j)
            cuts[k]=(id-start)%n+1
            assert(k==1 or cuts[k]>cuts[k-1],"loft marks must follow ring "..j.." in order")
        end
        cuts[spans+1]=n+1
        local samples,station={},{0}
        for i=1,n do
            local p,q=points[(start+i-2)%n+1],points[(start+i-1)%n+1]
            local edge=length(sub(p,q))
            assert(edge>0 and edge<math.huge,"invalid loft edge "..i.." in ring "..j)
            samples[i]=p
            station[i+1]=station[i]+edge
            assert(station[i+1]>station[i],"loft edge below working precision in ring "..j)
        end
        samples[n+1]=samples[1]
        for k=1,spans do targets[k]=math.max(targets[k] or 0,cuts[k+1]-cuts[k]) end
        rings[j]={samples=samples,station=station,cuts=cuts}
    end
    local columns=0
    for _,n in targets do columns+=n end
    capacity(self,columns*m,2*columns*(m-1))
    local row,us,landmarks
    local report=sheet(self,columns,m,function(i,j)
        if i==1 then
            row,us,landmarks={},{},{}
            local ring=rings[j]
            local s,p=ring.station,ring.samples
            for k,n in targets do
                local first,last=ring.cuts[k],ring.cuts[k+1]
                if anchors>0 then landmarks[#row+1]=true end
                -- Never resample a corner away. Only add points to shorter
                -- spans, distributing the extra samples along their arc.
                local extra=n-(last-first)
                local used=0
                for h=first,last-1 do
                    local budget=math.floor(extra*((s[h+1]-s[first])/(s[last]-s[first])))
                    local parts=1+budget-used
                    used=budget
                    for step=0,parts-1 do
                        local t=step/parts
                        table.insert(row,if step==0 then p[h] else blend(p[h],p[h+1],t))
                        table.insert(us,(s[h]+(s[h+1]-s[h])*t)/s[#s])
                    end
                end
            end
        end
        local id=painted(self,row[i],color,us[i],(j-1)/(m-1),i,j)
        if landmarks[i] then self.protected[id]=true end
        return id
    end,o,false)
    return report
end
return S

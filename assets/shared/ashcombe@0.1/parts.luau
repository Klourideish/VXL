-- Ashcombe millwork and upholstery. Metres. Keep the grain across U.
local P={}
local sin,cos,pi,sqrt=math.sin,math.cos,math.pi,math.sqrt
local add=table.insert
local white="#FFFFFF"
local ink={}
function P.tone(c,a)
    if a==1 then return c end
    local k=math.round(a*255)
    local shades=ink[c]
    if not shades then shades={} ink[c]=shades end
    if not shades[k] then
        local function channel(i) return math.min(255,math.round(tonumber(c:sub(i,i+1),16)*k/255)) end
        shades[k]=string.format("#%02X%02X%02X",channel(2),channel(4),channel(6))
    end
    return shades[k]
end
function P.blank()
    return {p={},c={},uv={},i={},normals={},regions={}}
end
function P.mark(d,name)
    add(d.regions,{name=name,first=#d.i/3+1,count=0})
end
local function dot(d,x,y,z,nx,ny,nz,u,v,c)
    local m=d.frame
    if m then
        x,y,z=m[1]+m[4]*x+m[5]*y+m[6]*z,m[2]+m[7]*x+m[8]*y+m[9]*z,m[3]+m[10]*x+m[11]*y+m[12]*z
        nx,ny,nz=m[4]*nx+m[5]*ny+m[6]*nz,m[7]*nx+m[8]*ny+m[9]*nz,m[10]*nx+m[11]*ny+m[12]*nz
    end
    local inv=1/sqrt(nx*nx+ny*ny+nz*nz)
    add(d.p,x) add(d.p,y) add(d.p,z) add(d.c,c)
    add(d.normals,nx*inv) add(d.normals,ny*inv) add(d.normals,nz*inv)
    add(d.uv,u) add(d.uv,v)
    return #d.c
end
P.dot=dot
local function tri(d,a,b,c)
    add(d.i,a) add(d.i,b) add(d.i,c)
    local r=d.regions[#d.regions]
    if r then r.count+=1 end
end
local function quad(d,a,b,c,e)
    tri(d,a,b,c) tri(d,a,c,e)
end
P.quad=quad
-- Local X tilt, Z lean, Y facing, all in radians.
function P.at(d,x,y,z,tilt,yaw,lean,fn)
    local a,b,c,e,f,g=cos(tilt),sin(tilt),cos(yaw),sin(yaw),cos(lean),sin(lean)
    local m={x,y,z,c*f,e*b-c*g*a,c*g*b+e*a,g,f*a,-f*b,-e*f,e*g*a+c*b,c*a-e*g*b}
    local parent=d.frame
    if parent then
        for i=1,4 do
            local j=if i==1 then 1 else i+2
            local h=if i==1 then 1 else 3
            local l,r,t=m[j],m[j+h],m[j+2*h]
            for k=0,2 do
                local s=4+3*k
                m[j+h*k]=parent[s]*l+parent[s+1]*r+parent[s+2]*t+(if i==1 then parent[k+1] else 0)
            end
        end
    end
    d.frame=m fn() d.frame=parent
end
-- Vertices of one planar face in winding order. 'turn' aligns the grain
-- with the first edge. UV scale uses the size of one repetition in metres.
function P.face(d,a,b,c,e,col,turn,s,t,off)
    local l,h,w=b[1]-a[1],b[2]-a[2],b[3]-a[3]
    local j,k,q=e[1]-a[1],e[2]-a[2],e[3]-a[3]
    local nx,ny,nz=h*q-w*k,w*j-l*q,l*k-h*j
    local u,v=sqrt(l*l+h*h+w*w),sqrt(j*j+k*k+q*q)
    if turn then u,v=v,u end
    u,v=u/(s or .42),v/(t or 1.13)
    local f=off or 0
    local function p(r,x,y)
        return dot(d,r[1],r[2],r[3],nx,ny,nz,x+f,y+f*.73,col)
    end
    quad(d,p(a,0,0),p(b,if turn then 0 else u,if turn then v else 0),p(c,u,v),p(e,if turn then u else 0,if turn then 0 else v))
end
function P.box(d,x,y,z,w,h,t,c,axis)
    local l,r,b,a,k,f=x-w/2,x+w/2,y-h/2,y+h/2,z-t/2,z+t/2
    local A,B,C,D={l,b,k},{r,b,k},{r,a,k},{l,a,k}
    local E,F,G,H={l,b,f},{r,b,f},{r,a,f},{l,a,f}
    local dir=axis or (if w>=h and w>=t then "x" elseif h>=t then "y" else "z")
    local seed=x*.62+y*3.7+z*.48
    local function face(i,j,m,n,turn) P.face(d,i,j,m,n,c or white,turn,nil,nil,seed) end
    face(E,F,G,H,dir=="x") face(B,A,D,C,dir=="x")
    face(A,E,H,D,dir=="z") face(F,B,C,G,dir=="z")
    face(H,G,C,D,dir=="x") face(A,B,F,E,dir=="x")
end

-- Turned profile. Rows contain height, radius and optional tone multiplier.
-- The longitudinal seam has distinct UV copies with identical normals.
function P.turn(d,x,y,z,rows,steps,col,flute)
    local prev
    for j,p in rows do
        local lo,hi=rows[math.max(1,j-1)],rows[math.min(#rows,j+1)]
        local slope=(lo[2]-hi[2])/math.max(.00001,hi[1]-lo[1])
        local ids={}
        for i=0,steps do
            local a=(i%steps)*2*pi/steps
            local u,v=cos(a),sin(a)
            local r=p[2]+(if flute and i%2==0 then flute else 0)
            local shade=(p[3] or 1)*(if flute and i%2==1 then .84 else 1)
            local k=dot(d,x+r*u,y+p[1],z+r*v,u,slope,v,i/steps,p[1]*1.9,P.tone(col,shade))
            ids[i+1]=k
            if prev and i>0 then quad(d,prev[i],ids[i],k,prev[i+1]) end
        end
        if j==1 or j==#rows then
            local side=if j==1 then -1 else 1
            local cap={}
            for i=1,steps do
                local a=i*2*pi/steps
                local r=p[2]+(if flute and i%2==0 then flute else 0)
                cap[i]=dot(d,x+cos(a)*r,y+p[1],z+sin(a)*r,0,side,0,.5+.5*cos(a),.5+.5*sin(a),col)
            end
            for i=2,steps-1 do
                if j==1 then tri(d,cap[1],cap[i],cap[i+1]) else tri(d,cap[1],cap[i+1],cap[i]) end
            end
        end
        prev=ids
    end
end
function P.rod(d,x,y,z,h,r,c,n,r2)
    P.turn(d,x,y,z,{{-h/2,r},{h/2,r2 or r}},n or 8,c)
end
-- Cut the bottoms of splayed legs level after applying their local tilt.
function P.leg(d,length,foot,head,c)
    local start=#d.p
    P.rod(d,0,0,0,length,foot,c,8,head)
    for i=start+2,#d.p,3 do
        if d.p[i]<.012 then
            d.p[i]=0
            if d.normals[i]<-.9 then d.normals[i-1],d.normals[i],d.normals[i+1]=0,-1,0 end
        end
    end
end
-- Rectangular sections, with circular corners sampled only at the bends.
-- Upholstery rounds into the top and bottom with a narrow seam at the welt.
function P.pad(d,x,y,z,w,h,t,r,b,c,soft,steps)
    local n=steps or (if soft then 3 else 2)
    local edge=math.min(b,h*.42,r*.88)
    local top=h*.5
    local rows
    if soft then
        rows={{-top,edge,-1.0,.75},{-top+edge*.31,edge*.26,-.74,.9},
            {-top+edge,0,-.14,.96},{top-edge,0,.09,.98},
            {top-edge*.82,-.001,.23,.77},{top-edge*.74,-.002,.31,1.05},
            {top-edge*.24,edge*.36,.8,1},{top,edge,1,1}}
    else
        rows={{-top,edge,-1,.86},{-top+edge,0,0,.96},{top-edge,0,0,1},{top,edge,1,1}}
    end
    local prev
    local count=4*(n+1)
    local fibre=if soft then 5.6 else 2
    for j,row in rows do
        local ids={}
        for i=0,count do
            local k=i%count
            local side=math.floor(k/(n+1))
            local a=(side+(k%(n+1))/n)*pi/2
            local ca,sa=cos(a),sin(a)
            local X=(if side==0 or side==3 then 1 else -1)*(w/2-r)+(r-row[2])*ca
            local Z=(if side<2 then 1 else -1)*(t/2-r)+(r-row[2])*sa
            local u=if side==0 then 0 elseif side==1 then w-2*r elseif side==2 then w+t-4*r else w*2+t-6*r
            u+=a*r
            if i==count then u=2*w+2*t-8*r+2*pi*r end
            local v=row[1]
            local ny=row[3]
            local taper=sqrt(math.max(0,1-ny*ny))
            local tone=row[4]
            if soft then
                local crease=sin(a*3+x*37+z*9)+.52*cos(a*7+y*16)
                v+=crease*h*.011
                X+=ca*crease*.0024 Z+=sa*crease*.0024
                tone*=1+.019*crease
            end
            local id=dot(d,x+X,y+v,z+Z,ca*taper,ny,sa*taper,(if soft then (u+x)*fibre else (row[1]+y)*2.4),(if soft then (row[1]+y)*fibre else (u+x)/1.13),P.tone(c,tone))
            ids[i+1]=id
            if prev and i>0 then quad(d,prev[i],ids[i],id,prev[i+1]) end
        end
        if j==1 or j==#rows then
            local sign=if j==1 then -1 else 1
            local cap={}
            for i=1,count do
                local k=i-1
                local side=math.floor(k/(n+1))
                local a=(side+k%(n+1)/n)*pi/2
                local X=(if side==0 or side==3 then 1 else -1)*(w/2-r)+(r-edge)*cos(a)
                local Z=(if side<2 then 1 else -1)*(t/2-r)+(r-edge)*sin(a)
                local v=row[1]
                if soft then
                    local crease=sin(a*3+x*37+z*9)+.52*cos(a*7+y*16)
                    v+=crease*h*.011 X+=cos(a)*crease*.0024 Z+=sin(a)*crease*.0024
                end
                local bulge=if soft then .33 else 0
                cap[i]=dot(d,x+X,y+v,z+Z,bulge*X/w,sign,bulge*Z/t,
                    (if soft then (X+x)*5.6 elseif w>=t then (Z+z)/.44 else (X+x)/.44),
                    (if soft then (Z+z)*5.6 elseif w>=t then (X+x)/1.15 else (Z+z)/1.15),P.tone(c,row[4]))
            end
            local centre=dot(d,x,y+sign*(top+(if soft then math.min(.028,h*.13) else 0)),z,0,sign,0,(if soft then x*5.6 elseif w>=t then z/.44 else x/.44),
                (if soft then z*5.6 elseif w>=t then x/1.15 else z/1.15),P.tone(c,if soft then 1.04 else row[4]))
            for i=1,count do
                local k=i%count+1
                if sign==1 then tri(d,centre,cap[k],cap[i]) else tri(d,centre,cap[i],cap[k]) end
            end
        end
        prev=ids
    end
end
return P

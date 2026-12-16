-- Swept lenticular sections. A transverse frame follows the guide, with
-- longitudinal pigment and a second set of weights for soft tip movement.
local C=require("spatial-construction")
local M=require("spatial-material")
local G=require("./assets/hair/scalp")
local L={}
local sin,cos,sqrt,clamp,pi,abs=math.sin,math.cos,math.sqrt,math.clamp,math.pi,math.abs
local function unit(x,y,z)
    local r=1/sqrt(math.max(1e-12,x*x+y*y+z*z))
    return x*r,y*r,z*r
end
local function dye(c)
    return {tonumber(c:sub(2,3),16),tonumber(c:sub(4,5),16),tonumber(c:sub(6,7),16)}
end
function L.new(c,h)
    return {p={},i={},normals={},uv={},c={},joints={},weights={},chart=c,h=h,base=dye(h.base),light=dye(h.light),
        count=0,yieldAt=470}
end
function L.comb()
    return M.prepared_sheet("assets/cooked/comb.vxc",1,"comb.256.1",{"assets/hair/locks.luau"},function()
        local b=buffer.create(256*256*4)
        for j=0,255 do
            local v=j*pi/128
            for i=0,255 do
                local u=i*pi/128+.014*sin(3*v+.6*sin(i*.295))+.008*cos(7*v)
                local a=sin(19*u+.72*cos(5*u))*.41+sin(43*u+sin(v*2)+sin(11*u))*.26+cos(83*u+.82*sin(v*4))*.21
                local g=clamp(math.round(222+30*a+8*sin(9*u+sin(v)) +9*cos(4*u-.25*sin(2*v))),146,255)
                buffer.writeu32(b,(j*256+i)*4,4278190080+g*65793)
            end

        end
        return M.sheet(256,256,b,"linear")
    end)
end
local function byte(x) return clamp(math.round(x),0,255) end
local function vertex(t,x,y,z,nx,ny,nz,u,v,tone,accent,group,w)
    local p=t.p
    local k=#p
    p[k+1],p[k+2],p[k+3]=G.point(t.chart,x,y,z)
    local n=t.normals
    local c=t.chart
    n[k+1],n[k+2],n[k+3]=unit(nx/c.rx,ny,nz/c.rz)
    local a,b=t.base,t.light
    local f=clamp(accent,0,1)
    t.c[#t.c+1]=string.format("#%02X%02X%02X",byte(tone*(a[1]+(b[1]-a[1])*f)),byte(tone*(a[2]+(b[2]-a[2])*f)),byte(tone*(a[3]+(b[3]-a[3])*f)))
    local l=#t.uv
    t.uv[l+1],t.uv[l+2]=u,v
    local j,s=t.joints,t.weights
    local m=#j
    local lower=if group==4 then 7 elseif group==6 then 8 else 1
    local q=if lower>1 then clamp((-y-1.08)/.86,0,1) else 0
    j[m+1],j[m+2],j[m+3],j[m+4]=1,group,lower,0
    s[m+1],s[m+2],s[m+3],s[m+4]=1-w,w*(1-q),w*q,0
    return #t.c
end
local function tri(i,x,y,z)
    local k=#i
    i[k+1],i[k+2],i[k+3]=x,y,z
end
local function ring(t,start,segments)
    local i=t.i
    for a=0,segments-1 do
        local x,y=start+a,start+(a+1)%segments
        tri(i,x-segments,y-segments,x)
        tri(i,y-segments,y,x)
    end
end
local function budget(t)
    if #t.c>t.yieldAt then
        t.yieldAt=#t.c+470
        coroutine.yield()
    end
end
function L.cap(t)
    local c,h=t.chart,t.h
    local top=vertex(t,0,c.cy+c.ry+.031,0,0,1,0,.5,0,.73,.02,1,0)
    local segments=104
    for row=1,20 do
        local u=row/20
        local off=#t.c+1
        for i=0,segments-1 do
            local a=2*pi*i/segments
            local angle=u*G.line(h,a)
            local r=.024+.044*h.volume*(1-u^4)+.007*sin(a*28+4*u)*u
            if row==20 then r=-.019 end
            local q=G.surface(c,a,angle,r)
            vertex(t,q[1],q[2],q[3],q[1]*1.37,q[2]-c.cy,q[3],a*.9,u,.61+.18*u+.053*sin(a*23+u*4),.014,1,0)
        end
        if row==1 then
            for i=0,segments-1 do tri(t.i,top,off+i,off+(i+1)%segments) end
        else
            for i=0,segments-1 do
                local x,y=off+i,off+(i+1)%segments
                tri(t.i,x-segments,x,y-segments) tri(t.i,y-segments,x,y)
            end
        end
        budget(t)
    end
end
-- A guide returns a triple at u in [0,1]. normalHint gives the broad face
-- of the ribbon. Group identifiers are palette channels defined in motion.
function L.sweep(t,name,guide,normalHint,group,width,depth,steps,seed,kind)
    local h=t.h
    local edit=(h.locks or {})[name]
    local area=h.regions and h.regions[name:match("^[^/]+")]
    if area and edit then
        local merged=table.clone(area)
        for k,v in edit do merged[k]=v end
        edit=merged
    else edit=edit or area or {} end
    if edit.hide then return end
    local coil=kind=="coil"
    local braid=kind=="braid"
    local tie=kind=="tie"
    local fine=kind=="wisp"
    local seg=if fine then 5 elseif coil then 7 else 10
    local shift=sin(seed*71)*.116
    local light=if tie then .92 else .035+(sin(seed*47)*.5+.5)^3*.22*h.shine+(edit.highlight or 0)
    local li=.95+shift
    local pts={}
    for i=0,steps do
        local u=i/steps
        local q=guide(u)
        q[1]+=(edit.bend or 0)*sin(pi*u)+(edit.shift or 0)*u
        q[2]+=(edit.lift or 0)*sin(pi*u)
        if i>0 then q[2]+=(q[2]-pts[0][2])*((edit.length or 1)-1) end
        q[3]+=(edit.depth or 0)*u
        pts[i]=q
    end
    local wx,wy,wz
    for i=0,steps do
        local u=i/steps
        local q=pts[i]
        local a,b=pts[math.max(0,i-1)],pts[math.min(steps,i+1)]
        local dx,dy,dz=unit(b[1]-a[1],b[2]-a[2],b[3]-a[3])
        local hx,hy,hz=normalHint[1],normalHint[2],normalHint[3]
        if group==1 then hx,hy,hz=q[1]*1.49,q[2]-.2,q[3] end
        local ax,ay,az=unit(hy*dz-hz*dy,hz*dx-hx*dz,hx*dy-hy*dx)
        if wx then
            if ax*wx+ay*wy+az*wz<0 then ax,ay,az=-ax,-ay,-az end
            local pull=if group==1 then .71 else .26
            local dot=dx*wx+dy*wy+dz*wz
            ax,ay,az=unit(wx-dot*dx+pull*ax,wy-dot*dy+pull*ay,wz-dot*dz+pull*az)
        end
        wx,wy,wz=ax,ay,az
        local bx,by,bz=unit(dy*wz-dz*wy,dz*wx-dx*wz,dx*wy-dy*wx)
        local radius=(.39+.61*math.min(1,u*5))*(1-.34*u^3)*math.max(.024,1-u^3)^(.23+.66*h.taper)
        if coil then radius=(.6+.4*sin(pi*u))*(1-.9*u^6) end
        if braid or tie then radius=if tie then 1 else 1-.27*u end
        local wide=width*radius*(edit.width or 1)
        local tall=depth*radius
        local weight=if group==1 or tie then 0 else (u*u*(3-2*u))
        if group==4 or group==6 then weight=math.max(weight,clamp(-q[2]/1.18,0,1)) end
        local base=(.71+.31*math.min(1,u*4.3)+.075*u)*li
        if braid or tie then base=1.1 end
        local offset=#t.c+1
        for j=0,seg-1 do
            local phi=j*2*pi/seg
            local r,s=cos(phi),sin(phi)
            local rib=1+.023*sin(3*phi+seed+5*u)
            local x=q[1]+wide*r*wx+tall*s*bx*rib
            local y=q[2]+wide*r*wy+tall*s*by*rib
            local z=q[3]+wide*r*wz+tall*s*bz*rib
            local depthRatio=depth/width+.052
            local nx,ny,nz=wx*r*depthRatio+bx*s,wy*r*depthRatio+by*s,wz*r*depthRatio+bz*s
            local band=math.max(0,sin(4*phi+.52*sin(5*u+seed)+seed))^4
            local col=base*(.76+.27*abs(s)+.072*band)
            local streak=light+h.shine*(.12*band+.13*math.exp(-((u-.41-.065*r)/.09)^2))+.67*h.ombre*u^2
            vertex(t,x,y,z,nx,ny,nz,.29*r+.5+shift,u*.53+shift,col,streak,group,weight)
        end
        if i>0 then ring(t,offset,seg) end
        budget(t)
    end
    t.count+=1
end
function L.finish(t,comb,inspect)
    local mesh=C.mesh({p=t.p,i=t.i,c=t.c,normals=t.normals,uv=t.uv,joints=t.joints,weights=t.weights})
    local report
    if inspect then
        coroutine.yield()
        report=C.inspect(mesh)
        assert(report.ok and report.verified,vxl.json_encode(report.issues[1] or {}))
    end
    return {mesh=mesh,material=M.bind(mesh,comb),count=t.count,triangles=#t.i/3,bytes=if report then report.retained_bytes else 0}
end
return L

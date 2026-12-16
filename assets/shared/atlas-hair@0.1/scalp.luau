-- Register one head from the real rest coordinates. Above-eye and posterior
-- observations constrain an ellipsoidal chart. Preserve the unmodified face.
local G={}
local pi,sin,cos,sqrt,atan,clamp=math.pi,math.sin,math.cos,math.sqrt,math.atan2,math.clamp
local W,D=56,24
local function addr(i,j) return 1+i%W+W*clamp(j,0,D) end
local function coord(c,x,y,z)
    return x*c.rx*c.s,c.eye+y*c.s,c.z+z*c.rz*c.s
end
G.point=coord
local function lerp(a,b,t) return a+(b-a)*t end
function G.radius(c,phi,theta)
    local u,v=phi*W/(2*pi),clamp(theta*D/2.65,0,D)
    local x,y=math.floor(u),math.floor(v)
    local f=c.grid
    return lerp(lerp(f[addr(x,y)],f[addr(x+1,y)],u-x),lerp(f[addr(x,y+1)],f[addr(x+1,y+1)],u-x),v-y)
end
function G.fit(a)
    local p=a.mesh:geometry()
    local e=a.bind.eyeL
    local s=a.scale*a.map.head
    local top,rx,front,back=0,0,0,0
    local h={}
    local frontChest,backChest=-100,100
    for k=3,#p,3 do
        local x,y,z=p[k-2],(p[k-1]-e[2])/s,p[k]
        if y>-.61 then
            h[#h+1]={x/s,y,z}
            top=math.max(y,top)
            if y>.16 and y<.53 then
                rx=math.max(rx,math.abs(x/s)) front=math.max(front,z) back=math.min(back,z)
            end
        elseif y<-1.5 and y>-3.9 and math.abs(x)<s*1.36 then
            frontChest=math.max(frontChest,z) backChest=math.min(backChest,z)
        end
    end
    local z0=(front+back)*.5
    local c={s=s,rx=rx/.7,rz=(front-back)/(1.84*s),eye=e[2],z=z0,cy=.195,ry=top-.195,
        low=backChest,high=frontChest,grid={}}
    assert(c.rx>.5 and c.rz>.5 and c.ry>.48)
    local fit,wt={},{}
    local checks={}
    for i,q in h do
        local x,y,z=q[1]/rx,(q[2]-c.cy)/c.ry,(q[3]-z0)/(.5*(front-back))
        local r=sqrt(x*x+y*y+z*z)
        if r>.73 and r<1.32 and (q[2]>.086 or (z<-.34 and q[2]>-.55) or (z>.33 and q[2]>-.07)) then
            local angle,theta=atan(x,z),math.acos(clamp(y/r,-1,1))
            local u,v=angle*W/(2*pi),theta*D/2.65
            local iu,iv=math.floor(u+.5),math.floor(v+.5)
            for dx=-1,1 do for dy=-1,1 do
                local j=addr(iu+dx,iv+dy)
                local d=(iu+dx-u)^2+(iv+dy-v)^2
                local w=1/(.02+d*d)
                fit[j]=(fit[j] or 0)+w*r wt[j]=(wt[j] or 0)+w
            end end
            if theta < 1.0 or (theta<1.55 and z<.27 and q[2]>.14) then checks[#checks+1]={angle,theta,r} end
        end
        if i%1000==0 then coroutine.yield() end
    end
    for i=1,W*(D+1) do c.grid[i]=if wt[i] then fit[i]/wt[i] else 1 end
    for pass=1,5 do
        local b=c.grid
        local g={}
        for row=0,D do for col=0,W-1 do
            local j=addr(col,row)
            local f=(b[addr(col-1,row)]+b[addr(col+1,row)]+b[addr(col,row-1)]+b[addr(col,row+1)])*.25
            g[j]=lerp(b[j],f,if wt[j] then .107 else .95)
        end end
        c.grid=g
    end
    local sum,mx=0,0
    for _,q in checks do
        local phi,theta=q[1],q[2]
        local step=math.sqrt((rx*sin(theta)*sin(phi))^2+(c.ry*cos(theta))^2+(.92*c.rz*sin(theta)*cos(phi))^2)
        local err=math.abs(G.radius(c,phi,theta)-q[3])*s*step*10
        sum+=err mx=math.max(mx,err)
    end
    c.fit={samples=#checks,mean=sum/#checks,max=mx}
    return c
end
function G.surface(c,a,t,raise)
    local f=G.radius(c,a,t)+raise
    return {.7*f*sin(t)*sin(a),c.cy+c.ry*f*cos(t),.92*f*sin(t)*cos(a)}
end
function G.line(h,a)
    local x=math.abs((a+pi)%(2*pi)-pi)
    local p=h.peak*.13*math.exp(-((x-.06)/.22)^2)
    return 1.04+h.hairline+p+.47*math.min(1,x/1.25)^2
        +.76*clamp((x-1.64)/.8,0,1)+.14*math.exp(-((x-1.1)/.15)^2)+.014*sin(13*a+1)
end
return G

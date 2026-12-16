-- Local damped modes around the sampled head. Input and output in cm.
local A=require("articulation")
local R={}
local sin,cos,clamp=math.sin,math.cos,math.clamp
function R.new() return {x=0,z=0,v=0,w=0,t=0,lag=0} end
function R.sample(s,c,h,f,dt,wind)
    local head=f.head
    local center=A.point(head,0,c.eye,c.z)
    local dx,dy,turn=0,0,0
    if dt>0 and s.last then
        dx=clamp((center[1]-s.last[1])/(dt*c.s),-3,3)
        dy=clamp((center[2]-s.last[2])/(dt*c.s),-3,3)
        turn=clamp((head[9]-s.yaw)/dt,-3,3)
    end
    s.yaw=head[9] s.last=center
    local flex=clamp((h.length/2.9)^1.28,.065,1.45)*(1.26-.93*h.stiff)
    local speed=(15+6*h.stiff)/(1+.74*h.weight+.23*h.length)
    local damp=.36+.57*h.damping
    local t=s.t+dt
    s.t=t
    local gust=wind*(.57+.31*sin(2.42*t)+.14*sin(4.29*t+.7)+.13*sin(8.31*t))
    local force=flex*(.59*gust-.083*dx+.17*turn)
    local push=flex*(-.074*wind*(1+sin(3*t))-.07*dy)
    s.v+=dt*((force-s.x)*speed*speed-2*damp*speed*s.v)
    s.w+=dt*((push-s.z)*speed*speed-2*damp*speed*s.w)
    s.x=clamp(s.x+dt*s.v,-.57,.57)
    s.z=clamp(s.z+dt*s.w,-.21,.12)
    s.lag+=(s.x-s.lag)*math.min(1,dt*6.7)
    local sway=s.x
    local tip=.6*sway+.76*s.lag
    local function offset(x,y,z)
        return A.compose(head,A.zyx(x*c.s,y*c.s,z*c.s))
    end
    local function temple(sign)
        local shift=clamp(sway*.49,-.13,.13)
        return offset(sign*math.max(-.017,sign*shift)+.01*wind*sin(t*6+sign),.29*shift*shift,math.max(.32*s.z,-.018))
    end
    -- Pin the lowest portion behind the actual back envelope. Only the
    -- shoulder-level channel is biased, leaving the tie and crown fixed.
    local chestInv=A.inverse(f.chest)
    local function lower(gain)
        local x=tip*gain
        local m=offset(x,x*x*.48,s.z)
        local localPose=A.compose(chestInv,m)
        local nearest=-math.huge
        for _,a in {-1,1} do
            local v=A.point(localPose,a*c.s*.83,c.eye-2.23*c.s,c.low-1.32)
            nearest=math.max(nearest,v[3])
        end
        local dz=clamp(nearest-c.low+.88,0,.8*c.s)
        local correction=A.vector(f.chest,0,0,-dz)
        for i=1,3 do m[12+i]+=correction[i] end
        return m
    end
    return {head,temple(1),temple(-1),offset(sway*.41,0,math.min(.011,s.z*.5)),
        offset(.043*sway,0,.014*math.abs(sway)),offset(.53*sway,.12*sway*sway,s.z*.5),lower(.87),lower(1.12)}
end
return R

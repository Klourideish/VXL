-- Composable style controls. Input coordinates are decimetres in the
-- morphed bind frame. The same maps act on helpers and surface samples.
local M={}
local abs,clamp,exp=math.abs,math.clamp,math.exp
local function ramp(u)
    local v=clamp(u,0,1)
    return v*v*(3-2*v)
end
M.controls={"headSize","eyeSize","eyeTilt","opening","eyeShape","socketDepth","iris","pupil",
    "lipBalance","mouthSlant","browOffset","definition","coverage","pecs","lowerFace"}
-- Two-sided morph fields only extrapolate where their endpoints admit it.
-- Keep macro interpolation inside its tensor, even in the artistic range.
M.wide={headSize=1,eyeSize=1,eyeTilt=1,opening=1,iris=1,lowerFace=1,
    neckLength=.68,torsoLength=.76,neck=.72,shoulders=1.28,waist=.88,hips=.82,legs=.7,arms=.73,
    hands=.94,feet=.94,faceWidth=.48,faceLength=.44,jaw=.53,eyeSpacing=.44,bridge=.45,
    muscle=1,deltoids=.5,upperArms=.54,forearms=.58,quads=.54,calves=.48,pecs=.55,lats=.5}
function M.limit(key)
    if key=="height" then return 148,202 end
    local m=if M.wide[key] then 2 else 1
    return -m,m
end
function M.response(key,v)
    if abs(v)<=1 then return v end
    local x=abs(v)-1
    return math.sign(v)*(1+M.wide[key]*x*(1.15-.15*x))
end
function M.composition(d)
    -- Coverage alters the adipose cell and attenuates detail at the same time.
    local v=table.clone(d)
    v.fat=clamp(d.fat+d.coverage*(.13-.11*abs(d.fat)),-1,1)
    v.muscle=clamp(d.muscle,-1,1)
    local bulk=d.muscle-v.muscle
    for _,key in {"deltoids","upperArms","forearms","pecs","lats","quads","calves","abs"} do
        local strength=if key=="abs" then .32 elseif key=="calves" then .36 else .72
        local amount=d[key]+bulk*strength*(1-.31*abs(d[key]))
        if amount < -1 and M.wide[key] then amount=-1+.39*(amount+1) end
        v[key]=clamp(amount,M.limit(key))
    end
    -- Stacked medial arm and lat targets need skeletal room. Widen the
    -- shoulder girdle before fitting the upper arm and preserve neck width.
    local crowded=math.max(0,.38*d.upperArms+.39*d.lats+.23*d.deltoids+.34*(d.muscle-1)-.34*d.shoulders-.53)
    local girth=math.max(0,.76*d.chest+.41*d.lats-.24-.23*d.shoulders)
    v.shoulders=math.min(2,d.shoulders+.44*crowded+.48*girth)
    v.chest*=1-.24*math.min(1,girth)
    v.lats*=1-.19*math.min(crowded,1)
    v.definition=clamp(d.definition-.42*d.coverage,-1,1)*(1-.56*math.max(0,v.fat))
    return v
end
function M.frame(d,centres)
    local eye=centres.eyeL
    local skull=centres.head
    local g=exp(.181*d.headSize)
    local zoom=exp(.234*d.eyeSize)
    local open=exp(.247*d.opening)
    local depth=-.039*d.socketDepth
    local tilt=.124*d.eyeTilt
    -- Scale the head about the upper cervical junction. Use a broad blend
    -- through the nape but carry all of the lower face and the inner walls.
    local shrink=math.min(0,d.hands+1)*.176
    local pivotY=skull[2]-.51
    local pivotZ=skull[3]-.28
    local function skullMap(x,y,z)
        local w=ramp((y-pivotY+.83)/1.05+.45*ramp((z-pivotZ-.19)/.47))
        local amount=(g-1)*w
        return x*(1+amount),y+(y-pivotY)*amount,z+(z-pivotZ)*amount
    end
    local function eyelid(x,y,z)
        local s=if x<0 then -1 else 1
        local e=if s>0 then eye else centres.eyeR
        local u,v=x-s*abs(e[1]),y-(e[2]-.022)
        local ax=abs(u)
        local bias=d.browOffset*s*.033
        local gate=ramp((z-e[3]+.25)/.29)*ramp(abs(x)/.169)*ramp((.55+v-.022)/.305)*ramp((.55-v+.022)/.298)
        -- Smooth radial contraction avoids a hard inset at the canthi. A
        -- separate shear carries the tilted closure line through both rims.
        local r=(u/.218)^2+(v/.176)^2
        local fall=gate/(1+.23*r*r)
        
        local almond=1+d.eyeShape*(.24- .48*clamp((ax/.152)^2,0,1))
        local medial=clamp(-s*u/abs(e[1]),0,1)^2
        -- Map nasal half to a bounded interval with fixed midline.
        local nasal=(1-medial)/(1+math.max(0,zoom-1)*medial)
        local xx=x+u*(zoom-1)*fall*nasal
        local tall=(zoom*open*almond-1)
        -- Roll off vertical enlargement away from the lid margins.
        local yy=y+v*math.min(1.42,tall)*gate*exp(-.86*(v/.176)^2)/(1+.55*(u/.218)^2)
        yy+=tilt*(xx-e[1])*s*fall+bias*gate*ramp((v-.055)/.105)*ramp((.40-v)/.174)*ramp((.35-ax)/.16)
        -- Restore soft infraorbital volume when large apertures displace the lid.
        local stretch=math.max(0,zoom*open-1)
        local support=exp(-((v+.151)/.16)^2-(u/.246)^2)*gate
        local zz=z+depth*gate/(1+.09*r*r)+.013*stretch*support
        local line=e[2]-.022+tilt*(xx-e[1])*s*fall
        return xx,yy,zz,line
    end
    local function face(x,y,z)
        local plane=eye[2]-.68
        local mask=ramp((z-eye[3]+.34)/.42)*ramp((.59-abs(x))/.31)
        -- Translate the nasal wall as a unit for negative artistic
        -- projection. Extrapolating a thin source wall can invert the nares.
        if d.bridge<-.73 then
            z+=.059*(d.bridge+.73)*ramp((z-eye[3]+.02)/.26)*ramp((.24-abs(x))/.14)
                *ramp((y-plane-.085)/.19)*ramp((eye[2]+.058-y)/.23)
        end
        local offset=y-plane
        -- Centre the mouth shear on the oral fissure, including the wet lip.
        local f=mask*ramp((.27-abs(offset))/.135)
        y+=f*(.091*d.mouthSlant*x+.024*d.lipBalance*ramp((.12-abs(offset))/.108))
        local below=ramp((eye[2]-.10-y)/.35)*ramp((y-pivotY+.80)/.79)
        local scale=exp(.116*d.lowerFace)
        y+=(y-eye[2]+.12)*(scale-1)*below
        -- Additional mandibular taper is a graded width response, never
        -- an offset to isolated chin vertices.
        x*=math.exp((if d.jaw<0 then .142 else .042)*d.jaw*ramp((eye[2]-.21-y)/.69)*ramp((y-pivotY+.57)/.72)*ramp((z-pivotZ+.06)/.85))
        return x,y,z
    end
    local function project(x,y,z)
        if y<pivotY-.84 then
            -- Beyond the authored reduction, contract in wrist space. All
            -- finger pivots and phalanges share this map with the skin.
            if shrink<0 and abs(x)>2.2 then
                local wrist=if x>0 then centres.handL else centres.handR
                local dx,dy,dz=x-wrist[1],y-wrist[2],z-wrist[3]
                local gain=shrink*ramp((math.sign(x)*dx-dy+dz+.83)/1.31)*ramp((abs(x)-2.2)/.75)
                return x+gain*dx,y+gain*dy,z+gain*dz,0
            end
            return x,y,z,0
        end
        local delta=0
        if y>eye[2]-.55 and y<eye[2]+.55 and z>eye[3]-.25 then
            local axis
            x,y,z,axis=eyelid(x,y,z)
            delta=(axis-y)*g
        end
        x,y,z=face(x,y,z)
        x,y,z=skullMap(x,y,z)
        return x,y,z,delta
    end
    -- Keep the corneal pole behind the lid surface as diameter increases.
    -- The eye centre moves posteriorly. Avoid scaling through the brow.
    local radius=.15*(1+.93*(zoom-1)+.14*(open-1))
    local function joint(key,x,y,z)
        if key=="eyeL" or key=="eyeR" then
            return skullMap(x,y-.009,z+depth+.150-radius)
        end
        return project(x,y,z)
    end
    return {point=project,joint=joint,head=g,radius=radius*g,eyeZoom=zoom,open=open}
end
-- A local smoothing stencil across the lower orbit and side of the nose.
-- Only the transition moves. Do not diffuse any colour or skin attributes
-- across a fold, and never smooth the movable lid margins or the oral wall.
function M.neighbours(m)
    local ring,patch={},{}
    for i=1,#m.c do
        local j=3*i
        local x,y,z=abs(m.p[j-2]),m.p[j-1],m.p[j]
        if y>6.92 and y<7.62 and z>1.055 then
            local inner=ramp((x-.028)/.137)
            local mid=ramp((.686-x)/.19)*ramp((z-1.055)/.19)
            local lower=ramp((7.28-y)/.086)*ramp((y-6.92)/.124)
            local outer=ramp((x-.443)/.097)*ramp((7.59-y)/.15)*ramp((y-6.97)/.19)
            local w=mid*inner*math.max(lower,outer)
            if w>.002 then
                local row={j,.57*w}
                ring[i]=row
                table.insert(patch,row)
            end
        end
        if i%3600==0 then coroutine.yield() end
    end
    for i=1,#m.i,3 do
        local a,b,c=m.i[i],m.i[i+1],m.i[i+2]
        if ring[a] then table.insert(ring[a],3*b) end
        if ring[b] then table.insert(ring[b],3*c) end
        if ring[c] then table.insert(ring[c],3*a) end
        if i%18000==1 then coroutine.yield() end
    end
    return patch
end
function M.fair(d,p,patch,blink,gain)
    local t=clamp(.41*d.eyeSize+.32*d.opening,0,1)
    if t<=0 then return end
    local nextP={}
    for step=1,math.ceil(16*t) do
        for _,row in patch do
            local x,y,z=0,0,0
            for k=3,#row do
                local j=row[k]
                x+=p[j-2] y+=p[j-1] z+=p[j]
            end
            local j,u,n=row[1],row[2]*math.min(1,16*t-step+1),#row-2
            nextP[j-2]=p[j-2]+(x/n-p[j-2])*u
            nextP[j-1]=p[j-1]+(y/n-p[j-1])*u
            nextP[j]=p[j]+(z/n-p[j])*u
        end
        for _,row in patch do
            local j=row[1]
            -- Refit closure to the relaxed lower orbit on every pass.
            blink[j-1]+=(p[j-1]-nextP[j-1])*gain[j-1]
            p[j-2],p[j-1],p[j]=nextP[j-2],nextP[j-1],nextP[j]
        end
        coroutine.yield()
    end
end
return M

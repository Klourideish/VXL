-- Character & Hair adapter of atlas-light@0.1. Woven bands and skin accents.
-- Colour and normal attributes on the unmodified ATLAS 0.2 triangles.
-- Regions use common cage correspondence, independent of the active recipe.
local C=require("spatial-construction")
local P={}
local abs,exp,min,max,clamp,sin,cos=math.abs,math.exp,math.min,math.max,math.clamp,math.sin,math.cos
local function rgb(r,g,b)
    return string.format("#%02X%02X%02X",clamp(math.round(r),0,255),clamp(math.round(g),0,255),clamp(math.round(b),0,255))
end
local function smooth(t)
    local a=clamp(t,0,1)
    return a*a*(3-2*a)
end
local function unit(x,y,z)
    local f=1/math.sqrt(max(1e-29,x*x+y*y+z*z))
    return x*f,y*f,z*f
end
function P.normals(t)
    local p,ii=t.p,t.i
    local n=table.create(#p,0)
    for i=1,#ii,3 do
        if i%9600==1 then coroutine.yield() end
        local a,b,c=ii[i]*3,ii[i+1]*3,ii[i+2]*3
        local x,y,z=p[b-2]-p[a-2],p[b-1]-p[a-1],p[b]-p[a]
        local u,v,w=p[c-2]-p[a-2],p[c-1]-p[a-1],p[c]-p[a]
        local nx,ny,nz=y*w-z*v,z*u-x*w,x*v-y*u
        for j=i,i+2 do
            local k=ii[j]*3
            n[k-2]+=nx n[k-1]+=ny n[k]+=nz
        end
    end
    for i=3,#n,3 do
        n[i-2],n[i-1],n[i]=unit(n[i-2],n[i-1],n[i])
        if i%24000==0 then coroutine.yield() end
    end
    return n
end
-- The original pigment ramp encodes lip and brow membership on the mesh.
local ramp={}
for channel,finish in {{179,134,119},{119,98,83}} do
    for i=1,9 do
        local function f(a,b) return a+(b-a)*i/9 end
        ramp[rgb(f(219,finish[1]),f(203,finish[2]),f(183,finish[3]))]={channel,i/9}
    end
end
local palettes={
    {{214,154,125},{155,65,63},{60,37,38},{31,68,78},{24,48,61}},
    {{244,185,151},{211,76,88},{83,48,56},{61,121,134},{42,77,98}},
    {{255,217,183},{221,104,112},{54,37,66},{44,60,98},{30,36,62}},
    {{241,167,112},{174,56,48},{61,30,50},{39,101,105},{36,56,82}},
}
local function decode(value)
    return {tonumber(value:sub(2,3),16),tonumber(value:sub(4,5),16),tonumber(value:sub(6,7),16)}
end
function P.surface(t,canonical,n,style,look)
    local coat={}
    for i,v in look.cloth do coat[i]=decode(v) end
    local pal=palettes[style]
    local normals,uv,c=table.create(#t.p),table.create(#t.c*2),table.create(#t.c)
    local soft,cel,ink=style==2,style==3,style==4
    local mixN=({.08,.45,.84,.25})[style]
    for i,base in t.c do
        if i%920==0 then coroutine.yield() end
        local k=i*3
        local x,y,z=canonical[k-2],canonical[k-1],canonical[k]
        local X=abs(x)
        local nx,ny,nz=n[k-2],n[k-1],n[k]
        local cloth=base=="#537476" or base=="#45666B"
        local pigment=if cloth then pal[if base=="#537476" then 4 else 5] else pal[1]
        local r,g,b=pigment[1],pigment[2],pigment[3]
        local function paint(col,amount)
            local a=clamp(amount,0,1)
            r+=(col[1]-r)*a g+=(col[2]-g)*a b+=(col[3]-b)*a
        end
        local function pool(a,h,rx,ry)
            return exp(-((X-a)/rx)^2-((y-h)/ry)^2)
        end
        if cloth then
            local trim=smooth((y-4.34)/1.1)*smooth((1.8-X)/.7)
            paint(if ink then {70,151,146} else {96,132,151},.28*trim)
        else
            local warm=if soft then {255,118,120} elseif cel then {255,138,131} else {222,88,73}
            -- Carry the submental tone through the neck without a material edge.
            paint({116,60,58},smooth((y-5.41)/.85)*smooth((z+.18)/.61)*.24*smooth((6.43-y)/.52))
            if y>6.06 then
                local gate=smooth((z-.80)/.39)
                local cheek=pool(.438,7.08,.214,.135)
                local nose=pool(0,6.993,.124,.124)
                local hollow=pool(.32,7.391,.199,.112)
                local lower=pool(.308,7.245,.192,.055)
                local ear=pool(.745,7.072,.13,.29)*smooth((.73-z)/.24)
                local warmth=(cheek*(if soft or cel then .46 else .31)+nose*.29)*gate+ear*.6
                paint(warm,warmth)
                paint({137,72,91},gate*(hollow*.43+lower*.19)*(if cel then .42 else 1))
                paint({252,219,176},gate*(.24*pool(.38,7.152,.17,.051)+.22*pool(.012,7.218,.056,.2)))
                -- Shadow inside the nares and pressure below the lower lip.
                paint({79,36,45},gate*(.31*pool(.09,6.925,.044,.028)+.17*pool(0,6.546,.155,.043)))
                local tag=ramp[base]
                if tag and tag[1]==1 then
                    paint(pal[2],tag[2]*(if cel then .62 else 1.03)*smooth((.261-X)/.095))
                elseif tag then
                    paint(pal[3],tag[2]*(if cel then 1.12 else .97))
                elseif base=="#402D2A" or base=="#725447" then
                    paint({68,30,41},.93-.51*smooth((X-.152)/.072))
                elseif base=="#805F51" then paint(pal[3],if cel or ink then 1 else .76) end
                -- Feather the upper lash and sculpt the brow tail. These
                -- marks travel with the lid and brow lanes during motion.
                local u=(X-.305)/.167
                local arc=7.385-.044*u*u+.007*u
                local lash=exp(-((y-arc)/(if cel then .019 else .010))^2)*smooth((1.17-abs(u))/.32)
                paint(pal[3],lash*smooth((z-1.19)/.078)*(if cel or ink then 1.7 else .83))
                local brow=7.515+.065*exp(-((X-.375)/.179)^2)-.031*exp(-((X-.55)/.082)^2)
                paint(pal[3],gate*exp(-((y-brow)/.029)^2)*smooth((.237-abs(X-.327))/.092)*.79)
                -- Broader orbital and cheek planes for illustration. Preserve
                -- original directions at the lips, ears and nostrils.
                local keep=.69*pool(.025,6.982,.165,.145)+.63*pool(.03,6.674,.276,.12)
                local m=mixN*gate*smooth((y-6.19)/.32)*smooth((.78-X)/.21)*(1-keep)
                local dx,dy,dz=unit(x*(if cel then 1.42 else 1.18),(y-7.27)*.82,z-.43)
                nx,ny,nz=unit(nx*(1-m)+dx*m,ny*(1-m)+dy*m,nz*(1-m)+dz*m)
                if ink then
                    -- Dry gouache strokes in warm light and a petrol underpainting.
                    local cut=pool(.48,6.91,.18,.26)*gate
                    paint({107,53,85},cut*.29+.28*lower*gate)
                    local edge=smooth((X-.49)/.24)
                    local stroke=sin(y*32+x*20+sin(x*29)+z*24)
                    paint({36,90,106},(.46+.11*stroke)*edge)
                    local stripe=pool(.40,7.078,.198,.072)*gate
                    paint({255,96,52},stripe*.43)
                    local plane=.20*smooth((stroke+.67)/1.3)
                    nx,ny,nz=unit(nx+plane*(math.round(nx*4)/4-nx),ny+plane*(math.round(ny*4)/4-ny),nz)
                    paint({255,206,105},.41*pool(.451,7.153,.121,.079)*gate)
                end
            else
                local flush=exp(-((y-3.3)/.51)^2)+exp(-((y+3.43)/.5)^2)
                paint(warm,.16*flush)
            end
        end
        if cloth then
            local shirt=base=="#537476"
            local id=look.pattern
            local q=coat[if shirt then 1 else 2]
            r,g,b=q[1],q[2],q[3]
            local a=if id==1 then y+.69*X elseif id==2 then y-.53*x elseif id==3 then y+.3*cos(x*4) elseif id==4 then y-.47*X elseif id==5 then y+.82*X else y-.17*cos(x*7)
            if shirt then
                local band=({5.39,4.86,5.13,4.4,5.57,5.15})[id]
                local seam=a-band
                paint(coat[3],smooth((seam+.27)/.26)*.82)
                paint(coat[4],.9*exp(-((seam+.26)/.105)^2))
                paint(coat[4],.9*exp(-((seam+.48)/.048)^2))
                paint(coat[2],smooth((y-5.31)/.24))
                if id==3 or id==5 then paint(coat[4],smooth((.11-X)/.073)*.75) end
                if id==6 then paint(coat[3],.28*(.5+.5*cos(x*24))) end
                if X>1 then paint(coat[2],smooth((X-1.53)/.2)*.63) end
                paint(coat[3],smooth((2.75-y)/.27))
            else
                paint(coat[3],smooth((y-2.12)/.34))
                paint(coat[4],.7*exp(-((y-2.36)/.088)^2))
                paint(coat[1],smooth((X-1.28)/.14)*.74)
            end
        else
            local wash=look.skin
            local k=.5+.5*sin(129*x+751*y+264*z)
            local dust=exp(-((X-.32)/.286)^2-((y-7.124)/.086)^2)*smooth((z-.84)/.19)
            local shadow=smooth((y-7.59)/.36)*smooth((z-.48)/.42)
            local v=1-.19*shadow-dust*look.freckles*smooth((k-.968)/.03)*.14
            r*=wash[1]*v g*=wash[2]*v b*=wash[3]*v
        end
        c[i]=rgb(r,g,b)
        normals[k-2],normals[k-1],normals[k]=nx,ny,nz
        if soft then
            local shirt=base=="#537476"
            if shirt then
                c[i]="#FFFFFF"
                uv[2*i-1]=clamp(.5+x/5.4,.03,.97)
                uv[2*i]=clamp((6.28-y)/5.4,.025,.97)
            else
                uv[2*i-1]=clamp(.5+x/5.4,.004,.996)
                uv[2*i]=if y>4.8 and X<1.5 then .003 else .997
                if X>=1.5 and y>2.3 then
                    uv[2*i-1]=if x<0 then .002 else .998
                    uv[2*i]=clamp((6.28-y)/5.4,.003,.997)
                end
            end
        elseif cel or style==1 then
            -- Local projection for the mobile shadow ramp. Border = neutral.
            local v=clamp((8.54-y)/2.48,0,1)
            uv[2*i-1]=clamp(.5+.51*x,.002,.998)
            local gate=smooth((z-.43)/.51)*smooth((y-6.12)/.36)
            if style==1 then
                -- Continue below the face at a constant chart scale.
                -- Avoid projecting one last row into the neck.
                uv[2*i]=.961-.043*math.sin((6.35-y)*9)
                if y>=6.35 and z>.54 then uv[2*i]=(8.54-y)/2.48 end
                if y<6.07 then uv[2*i-1]=(x+.58*z)*.62+.5 end
            else uv[2*i]=v*gate+.998*(1-gate) end
        else
            local size=if ink then 2.65 else 1.23
            uv[2*i-1]=(x+.38*z)/size+.5
            uv[2*i]=(8.38-y+.23*z)/size
        end
    end
    return C.mesh({p=t.p,i=t.i,c=c,normals=normals,uv=uv,joints=t.j,weights=t.w,correction=t.b})
end
-- Rebind exactly the two original globes, including retraction, but
-- replace the painted vertex rings with texture coordinates.
function P.globe(actor)
    local p,ix=actor.eyes:geometry()
    assert(#p==1324*3 and #ix==2640*3)
    local uv,j,w,b,c={},{},{},{},{}
    for i=1,1324 do
        local key=if i<=662 then "eyeL" else "eyeR"
        local e=actor.bind[key]
        local k=i*3
        local dx,dy,dz=p[k-2]-e[1],p[k-1]-e[2],p[k]-e[3]
        local idx=(i-1)%662
        local ring=if idx==0 then 0 elseif idx==661 then 16 else math.floor((idx-1)/44)+1
        -- Geometric rings already encode the author's iris and pupil sizes.
        local rr=({0,.137,.157,.299,.345,.37,.391,.454,.54,.669,.814,1,1.16,1.2,1.2,1.2,0})[ring+1]
        local l=math.sqrt(dx*dx+dy*dy)
        local scale=if l<1e-6 then 0 else rr*.5/l
        uv[i*2-1],uv[i*2]=.5+dx*scale,.5-dy*scale
        c[i]="#FFFFFF"
        b[k-2],b[k-1],b[k]=0,.93*(-.013*actor.scale*actor.map.head-dy),-.38*actor.map.radius*actor.scale
        for h=0,3 do
            j[4*i-h]=if h==3 then actor.slot[key] else 0
            w[4*i-h]=if h==3 then 1 else 0
        end
    end
    return C.mesh({p=p,i=ix,c=c,uv=uv,joints=j,weights=w,correction=b,smooth=true})
end
return P

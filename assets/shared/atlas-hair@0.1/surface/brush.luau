-- Character & Hair adapter of atlas-light@0.1. Editable iris swatch.
-- Procedural pigments in material space. No images are loaded.
local M=require("spatial-material")
local B={}
local sin,cos,abs,exp,sqrt,clamp=math.sin,math.cos,math.abs,math.exp,math.sqrt,math.clamp
local function smooth(t)
    local x=clamp(t,0,1)
    return x*x*(3-2*x)
end
local function byte(v) return clamp(math.round(v),0,255) end
local function pixel(buf,k,r,g,b)
    buffer.writeu32(buf,k,4278190080+byte(r)+byte(g)*256+byte(b)*65536)
end
local function spot(x,y,u,v,w,h)
    return exp(-((x-u)/w)^2-((y-v)/h)^2)
end
function B.iris(style,palette)
    local size=160
    local pixels=buffer.create(size*size*4)
    local pal=palette or ({{72,112,99},{72,158,159},{95,94,213},{69,161,152}})[style]
    for j=0,size-1 do
        for i=0,size-1 do
            local x,y=(2*i+1-size)/size,(2*j+1-size)/size
            local d=sqrt(x*x+y*y)
            local a=math.atan2(y,x)
            local r,g,b=237,224,216
            local function tint(red,green,blue,k)
                r+=(red-r)*k g+=(green-g)*k b+=(blue-b)*k
            end
            local f=clamp(.98+.29*y-.32*x*x,.46,1)
            r*=f g*=f b*=f
            if d<.4 then
                local t=clamp((d-.139)/.23,0,1)
                local fiber=.15*sin(87*a+4*sin(13*a)+6*t)+.15*cos(51*a-13*t)+.12*sin(140*a+8*t)
                local shade=clamp(.71+y*1.52,.17,1.32)
                if style==1 then
                    shade+=fiber+.125*sin(17*a+2*t)+.1*sin(96*d+cos(14*a))
                elseif style==3 then
                    shade=if y<-.046 then .29 elseif y<.114 then .79 else 1.14
                    shade+=.13*fiber
                elseif style==4 then shade=math.floor((shade+fiber*.76)*6)/6 end
                local am=exp(-((d-.184)/.062)^2)*(if style==1 then 1 else .32)
                local edge=smooth((.377-d)/.067)*smooth((d-.132)/.033)
                local ir,ig,ib=pal[1]*shade+61*am,pal[2]*shade+38*am,pal[3]*shade
                local dark=if style==3 then 36 else 15
                local u=smooth((.395-d)/.018)
                tint(dark+(ir-dark)*edge,19+(ig-19)*edge,31+(ib-31)*edge,u)
                if style>1 then
                    local crescent=exp(-((d-.297)/.029)^2)*smooth((y-.153)/.12)
                    tint(150,242,255,crescent*.83)
                end
            end
            local s=({.047,.057,.074,.045})[style]
            local glint=spot(x,y,-.117,-.118,s,s*.89)
            if style==3 then glint=smooth((glint-.22)*6) end
            tint(255,255,250,clamp(glint*1.5+.91*spot(x,y,.112,.149,s*.44,s*.5),0,1))
            pixel(pixels,(j*size+i)*4,r,g,b)
        end
    end
    return M.sheet(size,size,pixels,"linear")
end
-- A light-space threshold travels across a chart registered to the
-- neutral head. Separate nose, lip and orbital contours shape its boundary.
-- Factor the portrait into row and column terms. On a light move only
-- the small projected mask is rebuilt. Reuse the baked mesh UVs directly.
local size=72
local rows,cols={},{}
local luts={}
for i=0,size-1 do
    local y=8.54-2.48*(i+.5)/size
    local x=((i+.5)/size-.5)/.51
    local cheek=exp(-((y-7.11)/.152)^2)
    local hood=exp(-((y-7.39)/.128)^2)
    local jaw=exp(-((y-6.42)/.28)^2)
    rows[i]={y,cheek*.18-hood*.22-jaw*.11-.115,.52*exp(-((y-6.97)/.112)^2),
        .41*exp(-((y-6.61)/.09)^2),smooth((y-6.135)/.31)*smooth((8.47-y)/.54)}
    cols[i]={x,.71-.71*x*x,smooth((.848-abs(x))/.212),exp(-(x/.21)^2)}
end
local function ramp(rig)
    if luts[rig.name] then return luts[rig.name] end
    local data={}
    local cast=rig.ink or {.075,.214,.107}
    for j=0,24 do
        local gain=255-j*2
        for i=0,128 do
            local band=i/128
            local edge=band*(1-band)*28
            data[j*129+i]=4278190080+byte(gain*(1-cast[1]*band))+
                byte(gain*(1-cast[2]*band)-edge)*256+byte(gain*(1-cast[3]*band)-edge)*65536
        end
    end
    luts[rig.name]=data
    return data
end
function B.shadow(horizontal,vertical,forward,d,rig)
    local palette=ramp(rig)
    local pixels=buffer.create(size*size*4)
    local scale=1/(.04+.23*d.softness)
    local radius=.039+d.roughness*.096
    local accent=d.highlights*(1.22-d.roughness*.58)
    local gain=math.round(15*accent)
    local write=buffer.writeu32
    for i=0,size-1 do
        local c=cols[i]
        local x=c[1]
        c[5]=1.65*x*horizontal+c[2]*forward
        c[6]=exp(-((x+horizontal*.155)/.092)^2)
        c[7]=exp(-((x-.053*horizontal)/radius)^2)
        c[8]=exp(-((x-.42*horizontal)/(radius*1.77))^2)
    end
    for j=0,size-1 do
        local row=rows[j]
        local y=row[1]
        local offset=row[2]+vertical*(y-7.24)*.47
        local underLid=1.95*accent*exp(-((y-7.163)/(.021+radius*.31))^2)
        local spec=1.95*accent*exp(-((y-7.018)/radius)^2)
        local nose,mouth,fade=row[3],row[4],row[5]
        for i=0,size-1 do
            local c=cols[i]
            local field=c[5]+offset-nose*c[6]-mouth*c[4]
            local a=clamp(.5-field*scale,0,1)
            local band=math.round(a*a*(3-2*a)*128*fade*c[3])
            local level=gain
            if spec+underLid>.004 then
                local b=clamp(spec*c[7]+underLid*c[8],0,1)
                level=math.max(0,gain-math.round(15*b*b*(3-2*b)))
            end
            write(pixels,(j*size+i)*4,palette[129*level+band])
        end
    end
    return M.sheet(size,size,pixels,"encoded")
end
-- Layered micro-relief. All masks are functions of the rest chart.
function B.finish(style,roughness)
    local ink=style==4
    local size=if ink then 320 elseif style==1 then 256 else 8
    local layers={{color="#FFFFFF",roughness=roughness}}
    if style==1 then
        table.insert(layers,{color="#B46C5B",opacity=.056,height=.16,mask={kind="noise",scale=10,octaves=3}})
        table.insert(layers,{color="#A67968",opacity=.079,height=-.34,roughness=math.min(1,roughness+.17),
            mask={kind="cells",scale=82,low=.13,high=.32,invert=true}})
        table.insert(layers,{color="#8A4D42",opacity=.28,mask={kind="noise",scale=28,low=.758,high=.861}})
        -- Lip, nose and upper lid roughness in the common frontal chart.
        local wet={{path="M101 192 Q128 184 155 192 Q128 204 101 192 Z"},
            {path="M66 123 Q85 112 108 123 Q86 118 66 123 Z"},
            {path="M148 123 Q171 112 190 123 Q170 118 148 123 Z"},
            {path="M119 155 Q128 148 137 155 L139 161 Q128 165 117 161 Z"}}
        table.insert(layers,{color="#FFFCFA",opacity=.52,roughness=math.max(.12,.44*roughness),art=wet})
    elseif ink then
        table.insert(layers,{color="#DE9867",opacity=.52,height=.029,mask={kind="noise",scale=5,scaleY=12,octaves=4}})
        table.insert(layers,{color="#4B3C6B",opacity=.30,height=-.054,mask={kind="noise",scale=16,scaleY=59,octaves=2}})
        table.insert(layers,{color="#553147",opacity=.22,mask={kind="cells",scale=109}})
        local art={}
        for i=-30,32 do
            local y=i*8
            art[#art+1]={path=string.format("M-6 %d Q112 %d 248 %d T420 %d",y,y+119,y+193,y+327),width=.68+i%4*.24}
        end
        table.insert(layers,{art=art,opacity=.37,color="#543154",mask={kind="noise",scale=6,scaleY=6,low=.485,high=.699}})
        local marks={}
        for i=1,54 do
            local x,y=i*127%372,i*41%364
            marks[i]={path=string.format("M%d %d l19 -8 -8 6 Z",x,y)}
        end
        table.insert(layers,{art=marks,opacity=.69,color="#FFF5BE",blend="screen"})
    end
    return M.bake({width=size,height=size,seed=174,relief=if ink then .38 else .22,layers=layers})
end
-- Analytic light tent in equirectangular coordinates. White cards
-- produce viewpoint-dependent Fresnel glints in the native glass pass.
function B.tent()
    local p=buffer.create(256*128*4)
    for y=0,127 do
        local v=(y+.5)/128
        for x=0,255 do
            local u=((x+.5)/256-.25)%.5+.25
            local a=(u-.5)*12.56637
            local panel=if abs(a+.67)<.23 and abs(v-.36)<.095 then 1 elseif abs(a-.94)<.079 and abs(v-.465)<.162 then .82 else 0
            if abs(a+.64)<.016 or abs(v-.33)<.009 then panel*=.2 end
            local glow=.17*math.max(0,1-1.8*v)+panel
            pixel(p,(y*256+x)*4,9+255*glow,12+250*glow,21+226*glow)
        end
    end
    return M.sheet(256,128,p,"linear")
end
return B

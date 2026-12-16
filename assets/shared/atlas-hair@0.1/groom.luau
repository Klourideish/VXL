-- Parametric combing fields. One cap, swept part, perimeter curtains,
-- optional gathered guides and hand-directed forelocks.
local G=require("./assets/hair/scalp")
local P=require("./assets/hair/pins")
local L=require("./assets/hair/locks")
local S=require("spatial-render")
local R={fit=G.fit,prime=L.comb}
local pi,sin,cos,exp,abs,clamp,sqrt=math.pi,math.sin,math.cos,math.exp,math.abs,math.clamp,math.sqrt
local function ease(x) x=clamp(x,0,1) return x*x*(3-2*x) end
local function mix(a,b,k) return a+(b-a)*k end
local function blend(a,b,k) return {mix(a[1],b[1],k),mix(a[2],b[2],k),mix(a[3],b[3],k)} end
local function id(tag,s,i) return tag.."/"..s.."/"..i end
local function crown(t)
    local c,h=t.chart,t.h
    local vol=h.volume
    local short=h.mode=="quiff"
    local gather=h.mode=="pony" or h.mode=="braid"
    local count=math.round(14*h.density)+2+h.layers
    for _,side in {-1,1} do
        for i=1,count do
            local seed=side*i+31
            local f=(i-.61+.12*sin(seed*31))/count
            local endAngle=side*(.27+2.97*f)
            local endTilt=G.line(h,endAngle)-.031
            local startTilt=.98-2.39*f
            local part=h.part+.083*h.sweep*sin(3*startTilt)
            local dx,dy,dz=sin(part),cos(part)*cos(startTilt),cos(part)*sin(startTilt)
            local tx,ty,tz=sin(endAngle)*sin(endTilt),cos(endTilt),cos(endAngle)*sin(endTilt)
            local fan=math.max(0,1-1.65*f)
            local function guide(u)
                local k=sin(u*pi)
                local x=mix(dx,tx,u)+side*.23*k
                local y=mix(dy,ty,u)+.17*k
                local z=mix(dz,tz,u)+(.12-.29*h.sweep)*k
                local a=math.atan2(x,z)
                local v=math.atan2(sqrt(x*x+z*z),y)
                local depth=.023+(.115+.05*sin(seed*7)+.085*fan)*k^.74*vol
                if short then depth+=.17*fan*k*vol end
                local p=G.surface(c,a,v,depth)
                if gather then
                    local lift=if h.mode=="pony" then .61 else -.16
                    local az=side*mix(.045,pi,f)+part*(1-f)
                    local e=G.line(h,az)-.036
                    local theta=if h.mode=="pony" then 1.07 else 1.935
                    local xx=sin(az)*sin(e)*(1-u)+side*k*(.16+.56*sin(pi*f))
                    local yy=mix(cos(e),cos(theta),u)+k*(.98*(1-f)^2+.066)
                    local zz=mix(cos(az)*sin(e),-sin(theta),u)
                    local theta2=math.atan2(sqrt(xx*xx+zz*zz),yy)
                    local q=G.surface(c,math.atan2(xx,zz),theta2,.032+(.075+.037*sin(seed*8))*vol*k)
                    p=blend(q,{.04*side,lift,-1.08},ease((u-.76)/.24))
                end
                if h.mode=="coil" then
                    p[1]+=.075*k*cos(18*u+seed)
                    p[2]+=.125*k*(1+.71*sin(18*u+seed))
                end
                return p
            end
            L.sweep(t,id("part",side,i),guide,{0,1,0},1,(.165+.047*fan)*(1.25-.24*h.density),.07+.032*vol,16,seed)
        end
    end
end
local function fall(t,index)
    local c,h=t.chart,t.h
    local wave=h.mode=="waves"
    local crop=h.mode=="quiff"
    local coil=h.mode=="coil"
    local bob=h.mode=="bob"
    local num=math.round((if crop then 12 elseif coil then 19 else 15)*h.density)
    local layers=if crop then 1 else h.layers
    for layer=index,index do
        for _,side in {-1,1} do
            for i=1,num do
                local seed=i+side*71+layer*23
                local f=(i-.68+.28*(layer-1)+sin(seed*15)*.13)/num
                local az=side*mix(if crop or coil then 1.19 else .93,pi,f)
                local sx,sz=sin(az),cos(az)
                local face=1-ease(f*3.7)
                local span=h.length*(1+.091*sin(seed*14)-.16*(layer-1))
                if bob then span*=1+.13*face+.04*cos(seed) end
                if wave then
                    span*=1-.55*face
                    if f>=.17 and f<.37 then span=math.min(span,1.34+.11*sin(seed)) end
                elseif crop then
                    span*=(.225+.58*f)
                end
                local high=.55-.11*(layer-1)+.16*math.sin(seed*3.7)
                local function guide(u)
                    local a=az-side*(.28*(1-u)^2+.057*sin(seed+4*u))
                    local v=mix(high,1.57,1-math.max(0,1-u/.57)^1.5)
                    local zdrop=clamp((u-.29)/.71,0,1)^1.25
                    local grow=(1-(1-math.min(1,u/.44))^2)
                    local plump=h.volume*(if crop then .065 else .07+layer*.066)*grow
                    local p=G.surface(c,a,v,.025+plump)
                    local mag=(.05+.116*h.curl)*h.bend
                    local bend=(sin(9*u+seed*1.32)+.4*sin(14*u+seed))*mag
                    local flip=if bob then -.14*zdrop^2 else .13*zdrop
                    p[2]-=span*zdrop
                    p[1]+=sx*(flip+bend*grow+plump*.23)
                    p[3]+=sz*flip+.043*grow*cos(8*u+seed)
                    if coil then
                        local twist=u*21+seed*1.6
                        local r=(.063+.048*sin(pi*u))*h.curl
                        p[1]+=grow*(r*cos(twist)+sx*.075)
                        p[3]+=grow*(r*sin(twist)+sz*.085)
                        p[2]+=.14*grow*sin(twist+az)
                    elseif wave then
                        p[1]+=.147*h.curl*sin(13*u+side*2+f*12)*grow
                        p[3]+=.23*h.curl*grow*sin(11*u+f*8)
                    end
                    if crop then
                        p[1]*=1-.085*zdrop
                        p[2]+=.13*face*zdrop
                    end
                    if not crop then
                        local low=ease((-p[2]-.12)/1.6)
                        local limit=(c.low-c.z)/(c.s*c.rz)-.23
                        if span>1.44 and f>.32 then
                            local target=limit-.12*(layer-1)+.12*sin(10*u+seed)
                            p[3]=mix(p[3],math.min(p[3],target),low*ease((span-1.36)/.44))
                        elseif wave and f<.17 then
                            p[3]+=low*.39
                        elseif not wave then
                            p[3]+=.063*low*cos(seed)
                        end
                        p[1]+=side*low*(if wave then .22 else .014)*(1-f)
                    end
                    return p
                end
                local joint=if f<.19 then (if side==1 then 2 else 3) else 4
                local width=if coil then .107 elseif crop then .14 else .152+.036*sin(seed*14)
                local depth=if coil then .079 else .052+.028*h.volume
                local n=if coil then 38 elseif crop then 15 else 24
                L.sweep(t,id(if layer==1 then "side" else "outer",side,i),guide,{sx,.14,sz},joint,width,depth,n,seed,if coil then "coil" else nil)
                if not crop and layer==layers and i%3==1 then
                    local function fine(u)
                        local p=guide(u)
                        local k=sin(pi*u)*.049+.007
                        p[1]+=sx*k p[3]+=sz*k p[2]+=.036*cos(13*u)
                        return p
                    end
                    L.sweep(t,id("wisp",side,i),fine,{sx,0,sz},joint,.007,.005,n,seed-4,"wisp")
                end
            end
        end
    end
end
-- Tuck fine growth between the broad guides and a deliberately irregular
-- hairline. The rear lanes start on the perimeter and follow the gathering.
local function contour(t)
    local c,h=t.chart,t.h
    for _,s in {-1,1} do
        local count=math.floor(h.density*12)+3
        for i=1,count do
            local seed=s*43+i
            local a=s*(.05+1.73*(i-.49)/count)
            local ft=G.line(h,a)
            local function path(u)
                local t=ft+.006-(.38+.091*cos(seed))*u
                local b=a+s*(.113+.064*sin(seed))*u-h.sweep*.09*u
                return G.surface(c,b,t,-.006+.04*u+.027*sin(pi*u))
            end
            L.sweep(t,id("edge",s,i),path,{s*.5,.38,1},1,.016,.007,8,seed,"wisp")
        end
    end
end
local function fringe(t)
    local h,c=t.h,t.chart
    local short=h.mode=="quiff"
    local waves=h.mode=="waves" or h.mode=="braid"
    local coil=h.mode=="coil"
    local count=if coil then 11 elseif short then 6 else 7
    for _,side in {-1,1} do
        for i=1,count do
            local f=(i-.6)/count
            local seed=141+i+side*53
            local sign=if side*h.part<0 then 1 else -1
            local part=h.part*.78
            local function guide(u)
                local k=sin(pi*u)
                local m=ease(u)
                local spread=if waves then .68+.64*f elseif short then .42+.75*f else .023+1.09*f
                local angle=mix(part,side*spread,u^.93)-.25*h.sweep*k
                if short then angle-=.31*k end
                local start=.55-.34*f
                local endAngle=.99+.755*h.fringe+.059*sin(seed*9)
                if waves then endAngle+=.18*f+.06 end
                if short then endAngle-=.37*(1-f) end
                if coil then endAngle+=.115*cos(seed*31) end
                local tilt=mix(start,endAngle,u)
                local lift=(.091+.028*sin(seed*7)+.029*sign)*h.volume*k
                if short then lift+=.115*k end
                local p=G.surface(c,angle,tilt,.044+lift+.028*m)
                p[1]+=side*h.bend*(.12*k+.086*m*f)
                p[2]+=.054*h.bend*sin(seed+6*u)*u
                if coil then
                    p[1]+=.089*h.curl*sin(seed+19*u)
                    p[2]+=.078*h.curl*sin(seed+21*u)
                    p[3]+=.098*h.curl*cos(seed+19*u)
                end
                return p
            end
            L.sweep(t,id("front",side,i),guide,{.44*side,.36,1},5,if coil then .082 else .13,.066,if coil then 25 else 16,seed,if coil then "coil" else nil)
        end
        if h.frame>.18 then
            for i=1,4 do
                local seed=38*side+i
                local function guide(u)
                    local a=side*(1.05+.077*i-.39*(1-u))
                    local k=sin(u*pi)
                    local p=G.surface(c,a,.66+.94*(1-math.max(0,1-u/.6)^1.48),.022+.069*k)
                    local fall=clamp((u-.37)/.63,0,1)^1.24
                    p[2]-=h.frame*fall*(1-.096*(i-1))
                    p[1]+=side*(.028*k+.107*sin(8*u+seed)*h.curl-.14*h.bend*fall)
                    p[3]+=.11*fall+.054*k*sin(9*u+seed)
                    return p
                end
                L.sweep(t,id("temple",side,i),guide,{side*.8,.14,.71},if side==1 then 2 else 3,
                    if i==4 then .023 else .083,.038,18,seed)
            end
        end
    end
end
local function gathered(t)
    local c,h=t.chart,t.h
    local braid=h.mode=="braid"
    local origin=if braid then -.16 else .61
    local function axis(u)
        local k=math.min(1,u*3.2)
        local x=.27*h.bend*sin(6*u)*u
        local y=origin-h.length*u
        local z=-1.075-(if braid then .38 else .54)*ease(k)
        if not braid then y+=.23*sin(pi*k) end
        local bound=(c.low-c.z)/(c.s*c.rz)-.29
        z=mix(z,math.min(z,bound),ease((-y+.13)/1.99))
        return x,y,z
    end
    local n=if braid then 3 else math.round(10*h.density)+2*h.layers
    for i=1,n do
        local phase=i*2*pi/n
        local function guide(u)
            local x,y,z=axis(u)
            if braid then
                local p=u*math.max(3,math.floor(2*h.length))*pi+phase
                return {x+(.168-.072*u)*sin(p),y,z+.076*sin(2*p)}
            end
            local k=sin(u*pi)
            local mag=.057+(.093+.094*k)*ease(u*4)*h.volume*(1-.58*u^3)
            return {x+mag*sin(phase+u*h.bend*2)+u*h.curl*.09*sin(phase+13*u),
                y+u*u*(.31*sin(i*4)+.25*cos(phase)),
                z+mag*cos(phase+u*h.bend*2)-.072*u*sin(7*u+phase)}
        end
        L.sweep(t,"tail/"..i,guide,{0,0,-1},6,if braid then .133 else .119,if braid then .108 else .073,if braid then 59 else 27,i*4,if braid then "braid" else nil)
    end
    if braid then
        local x,y,z=axis(1)
        for i=1,7 do
            local function brush(u)
                return {x+.082*sin(5*i)*(1+u)+u*.058,y-u*(.28+.13*cos(i)),z+.084*cos(i*5)}
            end
            L.sweep(t,"tuft/"..i,brush,{0,0,-1},6,.082,.065,11,i+6)
        end
    end
    for i=1,3 do
        local function ring(u)
            local a=u*2*pi
            return {.213*cos(a),origin-.045*(i-2)+.169*sin(a),-1.083+.062*(i-2)}
        end
        L.sweep(t,"tie/"..i,ring,{0,0,-1},1,.036,.035,23,i,"tie")
    end
end
function R.build(c,h,comb,inspect,observe)
    local t=L.new(c,h)
    L.cap(t)
    local root=L.finish(t,comb,inspect)
    coroutine.yield()
    t=L.new(c,h)
    crown(t)
    contour(t)
    local bulk={}
    local anchor={}
    local function store()
        coroutine.yield()
        P.collect(anchor,t)
        if observe then observe(t) end
        table.insert(bulk,L.finish(t,comb,inspect))
        t=L.new(c,h)
        coroutine.yield()
    end
    if h.mode=="pony" or h.mode=="braid" then gathered(t) store()
    else
        store()
        for index=1,if h.mode=="quiff" then 1 else h.layers do
            fall(t,index)
            store()
        end
    end
    fringe(t)
    P.collect(anchor,t)
    local edge=L.finish(t,comb,inspect)
    local out={root=root,bulk=bulk,edge=edge,locks=edge.count,
        triangles=edge.triangles+root.triangles,bytes=root.bytes+edge.bytes}
    for _,v in bulk do
        out.triangles+=v.triangles out.bytes+=v.bytes out.locks+=v.count
    end
    out.pin=P.build(anchor,h,c,inspect)
    if out.pin then out.triangles+=out.pin.triangles out.bytes+=out.pin.bytes end
    return out
end
function R.draw(g,palette,h,style,layer)
    if layer==5 then return end
    local o={palette=palette,light=1,detail_px=0,specular=.12+.56*h.shine,roughness=.72-.39*h.shine,
        emissive=if style==3 then .14 elseif style==2 then .09 else .04}
    if style==3 then o.roughness=.49 o.specular=.21*h.shine o.color="#FFEEF7"
    elseif style==4 then o.roughness=.82 o.specular=.13*h.shine o.color="#FFE2C7" end
    local model={sx=.01,sy=.01,sz=.01}
    S.draw(g.root.material,model,o)
    if layer==1 or layer==2 then for _,v in g.bulk do S.draw(v.material,model,o) end end
    if layer==1 or layer==3 then S.draw(g.edge.material,model,o) end
    if layer==1 and h.pin then P.draw(g.pin,palette[1]) end
end
return R

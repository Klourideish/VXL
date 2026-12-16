-- Small removable ornaments. Collect a support point from the actual
-- combed surface, in a narrow cone around the intended temple direction.
local C=require("spatial-construction")
local S=require("spatial-render")
local A=require("articulation")
local P={}
local cos,sin,pi=math.cos,math.sin,math.pi
function P.collect(anchor,t)
    if not t.h.pin then return end
    local p,c=t.p,t.chart
    for j=3,#p,3 do
        local y=(p[j-1]-c.eye)/c.s-.426
        if math.abs(y)<.15 then
            local x,z=p[j-2]/c.s,(p[j]-c.z)/c.s
            local d=(.68*x-.733*z)
            local score=.733*x+.68*z-8*(d*d+y*y)
            if score>(anchor.best or .68) then
                anchor.best=score anchor.p={p[j-2],p[j-1],p[j]}
            end
        end
    end
end
function P.build(anchor,h,c,inspect)
    if not h.pin or not anchor.p then return nil end
    local p,ii,cc={},{},{}
    local function v(x,y,z,color)
        local a=anchor.p
        z-=.013
        local k=#p
        p[k+1]=a[1]+c.s*(.68*x+.733*z)
        p[k+2]=a[2]+c.s*y
        p[k+3]=a[3]+c.s*(-.733*x+.68*z)
        cc[#cc+1]=color
        return #cc
    end
    local function dome(x,y,z,r,w,col,star,yaw)
        local n=if star then 8 else 16
        local root=v(x,y,z+.022,col)
        for i=0,n-1 do
            local a=2*pi*i/n
            local factor=if star and i%2==1 then .34 else 1
            local u,d=r*cos(a)*factor,w*sin(a)*factor
            v(x+u*cos(yaw)-d*sin(yaw),y+d*cos(yaw)+u*sin(yaw),z,col)
        end
        for i=0,n-1 do
            local k=#ii
            ii[k+1],ii[k+2],ii[k+3]=root,root+1+i,root+1+(i+1)%n
        end
        -- Return the rim to a recessed stud. A face-only disc appears
        -- detached in profile when it sits across neighbouring locks.
        local depth=if star then .021 else math.min(.166,.027+math.max(r,w))
        local back=v(x,y,z-depth,if h.pin=="bolts" then "#292134" else "#8B4B26")
        for i=0,n-1 do
            local k=#ii
            ii[k+1],ii[k+2],ii[k+3]=back,root+1+(i+1)%n,root+1+i
        end
    end
    local gold="#FEC06B"
    if h.pin=="compass" then
        dome(0,0,.003,.117,.117,"#854129",false,0)
        dome(0,0,.016,.103,.103,gold,false,0)
        dome(0,0,.031,.083,.083,"#123747",false,0)
        dome(0,0,.047,.09,.127,"#FFDB87",true,.44)
        dome(0,0,.063,.029,.029,"#54BCA8",false,0)
    elseif h.pin=="bolts" then
        for i=-1,1,2 do
            dome(.043*i,0,.019,.027,.141,"#26203B",false,-.41)
            dome(.043*i,0,.035,.019,.133,if i==1 then "#FBCD58" else "#78FFED",false,-.41)
        end
    elseif h.pin=="blossom" then
        for i=1,5 do
            local a=2*pi*i/5
            dome(.067*cos(a),.067*sin(a),.015,.057,.036,"#FFB0A1",false,a)
        end
        dome(0,0,.039,.043,.043,gold,false,0)
    end
    if #ii==0 then return nil end
    local mesh=S.mesh(p,ii,cc,{smooth=true})
    local bytes=0
    if inspect then
        local report=C.inspect(mesh)
        assert(report.ok and report.verified)
        bytes=report.retained_bytes
    end
    return {mesh=mesh,triangles=#ii/3,bytes=bytes}
end
local scale=A.zyx(0,0,0,0,0,0,.01,.01,.01)
function P.draw(pin,head)
    if pin then S.draw(pin.mesh,A.compose(scale,head),{light=1,emissive=.22,specular=.51,roughness=.29,detail_px=0}) end
end
return P

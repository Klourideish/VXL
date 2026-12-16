-- Presentation only. The collection contains no room, camera or lighting code.
local S=require("spatial-render")
local C=require("spatial-construction")
local M=require("spatial-material")
local O=require("spatial-optics")
local P=require("./assets/ashcombe/parts")
local A=require("./assets/ashcombe/collection")
local F=require("./assets/ashcombe/finishes")
local box,at,rod,turn=P.box,P.at,P.rod,P.turn
local pi=math.pi
local H=pi/2
local R={}
local W="#F4EDE0"
local layout={
    {"sofa",1.755,0,.25,-H},
    {"side_table",1.714,0,1.68,0},
    {"table_lamp",1.714,.557,1.68,0},
    {"armchair",.92,0,-1.514,-.78},
    {"floor_lamp",1.854,0,-1.27,0},
    {"coffee_table",.423,.012,.265,H},
    {"tv_cabinet",-2.03,0,.34,H},
    {"tv",-2.033,.54,.34,H},
    {"bookshelf",-2.055,0,-1.419,H},
    {"rug",.342,0,.318,H},
    {"radiator",0,0,-2.35,0},
    {"curtains",0,0,-2.35,0}
}
local plaster,floor,details,printView,trees
local function walls(d)
    local function wall(x0,x1,y0,y1,z,c)
        P.face(d,{x0,y0,z},{x1,y0,z},{x1,y1,z},{x0,y1,z},c,false,1.7,1.7)
    end
    local trim="#EBE6D9"
    local function skirts(length)
        box(d,0,.067,.011,length,.134,.022,trim)
        box(d,0,.142,.01,length,.017,.019,trim)
        box(d,0,.153,.006,length,.009,.012,trim)
        box(d,0,2.544,.016,length,.042,.032,W)
        box(d,0,2.583,.039,length,.048,.078,W)
        box(d,0,2.519,.012,length,.009,.024,W)
    end
    -- Room inside dimensions are 4.56 x 4.70 x 2.60 metres.
    at(d,0,0,-2.35,0,0,0,function()
        for _,s in {-1,1} do
            wall(math.min(1.037*s,2.28*s),math.max(1.037*s,2.28*s),0,2.6,0,"#E9E0CD")
            box(d,s*1.035,1.565,-.066,.048,1.45,.144,trim)
            box(d,s*1.076,1.56,.015,.073,1.523,.03,W)
            box(d,s*.996,1.575,-.067,.042,1.383,.053,W)
            box(d,s*.514,1.559,-.072,.059,1.389,.059,W)
        end
        wall(-1.037,1.037,0,.87,0,"#E9E0CD")
        wall(-1.037,1.037,2.27,2.6,0,"#E9E0CD")
        box(d,0,2.299,.014,2.225,.075,.028,W)
        box(d,0,.825,.011,2.167,.067,.022,W)
        box(d,0,.867,.001,2.262,.041,.199,W)
        for _,y in {.908,1.807,2.245} do
            box(d,0,y,-.077,2.013,.052,.061,W)
        end
        box(d,0,1.587,-.075,.037,1.363,.057,W)
        skirts(4.56)
    end)
    for _,s in {-1,1} do
        at(d,2.28*s,0,1.15,0,-s*H,0,function()
            wall(-3.50,3.50,0,2.6,0,if s==1 then "#D6C8AF" else "#66807A")
            skirts(7)
        end)
    end
    box(d,0,2.632,.5,4.56,.064,6.8,"#F6EEDF")
end
local function planks(d)
    for i=-13,13 do
        local x=i*.176
        local z=-2.35
        for j=1,5 do
            local l=if j==1 then .57+(i*1.317)%1.12 else 1.67
            local c=P.tone("#CEAB89",.94+.05*math.cos(i*6.76+j*2.39))
            box(d,x,-.017,z+l/2,.175,.034,l-.0014,c,"z")
            z+=l
        end
    end
    box(d,0,-.052,.38,4.64,.044,6.22,"#674F3B")
end
local function printArt(d)
    -- A cut-paper landscape of chalk hills for the long return wall.
    at(d,2.238,1.635,.25,0,-H,0,function()
        box(d,0,0,0,1.43,.815,.031,"#895939")
        box(d,0,0,.016,1.393,.778,.003,W)
        for _,s in {-1,1} do
            box(d,s*.699,0,.025,.023,.813,.02,"#A87243")
            box(d,0,s*.392,.025,1.39,.023,.02,"#A87243")
        end
        local chart=P.blank()
        P.at(chart,2.238,1.635,.25,0,-H,0,function()
            P.face(chart,{-.603,-.302,.019},{.603,-.302,.019},{.603,.302,.019},{-.603,.302,.019},"#FFFFFF",false,1.206,.604)
        end)
        local function ink(c,path) return {color=c,art={{path=path}}} end
        local art=M.bake({name="Chalk stream / room study",width=192,height=96,layers={
            {color="#F0D7AC",roughness=.8},
            ink("#CE633D","M37 68a18 18 0 1 0 36 0a18 18 0 1 0 -36 0"),
            ink("#809D92","M0 0V56Q46 61 79 45Q132 32 192 64V0Z"),
            ink("#375957","M0 0V37Q54 21 121 51Q157 64 192 60V0Z"),
            ink("#CC8B44","M0 0V43Q36 49 86 29Q160 8 192 19V0Z"),
            ink("#EFDAB6","M50 0Q45 22 100 25T160 44Q155 26 111 22T85 0Z"),
            ink("#964C36","M99 0Q146 31 192 36V0Z"),
            ink("#2F4141","M0 0V21Q44 16 63 0Z M165 30L172 75L179 30Z M154 37L160 63L165 37Z"),
            {color="#753921",opacity=.14,mask={kind="noise",scale=90,seed=34,low=.15,high=.89}},
        }})
        printView=M.bind(C.mesh(chart),art)
    end)
end
local function leaves(d,x,y,z,size)
    -- Broad folded leaves on a few radiating stems, only in the furnished view.
    at(d,x,y,z,0,0,0,function()
        turn(d,0,0,0,{{0,size*.155},{.26*size,.201*size},{.274*size,.222*size},
            {.31*size,.222*size}},14,"#B86E4C")
        rod(d,0,.314*size,0,.008*size,size*.195,"#39291F",14)
        for j=1,24 do
            local a=j*2.4
            local reach=size*(.16+.21*(j%8)/8)
            local top=size*(.65+.45*((j*13)%23)/23)
            local base=.31*size
            local length=math.sqrt((top-base)^2+reach^2)
            at(d,0,base,0,0,a,0,function()
                at(d,0,0,0,math.atan2(reach,top-base),0,0,function()
                    rod(d,0,length*.5,0,length,.0045*size,"#4C582E",4)
                end)
                local h=top-base
                local w=.064*size
                local mid={0,h+.053*size,reach+.112*size}
                local endPoint={0,h-(.07+.07*math.cos(a))*size,reach+.253*size}
                for _,k in {-1,1} do
                    local c=P.tone(if j%3==0 then "#6B8C44" else "#355B3D",.91+k*.09)
                    local b={k*w*.76,h+.017*size,reach+.055*size}
                    local m={k*w*.68,h-.004*size,reach+.18*size}
                    local l={k*w,h+.032*size,reach+.119*size}
                    P.face(d,{0,h,reach},b,l,mid,c)
                    local tip={0,h+.012*size,reach+.199*size}
                    P.face(d,mid,l,m,tip,c)
                    local i=P.dot(d,tip[1],tip[2],tip[3],0,1,.6,0,0,c)
                    P.dot(d,m[1],m[2],m[3],0,1,.6,1,0,c)
                    P.dot(d,endPoint[1],endPoint[2],endPoint[3],0,1,.6,.5,1,c)
                    table.insert(d.i,i) table.insert(d.i,i+1) table.insert(d.i,i+2)
                end
            end)
        end
    end)
end
local function dress(d)
    printArt(d)
    leaves(d,-1.858,0,1.719,.814)
    leaves(d,-.566,.889,-2.333,.264)
    at(d,.431,.432,.014,0,.12,0,function()
        box(d,0,.018,0,.194,.036,.265,"#5C7676")
        box(d,0,.019,.132,.183,.026,.002,"#D2BD97")
        box(d,.006,.051,0,.173,.03,.231,"#DDAD6E")
    end)
    turn(d,.47,.432,.477,{{0,.032},{.013,.039},{.087,.044}},14,"#CFD7C6")
    rod(d,.47,.5195,.477,.001,.038,"#624330",14)
    box(d,.522,.479,.477,.013,.05,.011,"#CFD7C6")
    for _,y in {.456,.502} do box(d,.518,y,.477,.029,.01,.012,"#CFD7C6") end
end
-- A distant terrace and a soft tree line below the sky. All colours belong
-- to the backdrop so these silhouettes don't need to catch room lights.
local function outlook(d)
    local function panel(x,y,w,h,z,c)
        P.face(d,{x,y,z},{x+w,y,z},{x+w,y+h,z},{x,y+h,z},c)
    end
    local function canopy(x,y,z,r,c,phase)
        local n=32
        local mid=P.dot(d,x,y,z,0,0,1,0,0,P.tone(c,.95))
        for i=0,n do
            local theta=(i%n)*2*pi/n
            local rad=r*(1+.06*math.sin(i*8.64+phase)+.075*math.sin(5*theta+phase))
            local u,v=math.cos(theta),math.sin(theta)
            local p=P.dot(d,x+u*rad,y+v*rad*.77,z,0,0,1,u,v,P.tone(c,.965+.071*v))
            if i>0 then table.insert(d.i,mid) table.insert(d.i,p-1) table.insert(d.i,p) end
        end
    end
    for i=-4,4 do
        local x=i*3.8+.37
        local h=.65+.16*math.cos(i*1.76)
        panel(x,-3,3.8,3+h,-14,"#E5D5BA")
        panel(x,h,3.8,1.05,-13.99,if i%2==0 then "#BDBEB8" else "#C9BFB1")
        panel(x+.4,h+.86,.46,.67,-13.98,"#D9BEA4")
        panel(x+.37,h+1.46,.52,.071,-13.97,"#D0B49E")
        for j=0,1 do
            panel(x+.45+j*.242,h+1.53,.12,.15,-13.96,"#CBAA8E")
            panel(x+.59+j*1.7,h-1.67,.88,1.36,-13.95,"#B1BFC2")
        end
    end
    panel(-14,-5,28,4.45,-11,"#CBD1B4")
    for i=-24,24 do
        local x=i*.57
        local h=.3+.72*math.sin(i*.42-1)+.28*math.cos(i*5.67)
        canopy(x,h,-10+.019*i,1.11+.25*math.cos(i*7.32),if i%3==1 then "#CED4AB" else "#B3C6AE",i)
        canopy(x+.3,h-.55,-8+.019*i,.98,if i%3==0 then "#A3BA9F" else "#B9C699",1-i)
    end
end
function R.make()
    local d=P.blank()
    walls(d)
    local m=M.bake({name="Distemper",width=64,height=64,layers={
        {color="#FCFCFC",roughness=.94},
        {color="#887D6C",opacity=.13,mask={kind="noise",scale=8,octaves=3,seed=91}},
        {color="#666666",opacity=.1,mask={kind="noise",scale=53,octaves=2,seed=93}}
    }})
    plaster=M.bind(C.mesh(d),m)
    d=P.blank() planks(d) floor=M.bind(C.mesh(d),F.oak())
    d=P.blank() dress(d) details=C.mesh(d)
    d=P.blank() outlook(d) trees=C.mesh(d)
end
R.shots={
    {"Room",.09,1.395,4.165,0,.954,-.365,701},
    {"Reading corner",-1.27,1.24,.99,1.02,.904,-1.22,985},
    {"Upholstery",-1.52,1.209,2.032,1.467,.771,.139,842},
    {"Media wall",1.29,1.17,1.962,-1.949,.911,-.1,953},
    {"Evening",-.68,1.236,3.28,.942,.799,-.435,799}
}
function R.draw(assets,index)
    local shot=R.shots[index]
    local _,x,y,z,u,v,w,f=table.unpack(shot)
    local dusk=index==5
    local camera={eye={x,y,z},forward={u-x,v-y,w-z},focal=f,near=.014,far=55,
        lighting={profile="persistent",samples=4,sky="#D8E7FF",skyIntensity=if dusk then .12 else .38,
            ground="#FFE2BE",groundIntensity=if dusk then .073 else .21,exposure=1.03,
            sun={direction={-.65,.89,-1},color="#FFEDCB",intensity=if dusk then .07 else 2.51,radius=.065}},
        lights={
            {position={0,1.78,-1.867},shape="rectangle",right={1,0,0},width=1.82,height=1.32,range=6,
                color="#DDEEFF",intensity=if dusk then 1.36 else 3.15},
            {position={-.21,2.28,1.38},shape="sphere",radius=1.24,color="#FFE4CA",intensity=if dusk then .53 else 2.46,range=6},
            {position={1.854,1.403,-1.27},shape="sphere",radius=.25,color="#FFBE79",intensity=if dusk then 2.28 else .53,range=3.1},
            {position={1.714,.975,1.68},shape="sphere",radius=.19,color="#FFB969",intensity=if dusk then 1.69 else .32,range=2.8},
        }}
    vxl.clear("#FAF6E5")
    vxl.path_gradient("M0 0H1280V720H0Z",if dusk then "#3E5D82" else "#B4D7EC",if dusk then "#EEAF88" else "#FFF9DE",0,80,0,395)
    S.view(0,0,1280,720,camera,function()
        O.setup({quality=2,contact=1,bounce=.46,reflectionRays=0,
            origin={0,1,0},minimum={-3,-1,-3},maximum={3,3,4},yaw=pi,
            key={0,1.58,-2.35},keySize={1.12,.78,6.6},softness=.64})
        S.draw(trees,nil,{light=0,emissive=if dusk then .4 else .912,color=if dusk then "#8E95C0" else "#FFFFFF",ray_mask=0})
        S.draw(floor,nil,{light=1,specular=.15})
        S.draw(plaster,nil,{light=1,specular=.08})
        S.draw(printView,nil,{light=1,specular=.08})
        S.draw(details,nil,{light=1,specular=.28})
        for _,p in layout do
            local id,px,py,pz,a=table.unpack(p)
            local asset=assets[id]
            local pose=A.pose(asset,px,py,pz,a)
            if dusk and (id=="floor_lamp" or id=="table_lamp") then
                for _,part in asset.parts do
                    if part.slot=="shade" then
                        S.draw(part.handle,pose,{light=.09,emissive=1,color="#FFE4A8"})
                    else
                        S.draw(part.handle,pose,part.options)
                    end
                end
            else
                A.draw(asset,pose)
            end
        end
    end)
end
return R

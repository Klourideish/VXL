-- The lunch counter hangs in the clouds. All dimensions are in ring space.
local S=require("spatial-render")
local K=require("spatial-surface")
local Shop=require("./shop")
local cast=require("./cast")
local A={food={}}
local cos,sin,pi,abs=math.cos,math.sin,math.pi,math.abs
local tau=pi*2
local rice,ink,blue,red,gold,mint="#FFF5D9","#201938","#244173","#F3433D","#FFC63D","#88F5E5"
local function make(key,build) return Shop.make("arena",key,build) end
local function polar(a,r,y) return {sin(a)*r,y,cos(a)*r} end
local function band(b,y,r,width,color,start,arc,n)
    b:grid(n or 128,1,function(u,v)
        local a=(start or 0)+u*(arc or tau)
        return sin(a)*(r+width*v),y,cos(a)*(r+width*v),color
    end,arc==nil,false,{reverse=true})
end
local function bowl(b)
    b:turn(ink,{0,0,0},K.Y,{
        {-2.3,0},{-2.3,6.62},{-2.2,6.83,red},{-2.04,6.96,red},{-2,7.1,gold},{-1.92,7.17,gold},
        {-1.86,7.2,ink},{-1.46,7.89,ink},{-1.36,8.05,"#A11737"},{-1.2,8.18,red},
        {-.72,8.45,"#EC3538"},{-.7,8.6,ink},{-.63,8.7,ink},{-.54,8.72,gold},
        {-.42,8.8,gold},{-.35,8.83,ink},{-.13,8.83,ink},{-.03,8.74,red},{0,8.68,red},{0,0,red}},128)
    for i=0,47 do
        local a=tau*i/48
        local p=polar(a,8.33,-.97)
        b:disc(i%3==0 and gold or rice,p,{sin(a),.44,cos(a)},i%3==0 and .123 or .068,.085,10)
    end
end
local function court(b)
    -- Screen-printed mat, inlaid boundary, radial stitch lines and timing ticks.
    b:turn("#265591",{0,0,0},K.Y,{{.009,8.55,"#142A52"},{.009,8.05,"#233964"},
        {.009,7.92,"#234577"},{.009,7.31,"#2E6296"},{.009,3.1,"#3482AA"},{.009,0,"#48A3BA"}},128)
    band(b,.015,8.38,.133,gold)
    band(b,.016,7.89,.086,rice)
    band(b,.016,7.72,.026,"#86CBDA")
    band(b,.016,4.07,.035,"#58A5C1")
    for i=0,47 do
        local a=tau*i/48
        band(b,.018,8.056,.192,i%6==0 and gold or "#E95852",a,.102,4)
        band(b,.018,7.47,i%3==0 and .175 or .084,"#68B1D0",a,.012,2)
        if i%3==0 then
            band(b,.019,3.33,4.24,"#4082AE",a,.0035,1)
        end
        if i%6~=0 then
            local p=polar(a,7.019,.025)
            b:rod("#4E96B8",p,polar(a,7.019,.03),.046,8)
        end
    end
    for j=0,3 do
        local a=tau*(j+.5)/4
        for i=0,2 do
            local r=6.62-i*.32
            for _,u in {-1,1} do
                local color=({"#77B6CE","#60A1C0","#4B8FB6"})[i+1]
                b:face(color,polar(a,r-.29,.027),polar(a+.091*u,r+.047,.027),polar(a+.091*u,r+.212,.027),polar(a,r-.106,.027))
            end
        end
    end
    band(b,.017,3.16,.094,"#79C7D3")
    for i=0,11 do band(b,.017,2.986,.043,"#8DD3D8",tau*i/12,.45,10) end
    -- Lunch club seal. A cat-faced rice roll between crossed chopsticks.
    local function dot(x,z,y,r,c)
        b:rod(c,{x,y-.004,z},{x,y,z},r,32)
    end
    local dark,sky="#23628A","#87D2D4"
    dot(0,0,.021,2.8,dark)
    for _,u in {-1,1} do
        b:face(sky,{1.97*u,.029,-1.67},{-1.45*u,.029,1.96},{-1.55*u,.029,1.92},{1.75*u,.029,-1.82})
        dot(u*2.126,.687,.027,.121,sky)
        dot(u*2.299,.326,.027,.079,sky)
        b:face(sky,{.38*u,.033,-.95},{1.21*u,.033,-1.57},{1.23*u,.033,-.31})
        b:face(dark,{.71*u,.034,-.956},{1.101*u,.034,-1.33},{1.1*u,.034,-.627})
    end
    dot(0,0,.037,1.394,sky)
    dot(0,0,.044,1.235,dark)
    for _,u in {-1,1} do
        dot(.442*u,-.119,.052,.14,sky)
        dot(.442*u,.094,.052,.14,sky)
        b:face(sky,{.302*u,.052,-.12},{.582*u,.052,-.12},{.582*u,.052,.096},{.302*u,.052,.096})
        for i=0,1 do b:face(sky,{.703*u,.052,.22+i*.15},{1.049*u,.052,.174+i*.15},{1.049*u,.052,.25+i*.15},{.703*u,.052,.3+i*.15}) end
    end
    b:face(sky,{-.197,.05,.258},{.197,.05,.258},{0,.05,.486})
end
local function lunch(b,id)
    if id==1 or id==3 then
        b:oval(rice,0,-.089,0,.573,.271,.364,20,.61)
        local c=id==1 and "#FF653B" or "#FFBD0C"
        b:oval(c,0,.149,0,.686,.163,.419,24,.55)
        if id==1 then
            for i=-2,2 do
                local x=i*.221
                b:pipe("#FFD89E",{{x-.076,.152,-.413},{x-.062,.284,-.319},{x+.057,.319,0},
                    {x-.046,.279,.336},{x-.092,.157,.416}},.029,8)
            end
        else
            b:oval("#173341",0,.023,0,.14,.356,.468,20,.55)
        end
    elseif id==2 then
        b:disc("#1A3243",{0,-.389,0},K.Y,.478,.752,28)
        b:disc(rice,{0,.314,0},K.Y,.418,.078,24)
        b:oval("#FF5D35",.096,.391,.076,.177,.068,.186,10,.63)
        b:oval("#87CB46",-.149,.39,-.117,.124,.066,.198,10,.67)
        b:oval(gold,-.167,.391,.145,.094,.059,.071,10)
        for i=-1,1 do b:oval("#30605A",i*.16,-.06,.455-abs(i)*.026,.041,.135,.021,10) end
    else
        b:rod("#B56A37",{-.85,0,0},{.847,0,0},.042,10)
        for i,c in {"#FF7496",rice,"#7CD966"} do
            b:oval(c,(i-2)*.485,0,0,.28,.311,.31,16)
        end
    end
end
local function spectator(b)
    -- Onigiri with a hachimaki.
    b:turn(rice,{0,0,0},K.Y,{{0,0},{.015,.415},{.148,.541},{.36,.502},{.83,.26},{.94,.135},{.96,0}},16)
    b:oval("#223046",0,.165,.456,.191,.199,.078,12,.59)
    for _,u in {-1,1} do
        b:oval(ink,u*.171,.493,.409,.044,.075,.038,10)
        b:oval("#FF987C",u*.261,.411,.402,.066,.034,.028,10)
        b:oval(rice,u*.506,.31,.052,.139,.121,.153,10)
    end
    b:oval(ink,0,.425,.464,.067,.037,.032,8)
    b:turn(red,{0,0,0},K.Y,{{.652,.393},{.752,.342}},20)
    b:disc(gold,{0,.705,.32},K.Z,.082,.08,10)
end
local function lantern(b)
    b:rod(ink,{0,-1.1,0},{0,1.11,0},.329,16)
    b:oval("#FF5137",0,0,0,.665,.981,.665,20,.79)
    for i=-3,3 do
        b:ring("#B91F36",{0,i*.228,0},K.Y,.674-.129*(i/3)^2,.022,18,6)
    end
    b:disc("#FFDE80",{0,-.88,0},K.Y,.424,.104,16)
    b:disc("#FFDE80",{0,.816,0},K.Y,.424,.104,16)
    b:disc(rice,{0,0,.577},K.Z,.39,.103,20)
    b:disc(red,{0,0,.671},K.Z,.239,.041,20)
    b:rod(gold,{0,-1.073,0},{0,-1.654,0},.072,8,.139)
end
local function stand(b)
    b:disc("#A92346",{0,-.79,0},K.Y,2.732,.642,40)
    b:disc(ink,{0,-.3,0},K.Y,2.873,.23,40)
    b:disc(gold,{0,-.095,0},K.Y,2.896,.11,40)
    b:disc("#FF9751",{0,-.043,0},K.Y,2.76,.133,40)
    for _,u in {-1,1} do
        b:rod(red,{u*2,0,-.61},{u*2,3,-.61},.123,10)
        b:disc(ink,{u*2,0,-.61},K.Y,.2,.86,12)
    end
    -- Scalloped striped roof.
    for i=-4,4 do
        local x=i*.62
        local c=i%2==0 and red or rice
        b:oval(c,x,3,-.59,.336,.237,1.63,12,.38)
        b:oval(c,x,2.74,.848,.33,.426,.185,14,.65)
    end
    b:oval(ink,0,3.236,-.892,2.862,.101,.197,16,.43)
    b:oval(ink,0,1.083,-.46,2.499,.133,.696,12,.5)
    b:oval("#EF3345",0,.516,-.539,2.351,.548,.62,12,.42)
    for i=-3,3 do b:oval(gold,i*.624,.528,.081,.12,.12,.042,8) end
end
local function cloud(b)
    for i=1,10 do
        local a=tau*i/10
        b:oval("#FFFFFF",cos(a)*3,.566*sin(a*3),sin(a)*1.47,1.68,1.34+.33*cos(4*a),1.651,20)
    end
    b:oval("#FFFFFF",0,.536,0,2.52,1.648,1.834,24)
end
function A.warm()
    A.bowl=make("lacquer",bowl)
    A.court=make("mat",court)
    A.cloud=make("cumulus",cloud)
    A.audience=make("onigiri",spectator)
    A.lantern=make("lantern",lantern)
    A.stall=make("stand",stand)
    for i=1,4 do A.food[i]=make("bento"..i,function(b) lunch(b,i) end) end
    A.pad=make("podium",function(b)
        b:disc(ink,{0,-.26,0},K.Y,1.465,.263,60)
        b:disc("#FFFFFF",{0,-.193,0},K.Y,1.501,.114,60)
        b:disc("#FFFFFF",{0,-.06,0},K.Y,1.373,.071,60)
    end)
    A.plate=make("plate",function(b)
        b:disc(ink,{0,0,0},K.Y,.941,.102,36)
        b:disc("#62CCDD",{0,.09,0},K.Y,.814,.031,36)
        b:ring(rice,{0,.103,0},K.Y,.841,.04,36,8)
        b:ring(ink,{0,.124,0},K.Y,.529,.029,32,6)
    end)
    A.hoop=make("hoop",function(b) b:ring("#FFFFFF",{0,0,0},K.Y,1,.032,48,6) end)
    A.shadow=make("ellipse",function(b)
        b:turn("#FFFFFF",{0,0,0},K.Y,{{0,1,"#FFFFFF00"},{0,.79,"#FFFFFFB0"},{0,0,"#FFFFFFFF"}},32)
    end)
    local rows={{A.bowl,nil,{light=.86}},{A.court,nil,{light=.09,detail_px=0}}}
    for i=0,13 do
        local z=-16+(i%7)*4.28
        local x=(i<7 and -1 or 1)*(14.231+cos(i*2.18)*2.3)
        table.insert(rows,{A.cloud,{x=x,y=(z>=-8 and z<=0) and -7.6 or -5+cos(i*1.33)*2.61,z=z,yaw=i*2.21},{light=.66,color=i%3==0 and "#FFD9E0" or "#FFF1DF"}})
    end
    for i=-2,2 do
        table.insert(rows,{A.cloud,{x=i*6.67,y=-3.61,z=-18+cos(i*4)*2},{light=.61,color="#FFE5DB"}})
    end
    for _,u in {-1,1} do
        table.insert(rows,{A.stall,{x=u*11.896,y=-1.65,z=-3.847,yaw=-u*.56,sx=.84,sy=.84,sz=.84},{light=.79}})
        for j=1,3 do
            table.insert(rows,{A.lantern,{x=u*(10.34+j*.82),y=.03+j*.46,z=3.01+j*1.33,yaw=-.41*u},{light=.76}})
        end
        for j=0,2 do
            table.insert(rows,{A.lantern,{x=u*(7.14+j*.99),y=-.44-j*.24,z=-9.7,sx=.51,sy=.51,sz=.51},{light=.65}})
        end
    end
    -- Keep small overhead prints, lantern bands and spectator faces at their authored detail.
    for _,row in rows do row[3].detail_px=0 end
    A.set=S.packet(rows)
end
function A.counter(t)
    S.draw_packet(A.set)
    for _,u in {-1,1} do
        for i=-2,2 do
            local x=u*11.573+i*.62
            local z=-3.28+u*i*.411
            S.draw(A.audience,{x=x,y=-.44+math.abs(sin(t*.118+i))*.323,z=z,sx=.84,sy=.84,sz=.84,yaw=-u*.56,roll=.17*cos(i+t*.128)},{light=.8,detail_px=0})
        end
        local food=u<0 and 3 or 1
        S.draw(A.food[food],{x=u*11.896,y=1.89,z=-4.135,yaw=-u*.53,roll=.09*cos(t*.061),sx=2.18,sy=2.18,sz=2.18},{light=.88,detail_px=0})
    end
end
function A.shadowAt(x,z,r,y,opacity)
    if x*x+z*z>8.72^2 then return end
    S.draw(A.shadow,{x=x,z=z,y=y or .073,sx=r,sz=r,sy=r},{transparent=true,color=opacity or "#0E153E89"})
end
function A.snack(id,x,y,z,yaw,roll,size,pitch)
    S.draw(A.food[id],{x=x,y=y,z=z,yaw=yaw,roll=roll,sx=size,sy=size,sz=size,pitch=pitch},{light=.89,specular=.32,detail_px=0})
end
return A

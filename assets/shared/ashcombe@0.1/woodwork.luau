local P=require("./assets/ashcombe/parts")
local box,pad,rod,at,turn=P.box,P.pad,P.rod,P.at,P.turn
local W="#FFFFFF"
local gold="#E0AD60"
local dark="#694434"
local sides={-1,1}
local function legs(d,x,z,h,r,spread,c)
    for _,i in sides do for _,j in sides do
        at(d,i*x,h/2,j*z,-j*spread,0,i*spread,function()
            P.leg(d,h/math.cos(spread)^2,r,r*1.46,c)
        end)
    end end
end
local function coffee()
    return {{"oak",function(d)
        P.mark(d,"bullnose top")
        pad(d,0,.398,0,1.12,.044,.598,.22,.012,W,false,5)
        pad(d,0,.368,0,1.056,.026,.526,.191,.006,"#B39270",false,3)
        P.mark(d,"tapered legs and magazine rack")
        legs(d,.391,.181,.362,.022,.115,"#D8B99E")
        for _,j in sides do
            box(d,0,.145,j*.168,.799,.044,.036,"#D5B08A")
            box(d,.396*j,.145,0,.037,.044,.34,"#DEBE99")
        end
        for i=-5,5 do
            box(d,i*.067,.175,0,.048,.018,.364,P.tone(W,.935+.05*math.cos(12*i+4)))
        end
    end}}
end
local function side()
    return {
        {"oak",function(d)
            P.mark(d,"turned walnut pedestal")
            turn(d,0,0,0,{{0,.153,.73},{.014,.174},{.029,.174},{.043,.162},
                {.062,.12},{.077,.09},{.112,.065},{.157,.053},{.355,.042},{.389,.054},
                {.406,.074},{.431,.08},{.461,.072},{.478,.051},{.497,.049},{.518,.116}},20,W)
            turn(d,0,0,0,{{.517,.175,.87},{.528,.216},{.543,.23},{.565,.23},
                {.571,.222},{.57,.215},{.56,.208},{.557,.201}},28,W)
        end},
        {"brass",function(d) rod(d,0,.375,0,.013,.054,gold,16) end}
    }
end
local function pull(d,x,y,z)
    at(d,x,y,z,math.pi/2,0,0,function()
        rod(d,0,.009,0,.018,.007,"#896037",8)
        rod(d,0,.02,0,.011,.015,gold,10,.014)
    end)
end
local function cabinet()
    return {
        {"oak",function(d)
            P.mark(d,"carcase")
            legs(d,.682,.137,.14,.02,.105,dark)
            pad(d,0,.15,0,1.6,.041,.422,.039,.008,"#DFBB99")
            pad(d,0,.521,0,1.6,.038,.422,.04,.008,W)
            box(d,0,.336,-.19,1.545,.333,.018,"#86674B")
            box(d,0,.316,.006,.536,.022,.357,"#CBAC8E")
            for _,i in sides do
                box(d,.771*i,.336,-.007,.035,.333,.379,W)
                box(d,.273*i,.336,-.002,.024,.333,.374,"#D4AD86")
                box(d,.52*i,.336,.176,.458,.307,.033,"#835736","y")
                P.mark(d,"reeded oak")
                for k=-8,8 do
                    local x=i*.52+k*.0267
                    local b=.182
                    local f=.211
                    local c=P.tone(W,.89+.085*math.sin(k*4+i))
                    -- Open ribs seat into the dark panel. Cap the exposed ends.
                    local function strip(l,z,r,u,col)
                        P.face(d,{l,.185,z},{r,.185,u},{r,.487,u},{l,.487,z},col,false,nil,nil,k*.26)
                    end
                    strip(x-.012,b,x-.009,f,P.tone(c,.68))
                    strip(x-.009,f,x+.009,f,c)
                    strip(x+.009,f,x+.012,b,P.tone(c,.84))
                    for _,y in {.185,.487} do
                        local l,r=if y==.185 then x-.012 else x+.012,if y==.185 then x+.012 else x-.012
                        P.face(d,{l,y,b},{r,y,b},{r,y,f},{l,y,f},c)
                    end
                end
            end
        end},
        {"brass",function(d)
            for _,i in sides do
                box(d,.321*i,.336,.222,.011,.133,.013,gold)
                for _,j in sides do box(d,.321*i,.336+j*.046,.212,.008,.009,.024,"#C69256") end
            end
        end},
        {"contents",function(d)
            pad(d,0,.362,.027,.42,.068,.249,.018,.005,"#292A27")
            box(d,-.04,.366,.154,.188,.014,.006,"#121719")
            box(d,-.119,.366,.158,.024,.003,.002,"#A2BFAC")
            for _,i in sides do
                at(d,i*.166,.363,.157,math.pi/2,0,0,function()
                    rod(d,0,0,0,.016,.018,"#988A73",10)
                end)
            end
            box(d,.069,.197,.024,.291,.053,.25,"#475955")
            box(d,.1,.242,.014,.314,.036,.257,"#D4BD8D")
            box(d,.083,.271,.012,.273,.022,.231,"#994F33")
        end}
    }
end
local spines={"#A85834","#DED4B4","#25454C","#B68549","#87977D","#903F31","#DDB88A","#283037","#BDCCC0"}
local function books(d,x,y,n,key)
    for i=1,n do
        local w=.023+.018*(.5+.5*math.cos(i*5.11+key))
        local h=.194+.076*(.5+.5*math.sin(i*1.73+key))
        local z=.098+.015*math.cos(i*1.55)
        local c=spines[(i*4+math.floor(i/3)+key)%#spines+1]
        box(d,x+w*.5,y+h*.5,z-.092,w-.001,h,.184,c)
        P.face(d,{x+.002,y+h+.0004,z-.18},{x+.002,y+h+.0004,z-.006},
            {x+w-.003,y+h+.0004,z-.006},{x+w-.003,y+h+.0004,z-.18},"#DAC8A5")
        for _,t in {if i%3==0 then .045 else .012,.169} do
            local k=if i%3==0 then .021 else .0037
            P.face(d,{x+.003,y+t,z+.0005},{x+w-.004,y+t,z+.0005},
                {x+w-.004,y+t+k,z+.0005},{x+.003,y+t+k,z+.0005},if i%2==0 then "#E4C887" else "#E4D3B3")
        end
        x+=w+.0004
    end
end
local function stack(d,x,y,c)
    for k=1,3 do
        at(d,x+(k%2)*.012,y+(k-.5)*.038,.015,0,if k==2 then -.061 else .02,0,function()
            box(d,0,0,0,.246,.038,.174,spines[k+c])
            box(d,0,0,.087,.224,.028,.002,"#DDCBAC")
        end)
    end
end
local function vase(d,x,y,z,r,h,c)
    turn(d,x,y,z,{{0,.6*r},{h*.07,.81*r},{h*.39,r},{h*.61,.95*r},
        {h*.82,.43*r},{h*.96,.36*r},{h,.41*r}},12,c)
    rod(d,x,y+h+.0006,z,.001,r*.31,"#3D3129",12)
end
local function bookcase()
    return {
        {"paint",function(d)
            P.mark(d,"painted stiles and inset doors")
            box(d,0,.046,0,.842,.092,.292,"#C2C1B8")
            box(d,0,.966,-.147,.844,1.748,.018,"#B5B6A8")
            for _,i in sides do
                box(d,i*.439,.97,0,.036,1.776,.333,W)
                box(d,.21*i,.321,.135,.414,.424,.027,"#EBEBE5")
                for _,j in sides do
                    box(d,.21*i+.188*j,.321,.157,.037,.423,.02,W)
                    box(d,.21*i,.321+j*.191,.157,.338,.041,.02,W)
                end
            end
        end},
        {"oak",function(d)
            pad(d,0,1.858,0,.945,.041,.36,.021,.006,W)
            for _,y in {.093,.547,.872,1.197,1.522} do
                box(d,0,y,.003,.842,.026,.301,"#EAC399")
            end
        end},
        {"brass",function(d)
            for _,i in sides do pull(d,i*.051,.393,.154) end
        end},
        {"contents",function(d)
            P.mark(d,"books and pots")
            books(d,-.412,.56,12,6) stack(d,.214,.56,3)
            books(d,.023,.885,12,3)
            vase(d,-.245,.885,.035,.085,.247,"#C47046")
            vase(d,-.091,.885,.047,.058,.16,"#CEC4A7")
            books(d,-.413,1.21,7,2) stack(d,-.041,1.21,5) books(d,.172,1.21,7,4)
            stack(d,.235,1.535,0) books(d,-.404,1.535,9,0)
            vase(d,.002,1.535,.026,.058,.175,"#739690")
        end}
    }
end
return {coffee_table=coffee,side_table=side,tv_cabinet=cabinet,bookshelf=bookcase}

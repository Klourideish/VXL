local P=require("./assets/ashcombe/parts")
local pad,turn,rod,box,at=P.pad,P.turn,P.rod,P.box,P.at
local H=math.pi/2
local W="#FFFFFF"
local ink="#212529"
local brass="#D9A962"
local function television()
    return {
        {"housing",function(d)
            P.mark(d,"bezel and service housing")
            at(d,0,.433,0,H,0,0,function()
                pad(d,0,0,0,1.228,.032,.703,.012,.003,ink)
                pad(d,0,-.039,.067,.824,.05,.489,.043,.012,"#242528")
            end)
            box(d,0,.088,.016,1.205,.011,.004,"#494848")
            box(d,0,.088,.0182,.037,.0035,.0006,"#A6A297")
            box(d,-.533,.088,.019,.004,.002,.001,"#D66B3E")
            P.mark(d,"forked feet")
            for _,i in {-1,1} do for _,j in {-1,1} do
                at(d,i*.438,.061,.068*j-.009,-j*.94,0,i*.418,function()
                    box(d,0,0,0,.028,.18,.015,"#2A2B2C","y")
                end)
                box(d,i*.46,.007,.128*j-.009,.048,.014,.036,ink)
            end end
        end},
        {"screen",function(d)
            P.face(d,{-.604,.099,.0166},{.604,.099,.0166},{.604,.774,.0166},{-.604,.774,.0166},W,false,1.208,.675)
        end}
    }
end
local function floorLamp()
    return {
        {"brass",function(d)
            turn(d,0,0,0,{{0,.147},{.009,.151},{.024,.148},{.031,.13},{.04,.095}},20,"#675137")
            rod(d,0,.046,0,.017,.037,brass,12)
            rod(d,0,.648,0,1.2,.012,"#BE9859",10)
            rod(d,0,.201,0,.269,.019,"#41423C",12)
            rod(d,0,.337,0,.012,.021,brass,12)
            turn(d,0,1.165,0,{{0,.013},{.011,.022},{.016,.017},{.079,.02},{.12,.032}},12,brass)
            rod(d,.063,1.206,0,.19,.0017,brass,5)
            rod(d,.063,1.103,0,.023,.006,brass,8)
            rod(d,0,1.589,0,.031,.012,brass,10)
        end},
        {"shade",function(d)
            turn(d,0,1.26,0,{{0,.217,.79},{.008,.217},{.307,.137},{.315,.137,.86}},64,W,.004)
        end}
    }
end
local function tableLamp()
    return {
        {"glaze",function(d)
            turn(d,0,0,0,{{0,.065,.65},{.012,.07},{.032,.102},{.071,.119},
                {.116,.12},{.162,.111},{.203,.087},{.239,.047},{.257,.038},{.27,.038}},32,W,.003)
        end},
        {"brass",function(d)
            rod(d,0,.274,0,.018,.041,brass,16)
            rod(d,0,.301,0,.052,.017,"#9A7844",10)
            rod(d,0,.531,0,.008,.018,brass,10)
        end},
        {"shade",function(d)
            turn(d,0,.314,0,{{0,.172,.74},{.008,.172},{.205,.149},{.213,.149,.8}},28,W)
        end}
    }
end
local function radiator()
    return {
        {"enamel",function(d)
            P.mark(d,"pressed panel and returns")
            box(d,0,.437,.061,1.188,.564,.078,"#BAD0D1")
            for _,i in {-1,1} do
                box(d,i*.591,.44,.079,.018,.586,.102,W)
                box(d,0,.44+i*.279,.121,1.184,.032,.022,W)
                box(d,i*.387,.449,.017,.051,.501,.034,"#A5A7A3")
            end
            for i=1,43 do
                local x=(i-22)*.02729
                local function run(l,z,r,u,c)
                    P.face(d,{x+l,.175,z},{x+r,.175,u},{x+r,.705,u},{x+l,.705,z},c)
                end
                run(-.01365,.101,-.009,.132,"#D1D1CB")
                run(-.009,.132,.009,.132,W)
                run(.009,.132,.01365,.101,"#E2E0DB")
            end
            P.mark(d,"flow and return")
            for _,i in {-1,1} do
                at(d,i*.62,.196,.065,0,0,H,function()
                    rod(d,0,0,0,.063,.012,"#908C82")
                end)
                rod(d,i*.648,.092,.065,.184,.008,"#AE7952")
                rod(d,i*.648,.196,.065,.044,.017,"#8F8F88",8)
                rod(d,i*.648,.216,.065,.018,.019,W)
            end
            turn(d,.648,.22,.065,{{0,.018},{.008,.021},{.015,.022,.46},{.024,.023},{.064,.022}},16,W,.002)
        end},
        {"vent",function(d)
            P.face(d,{-.583,.731,.023},{-.583,.731,.123},{.583,.731,.123},{.583,.731,.023},W,false,.1,1.166/54)
        end}
    }
end
return {tv=television,floor_lamp=floorLamp,table_lamp=tableLamp,radiator=radiator}

local P=require("./assets/ashcombe/parts")
local at,pad,box=P.at,P.pad,P.box
local H=math.pi/2
local W="#FFFFFF"
local function welt(d,x,y,z,w,h,l,r,c)
    pad(d,x,y,z,w,h,l,r,math.min(.049,h*.28),c,true,2)
end
local function back(d,x,y,z,w,h,thick,c,angle)
    at(d,x,y,z,H-angle,0,0,function()
        welt(d,0,0,0,w,thick,h,.083,c)
    end)
end
-- Loose cushions are separate from the upholstery for per-instance dressing.
local function toss(d,x,y,z,w,h,lean,tint)
    at(d,x,y,z,H-.29,lean*.58,lean,function()
        pad(d,0,0,0,w,.155,h,.082,.062,tint,true,3)
    end)
end
local function feet(d,x,z,y)
    for _,i in {-1,1} do for _,k in {-1,1} do
        at(d,x*i,y*.5,k*z,-k*.113,0,i*.112,function()
            P.leg(d,y,.026,.043,"#A67C61")
        end)
    end end
end
local function sofa()
    return {
        {"oak",function(d)
            feet(d,.908,.331,.135)
            pad(d,0,.141,-.014,2.085,.052,.82,.067,.008,"#CA9B70")
        end},
        {"cloth",function(d)
            P.mark(d,"upholstered platform")
            pad(d,0,.234,0,2.12,.155,.875,.08,.034,"#C7D5D2",true,2)
            pad(d,0,.511,-.37,2.086,.566,.164,.077,.038,"#CFDBDA",true,2)
            for _,k in {-1,1} do
                welt(d,k*.985,.401,.018,.18,.458,.868,.085,W)
            end
            P.mark(d,"three seats and loose backs")
            for i=-1,1 do
                local x=i*.596
                welt(d,x,.374,.085+i*.002,.592,.159,.733,.074,W)
                back(d,x,.648+math.sin(i*4)*.004,-.21,.598,.48,.187,W,.145+i*.019)
            end
        end},
        {"accent",function(d)
            toss(d,.673,.633,.015,.406,.391,.159,W)
            toss(d,-.526,.597,.122,.422,.284,-.084,"#DDBD94")
        end},
        {"stripe",function(d)
            toss(d,-.714,.656,-.01,.394,.432,-.213,W)
        end}
    }
end
local function chair()
    return {
        {"oak",function(d)
            P.mark(d,"raked oak frame")
            for _,i in {-1,1} do
                local x=i*.352
                for _,j in {-1,1} do
                    at(d,x,.32,j*.276,-j*.195,0,i*.059,function()
                        P.leg(d,.647,.022,.033,"#C99369")
                    end)
                end
                pad(d,x,.644,.022,.09,.048,.737,.043,.011,"#EBBD8E")
                box(d,x,.239,-.022,.044,.073,.625,"#D9A476")
            end
            box(d,0,.225,.276,.7,.083,.042,"#D0A075")
            box(d,0,.225,-.276,.7,.083,.042,"#D0A075")
            box(d,0,.597,-.31,.711,.053,.035,"#D3A877")
        end},
        {"cloth",function(d)
            P.mark(d,"seat and reclined back")
            welt(d,0,.346,.052,.656,.187,.72,.101,W)
            back(d,0,.629,-.253,.678,.654,.155,W,.24)
        end},
        {"stripe",function(d)
            toss(d,.002,.535,-.051,.484,.222,.023,W)
        end}
    }
end
return {sofa=sofa,armchair=chair}

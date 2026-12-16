return function(asset,part,box,joint,anchor,collider)
    local function trunk(h,d)
        part("taper","trunk","bark",0,h/2,0,d,h,d)
        collider(0,h/2,0,d*.81,h,d*.81)
        anchor("crown",0,h,0)
    end
    local function crown(x,y,z,w,h,mat)
        part("bud",mat,mat,x,y,z,w,h,w*.91)
    end
    asset("oak","Broadleaf tree")
    trunk(2.92,.524)
    for _,s in {-1,1} do part("taper","trunk","bark",s*.544,2.14,.09,.26,1.68,.25,nil,-s*.75) end
    crown(.12,3.961,-.18,3.18,2.82,"lime")
    crown(-.99,3.12,.12,2.18,2.02,"moss")
    crown(.987,3.257,.341,2.117,1.913,"moss")
    asset("fir","Fir tree")
    trunk(2.18,.371)
    for i,mat in {"spruce","moss","lime"} do
        part("cone",mat,mat,0,1.71+i*.80,0,3.28-i*.536,2.92-i*.211,3.28-i*.536)
    end
    asset("poplar","Poplar")
    trunk(1.859,.32)
    crown(0,3.236,0,1.855,4.367,"moss")
    asset("palm","Palm tree")
    trunk(3.634,.33)
    for i=1,7 do
        local a=i*math.pi*2/7
        part("leaf","fronds","moss",.704*math.sin(a),3.659,.704*math.cos(a),.74,1.987,.305,nil,0,1.35+.24*(i%2),a)
    end
    asset("bush","Shrub")
    crown(0,.53,0,1.11,1.06,"moss")
    crown(-.48,.35,.13,.762,.7,"lime") crown(.497,.413,.073,.827,.82,"lime")
    asset("hedge","Clipped hedge")
    part("chamfer","leaves","moss",0,.64,0,2,1.28,.686)
    asset("rock","Boulder")
    part("crag","stone","granite",0,.527,0,1.568,1.054,1.369)
    asset("scree","Rock cluster")
    for i,r in {.63,.37,.49} do
        part("crag","stone","granite",i*.617-1.19,r*.5,if i==2 then .31 else -.08,r*1.55,r,r*1.37,nil,0,0,i)
    end
    asset("grass","Grass tuft")
    for i=-2,2 do
        part("leaf","blades","lime",i*.071,.139,.08*(i%2),.081,.371-.035*math.abs(i),.045,nil,-i*.349,0,i*.781)
    end
    asset("flower","Daisy")
    box("stem","moss",0,.215,0,.024,.43,.024)
    for i=1,6 do
        local a=i*math.pi/3
        part("leaf","petals","whitewash",.095*math.sin(a),.443,.095*math.cos(a),.112,.18,.047,nil,0,1.227,a)
    end
    part("bud","pollen","sun",0,.478,0,.146,.119,.146)
    asset("tulip","Tulip")
    box("stem","moss",0,.275,0,.026,.55,.026)
    part("bud","flower","poppy",0,.602,0,.204,.274,.196)
    for _,s in {-1,1} do part("leaf","leaf","lime",s*.082,.26,0,.101,.338,.055,nil,-s*.577) end
    asset("fern","Fern")
    for i=1,8 do
        local t=i*math.pi/4
        part("leaf","leaf","moss",.214*math.sin(t),.223,.214*math.cos(t),.275,.692,.075,nil,0,.78+.21*(i%2),t)
    end
    asset("log","Fallen log")
    part("post","bark","bark",0,.251,0,.502,.502,2.13,nil,0,0,math.pi/2)
    for _,s in {-1,1} do part("post","heart","maple",s*1.069,.251,0,.415,.415,.008,nil,0,0,math.pi/2) end
    asset("stump","Tree stump")
    part("taper","bark","bark",0,.292,0,.825,.584,.825)
    part("post","heart","maple",0,.587,0,.455,.455,.006,nil,0,math.pi/2)
    asset("mushroom","Toadstool")
    part("taper","stem","chalk",0,.145,0,.116,.29,.116)
    part("bud","cap","poppy",0,.303,0,.391,.173,.391)
end

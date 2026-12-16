-- One-button timing game. No modules, custom assets or world service.
local s={tick=0,t=0,score=0,flash=0,hit=false,x=0}
local function update(dt)
    s.tick+=1 s.t+=dt
    s.x=640+433*math.sin(s.t*1.68)
    s.flash=math.max(0,s.flash-dt)
    if vxl.pressed(1,"a") and s.flash==0 then
        s.hit=math.abs(s.x-640)<62
        s.score=if s.hit then s.score+1 else 0
        s.flash=.49
    end
end
local function draw()
    vxl.clear("#FFDCAB")
    vxl.circle(951,309,154,"#FF9864")
    for i=1,3 do
        local color=({"#81C4C0","#327E91","#164759"})[i]
        local y=338+i*59
        vxl.rect(0,y,1280,720-y,color)
        for j=-1,16 do vxl.circle(j*82,y+9*math.sin(s.t*i+j*.73),58,color) end
    end
    vxl.text("B U O Y",640,114,27,"#173F4C","center")
    vxl.text(tostring(s.score),640,224,96,"#173F4C","center")
    local y=453+7*math.sin(s.t*3)
    for _,x in {578,702} do
        vxl.rect(x-4,313,8,192,"#FFF5E0",4)
        vxl.circle(x,315,10,"#FFF5E0")
    end
    local c=if s.hit and s.flash>0 then "#ACE979" else "#FB6948"
    vxl.circle(s.x,y,36,c)
    vxl.rect(s.x-24,y-58,48,55,c,12)
    vxl.rect(s.x-24,y-38,48,17,"#FFFADF")
    vxl.rect(s.x-5,y-80,10,28,"#193B48",5)
    vxl.circle(s.x,y-81,8,"#FFE688")
    vxl.text(if s.flash==0 then "Press Z between the posts" elseif s.hit then "Perfect!" else "Try again",640,642,26,"#FFF6DF","center")
end
return {state=s,draw=draw,update=update}

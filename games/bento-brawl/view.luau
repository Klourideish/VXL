local S=require("spatial-render")
local R=require("./robots")
local E=require("./effects")
local A=require("./arena")
local cast=require("./cast")
local V={}
local sin,cos=math.sin,math.cos
local sun={profile="balanced",exposure=1.16,sky="#FFF9FF",skyIntensity=.69,ground="#FFCBDB",groundIntensity=.46,
    sun={direction={.55,.93,.41},color="#FFF1DB",intensity=1.54}}
-- Fit the highest airborne helmet and closest rim between the two HUD rails.
function V.follow(s)
    local up,down=.223,.239
    for _,a in s.fighters do
        if a.out>0 then continue end
        local top=math.atan2(16-a.y-(a.id==3 and 3.99 or 3.57),20-a.z)
        up=math.max(up,math.tan(.7175-top))
    end
    local focal=math.min(1090,532/(up+down))
    local pan=(up-down)*focal*.5+24
    s.focal+=(focal-s.focal)*(focal<s.focal and .18 or .071)
    s.pan+=(pan-s.pan)*.158
end
function V.fight(s)
    local t=s.time
    vxl.clear("#6ACEE5")
    vxl.path_gradient("M0 0 H1280 V720 H0Z","#FFBE9C","#FFE5B9",640,0,640,197)
    vxl.path_gradient("M0 197H1280V720H0Z","#FFE5B9","#6BD9F5",640,197,640,560)
    local cam={eye={0,16,20},forward={0,-17.45,-20},focal=s.focal,shift_x=s.shake*cos(t*2.61),shift_y=s.pan+s.shake*sin(t*1.74),near=.1,far=70,lighting=sun,
        fog_start=27,fog_end=49,fog_color="#FFE6DC",fog_amount=.55,lights=E.lights()}
    local marks={}
    S.view(0,0,1280,720,cam,function(view)
        A.counter(t)
        for i,p in s.plates do
            S.draw(A.plate,{x=p.x,z=p.z,y=.02},{light=.6})
            if p.cd==0 then
                A.snack(p.food,p.x,.764+.104*sin(t*.109+i),p.z,t*.038+i,.14,1.06)
                A.shadowAt(p.x,p.z,.571,.185)
            end
        end
        for _,a in s.fighters do
            if a.out>0 then
                if a.out>43 then R[a.id].actor:draw() end
                continue
            end
            local bot=R[a.id]
            local c=cast[a.id]
            A.shadowAt(a.x,a.z,1.29-a.y*.106,.152)
            if a.human or a.shield>0 then
                S.draw(A.hoop,{x=a.x,z=a.z,y=.148},{color=a.shield>0 and "#9FFFF9" or c.ink})
            end
            bot.actor:draw()
            if a.food>0 then
                local p=bot.points.tray
                A.snack(a.food,p[1],p[2],p[3],a.yaw,.07,.786)
            end
            local x,y=view:project(a.x,a.y+3.61,a.z)
            marks[a.seat]={x=x,y=y}
        end
        for _,q in s.shots do
            A.snack(q.food,q.x,q.y,q.z,t*.22,t*.24,1.19)
            A.shadowAt(q.x,q.z,.57,.168)
        end
        E.draw(cam)
    end)
    return marks
end
return V

local FX=require("visual-effects")
local S=require("spatial-render")
local R=require("./robots")
local cast=require("./cast")
local E={}
local frame=FX.frame({limit=540,transparent=540,lights=6})
local kit,live
local impact=FX.define({
    {kind="flash",life=.105,color="#FFFCA6",size=.86},
    {kind="ring",life=.24,color="#FFFABC",size=1.24},
    {kind="sparks",life=.34,size=.115,length=.062,count=13,speed=10,depth=5,color="#FFE141",acceleration={0,-13,0}},
    {kind="light",life=.19,intensity=3,size=4,color="#FF944A"},
})
local recipes={
    hit=impact,
    out=FX.define({
        {effect=impact},
        {kind="smoke",life=.62,count=9,speed=5,depth=3,size=.58,velocity={0,2,0},color="#FFF1F5"},
        {kind="debris",life=.89,count=19,speed=8,depth=8,size=.114,velocity={0,4,0},acceleration={0,-13,0},spin=9,color="#FF6441"},
        {kind="debris",life=.94,count=19,speed=9,depth=7,size=.123,velocity={0,3,0},acceleration={0,-12,0},spin=-8,color="#FFEB58"},
    }),
    boost=FX.define({
        {kind="ring",life=.31,size=1.32,horizontal=true,color="#AAFAFF"},
        {kind="smoke",life=.46,count=7,size=.216,depth=4,speed=3,velocity={0,1,0},color="#D9FCFF"},
    }),
    land=FX.define({{kind="shockwave",life=.23,size=.98,horizontal=true,color="#FFFFFF",alpha={{0,.6},{1,0}}}}),
    pickup=FX.define({{kind="sparks",life=.38,count=8,size=.069,speed=4,depth=3,velocity={0,3,0},color="#FFED64"}}),
    ["return"]=impact,
    crumb=FX.define({{kind="debris",life=.33,count=7,speed=4,depth=3,size=.104,color="#FFEFBD",spin=5}}),
}
function E.reset()
    if not kit then kit=FX.geometry(S) end
    frame:reset()
    live={}
    for i=1,4 do R[i].history:clear() end
end
function E.step(s)
    local t=s.time
    frame:reset()
    for _,e in s.events do
        if recipes[e.key] then
            local lift=(e.key=="hit" or e.key=="out") and 1.25 or .18
            if #live>=32 then table.remove(live,1) end
            table.insert(live,{key=e.key,time=t,origin={e.x,e.y+lift,e.z},seed=t*73+#live})
        end
    end
    for j=#live,1,-1 do
        local e=live[j]
        local age=(t-e.time)/60
        if age>recipes[e.key].duration then table.remove(live,j)
        else frame:sample(recipes[e.key],age,e) end
    end
    for _,a in s.fighters do
        if a.out>0 then continue end
        local bot=R[a.id]
        for _,tag in {"port","star"} do
            local pts={}
            for k=30,0,-2 do
                local p=bot.history:at(tag,t-k)
                if p then table.insert(pts,{p[1],math.max(.119,p[2]-.04+k*.008),p[3]}) end
            end
            if #pts>1 then
                frame:trail(pts,.25,cast[a.id].ink,.91)
                frame:trail(pts,.099,"#FFFBD4",.97)
            end
        end
        if a.dash>0 then frame:light(bot.points.port,cast[a.id].ink,1.88,3.4) end
    end
    for _,q in s.shots do
        local pts={}
        for k=math.min(q.age,7),0,-1 do
            local u=k/60
            table.insert(pts,{q.x-q.vx*u,q.y-q.vy*u-8*u*u,q.z-q.vz*u})
        end
        frame:trail(pts,.44,cast[s.fighters[q.owner].id].ink,.88)
        frame:trail(pts,.225,"#FFF598",.97)
    end
    s.fxPeak=frame.peak
    s.fxDrops+=frame.dropped
end
function E.draw(cam) frame:draw3d(S,kit,{forward=cam.forward}) end
function E.lights() return frame.lights end
return E

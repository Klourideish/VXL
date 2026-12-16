local G=require("./match")
local R=require("./robots")
local A=require("./arena")
local V=require("./view")
local HUD=require("./hud")
local E=require("./effects")
local L=require("./lobby")
local Shop=require("./shop")
local sound=require("./sound")
local cast=require("./cast")
local audit=require("./audit")
local s=state or {p1=1,p2=0,tick=0,fxDrops=0,music=true}
local ready=false
local function pose()
    if s.phase=="pick" or s.phase=="win" then L.pose(s) return end
    for _,a in s.fighters do R.pose(a,s.phase=="ready" and s.clock-108 or s.time) end
    if s.audits then audit(s) end
    E.step(s)
end
local function reset(phase)
    G.start(s)
    s.phase=phase
    s.fxDrops=0
    s.message="" s.banner=0 s.shake=0 s.focal=1090 s.pan=11
    E.reset()
end
local job=coroutine.create(function()
    sound.prepare()
    R.warm()
    A.warm()
    if not s.phase then reset("pick") else E.reset() s.events={} end
    pose()
    s.bake={meshes=Shop.count,hits=Shop.hits,bytes=Shop.bytes,triangles=Shop.triangles}
    ready=true
end)
local function prepare()
    local ok,e=coroutine.resume(job)
    if not ok then error(e,0) end
    return ready
end
local function draw()
    if not ready then
        vxl.clear("#1E183B")
        vxl.text("Packing lunch...",640,380,27,"#FFF1D7","center")
        return
    end
    if s.phase=="pick" or s.phase=="win" then L.draw(s) else HUD.draw(s,V.fight(s)) end
end
local function turn(i,dir,avoid)
    repeat i=(i+dir-1)%4+1 until i~=avoid
    return i
end
local press=vxl.pressed
local function choose()
    local before,second=s.p1,s.p2
    if s.p2==0 then
        if press(2,"a") or press(2,"start") then s.p2=turn(s.p1,1,s.p1) end
    elseif press(2,"b") or press(2,"select") then s.p2=0 end
    for i=1,2 do
        local d=(press(i,"right") and 1 or 0)-(press(i,"left") and 1 or 0)
        if d~=0 then
            if i==1 then s.p1=turn(s.p1,d,s.p2)
            elseif s.p2>0 then s.p2=turn(s.p2,d,s.p1) end
        end
    end
    if s.p1~=before then sound.play(s,"chirp"..s.p1,.57) end
    if s.p2~=second and s.p2>0 then sound.play(s,"chirp"..s.p2,.57) end
    if press(1,"a") or press(1,"start") then reset("ready") end
end
local function update()
    s.tick+=1
    s.clock+=1
    s.events={}
    if press(1,"y") then s.music=not s.music end
    if s.phase=="pick" then choose()
    elseif s.phase=="ready" then
        if s.clock>=108 then s.phase="fight" s.clock=0 end
    elseif s.phase=="paused" then
        if press(1,"select") or press(1,"b") then reset("pick")
        elseif press(1,"start") or press(1,"a") then s.phase="fight" end
        sound.update(s)
        if s.phase=="pick" then pose() end
        return
    elseif s.phase=="win" then
        if s.clock>23 then
            if press(1,"b") or press(1,"select") then reset("pick")
            elseif press(1,"start") or press(1,"a") then reset("ready") end
        end
    elseif press(1,"start") then s.phase="paused" return
    else
        G.update(s)
        s.shake*=.76 s.banner=math.max(0,s.banner-1)
        for _,e in s.events do
            if e.key=="hit" then s.shake=4.9
            elseif e.key=="out" then
                local who=s.fighters[e.data]
                s.shake=8 s.message=who and cast[who.id].name.." SCORES!" or "OUT!" s.banner=49
            elseif e.key=="return" and s.banner<20 then s.message="RETURN!" s.banner=24 end
        end
        V.follow(s)
    end
    sound.update(s)
    pose()
end
local function benchmark(seed)
    if seed==33 then s.audits={} else sound.record(s) end
end
return {state=s,prepare=prepare,draw=draw,update=update,benchmark=benchmark}

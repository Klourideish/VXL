local S=require("spatial-render")
local R=require("./robots")
local D=require("./letter")
local cast=require("./cast")
local H={}
local ink,paper,gold,green="#1E183B","#FFF6D8","#FFDC36","#73FDE4"
local sin,cos=math.sin,math.cos
-- The tiny live cameras use exactly the same committed actors as the main view.
local function monitor(a,x,y)
    local b=R[a.id]
    local m=b.snapshot.parts.dome.model
    local dx,dz=sin(a.yaw),cos(a.yaw)
    local cam={eye={m[13]+dx*5,m[14]+1,m[15]+dz*5},forward={-dx,-.18,-dz},
        orthographic=2.218,near=.1,far=10,shading="conventional",light_dir={dx,.5,dz},light_intensity=1.11}
    S.view(x,y,85,68,cam,function() b.actor:draw() end)
end
local function score(a,x)
    local c=cast[a.id]
    vxl.rect(x,13,249,79,ink,17)
    vxl.rect(x+4,17,85,70,c.ink,14)
    if a.out>0 then
        D.word("OUT",x+47,43,20,ink)
        vxl.rect(x+11,66,70*(1-a.out/93),6,ink,3)
    else monitor(a,x+4,18) end
    D.word(c.name,x+151,37,20,paper)
    vxl.rect(x+207,23,33,26,c.ink,7)
    if a.human then D.word("P"..a.seat,x+223,36,14,ink)
    else D.word("CPU",x+223,36,10,ink) end
    for j=1,5 do
        local xx=x+j*27+73
        vxl.rect(xx,56,23,11,j<=a.score and gold or "#534D70",4)
    end
    vxl.rect(x+100,74,132,6,"#4B4666",3)
    if a.cool<c.cool then vxl.rect(x+100,74,132*(c.cool-a.cool)/c.cool,6,a.cool==0 and green or "#309CBB",3) end
end
local function labels(s,marks)
    for i,a in s.fighters do
        if a.out>0 or not marks[i] then continue end
        local m=marks[i]
        local x,y=m.x,math.max(m.y-(a.id==3 and 13 or 0),a.human and 128 or 106)
        if a.human then
            vxl.rect(x-24,y-15,48,29,ink,9)
            vxl.polygon({x-9,y+11,x+9,y+11,x,y+21},ink)
            D.word("P"..i,x,y-1,16,paper)
        end
        if a.heat>0 then
            local yy=a.human and math.max(103,y-23) or y
            local col=({"#FFE55A","#FFB336","#FF7537","#FF4A3D","#FB2E76"})[a.heat]
            vxl.rect(x-21,yy-5,42,11,ink,5)
            for j=1,a.heat do vxl.rect(x-24+j*7,yy-2,6,5,col,1) end
        end
    end
end
local function prompt(x,key,label)
    local w=key=="ARROWS" and 99 or 36
    vxl.rect(x,678,w,30,paper,7)
    D.word(key,x+w*.5,693,15,ink)
    vxl.text(label,x+w+10,700,20,paper)
end
local function prompts(s)
    vxl.rect(0,667,1280,53,ink)
    if s.p2==0 then
        prompt(45,"ARROWS","Move")
        prompt(255,"Z","Punch / return")
        prompt(477,"X","Throw")
        prompt(625,"C","Boost")
        vxl.text("Cross a plate to reload",994,700,19,green,"right")
        vxl.text("Enter   Pause",1232,700,19,paper,"right")
    else
        D.word("P1",74,693,20,gold)
        vxl.text("Arrows     Z punch     X throw     C boost",115,700,20,paper)
        D.word("P2",701,693,20,gold)
        vxl.text("WASD     F punch     G throw     H boost",745,700,20,paper)
    end
end
function H.draw(s,marks)
    labels(s,marks)
    for i,a in s.fighters do score(a,({20,280,751,1011})[i]) end
    vxl.rect(542,13,196,79,ink,17)
    D.word("RING OUT",640,37,20,paper)
    D.word("FIRST TO 5",640,69,19,gold)
    prompts(s)
    if s.phase=="ready" then
        local n=3-math.floor(s.clock/36)
        D.badge(tostring(n),640,303,112+math.max(0,14-s.clock%36)*2,gold)
        vxl.rect(384,411,512,53,ink,20)
        vxl.text("Knock rivals off the platter to score!",640,446,25,paper,"center")
    elseif s.phase=="paused" then
        vxl.rect(0,0,1280,720,"#140B30A8")
        vxl.rect(274,123,732,474,ink,32)
        D.word("PAUSED",640,199,45,gold)
        vxl.text("Knock a rival over the edge for a point.",640,276,25,paper,"center")
        vxl.text("More heat above a bot means it flies farther.",640,313,24,paper,"center")
        vxl.text("Grab food from plates. Punch flying food to send it back.",640,352,23,paper,"center")
        vxl.text("Boost into a punch for extra power. The mint bar refills.",640,390,23,paper,"center")
        vxl.text("Pad    A punch     B throw     X boost     Start pause",640,443,21,green,"center")
        vxl.text("V / Y    Music "..(s.music and "on" or "off"),640,481,21,green,"center")
        D.word("ENTER   RESUME",487,542,22,gold)
        D.word("X   PICK BOT",831,542,22,paper)
    elseif s.banner>0 then
        D.badge(s.message,640,610,math.min(32,15+s.banner*2),gold)
    elseif s.time<27 then
        D.badge("BRAWL!",640,300,61+math.min(8,s.time)*2,gold)
    end
end
return H

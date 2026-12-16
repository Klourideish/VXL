local V=require("spatial-render")
local A=require("./arena")
local R=require("./robots")
local D=require("./letter")
local cast=require("./cast")
local L={}
local sin,cos,pi=math.sin,math.cos,math.pi
local ink,cream,yellow,red="#1E183B","#FFF6D8","#FFDC36","#F54238"
local function star(x,y,r,c,angle)
    vxl.push()
    vxl.translate(x,y)
    vxl.rotate(angle or 0)
    vxl.scale(r/20)
    vxl.path("M0 -25 Q3 -3 19 0 Q3 3 0 25 Q-3 3 -19 0 Q-3 -3 0 -25Z",c)
    vxl.pop()
end
local function sky(t)
    vxl.clear("#25C6C8")
    vxl.path_gradient("M0 0H1280V720H0Z","#039FBE","#90F5DC",0,0,0,550)
    for i=0,23 do
        local a=i*pi/12+.021*sin(t*.016)
        vxl.polygon({640,459,640+cos(a)*912,459+sin(a)*912,640+cos(a+.125)*912,459+sin(a+.125)*912},"#C2FFEA32")
    end
    for i=0,13 do
        local x=i*103+22*sin(t*.008+i)
        local y=492+cos(i*1.13)*37
        vxl.circle(x,y,108+sin(i*4)*27,"#C3FBDA")
    end
    for i=0,19 do
        local x=i*72+12*cos(t*.017+i)
        local y=524+sin(i*1.37)*28
        vxl.circle(x,y,78+cos(i*2)*22,cream)
    end
    vxl.rect(0,526,1280,194,cream)
    for i=1,44 do
        local x=(i*397)%1274
        local y=418-(i*317+t*.52)%447
        if y<220 or x<58 or x>1230 then
            star(x,y,6+4*sin(t*.051+i),i%3==0 and yellow or "#FFFEDE",sin(i)*.35)
        end
    end
end
local function logo(t)
    vxl.push()
    vxl.translate(640,84+sin(t*.053)*2.5)
    vxl.rotate(-.045)
    for _,u in {-1,1} do
        vxl.push() vxl.scale(u,1)
        for j=1,3 do vxl.polygon({313,-48+j*25,495-24*j,-72+j*24,461-24*j,-49+j*24,319,-23+j*25},j==1 and yellow or cream) end
        vxl.pop()
    end
    local function line(dx,dy,l,r,stroke)
        D.word("BENTO",-205+dx,dy,83,l,stroke,.084)
        D.word("BRAWL",192+dx,dy,83,r,stroke,.084)
    end
    line(0,9,cream,cream,30)
    line(0,0,cream,cream,30)
    line(0,10,ink,ink,21)
    line(0,0,ink,ink,21)
    line(0,5,"#D9A24C","#E85D26")
    line(0,0,"#FFFFFF",yellow)
    star(-368,-44,17,"#FFFFFF",.19)
    star(357,30,16,"#FFFFFF",.27)
    vxl.pop()
end
local function place(id) return (2.5-id)*3.19 end
function L.pose(s)
    for _,a in s.fighters do
        local id=a.id
        local chosen=id==s.p1 or id==s.p2
        local front=s.phase=="win" and a.seat==s.winner
        if not front and s.phase=="win" then continue end
        local heights={1.021,.992,.915,.984}
        local x=place(id)
        local k=heights[id]
        R.pose(a,s.tick,{x=front and 0 or x,y=front and -.31 or (chosen and .134 or .065),z=0,
            yaw=front and .22*sin(s.tick*.034) or -x*.063,scale=front and k*1.146 or (chosen and k or k*.868),win=front})
    end
end
local light={profile="balanced",exposure=1.22,sky="#FFFEFF",skyIntensity=.71,ground="#FFDAFC",groundIntensity=.46,
    sun={direction={.52,.89,.56},color="#FFF3DC",intensity=1.6}}
local function stage(s,win)
    local t=s.tick
    V.view(0,0,1280,720,{eye={0,4.26,16},forward={0,-2.87,-16},orthographic=7.84,near=.1,far=40,
        lighting=light,lights={{position={-2,4,-4},range=13,color="#B6F9FF",intensity=3}}},function()
        for i,c in cast do
            local chosen=s.p1==i or s.p2==i
            if not win or s.fighters[s.winner].id==i then
                local x=win and 0 or place(i)
                local size=win and 1.21 or (chosen and 1.045 or .94)
                local height=win and -.49 or -.08
                V.draw(A.pad,{x=x,y=height,sx=size,sz=size},{color=c.ink,light=.46})
                A.shadowAt(x,0,size*1.1,height+.024)
                if chosen or win then
                    local r=1.4*size
                    V.draw(A.hoop,{x=x,y=height+.088,sx=r,sz=r},{color=yellow})
                end
                R[i].actor:draw()
            end
        end
        for _,u in {-1,1} do
            A.snack(u==1 and 1 or 4,u*5.92,4.25+.11*sin(t*.054+u),-.43,-u*.48,-u*.46,1.158,.32)
            A.snack(u==1 and 2 or 3,u*5.029,4.796+.068*cos(t*.043+u),-.46,.31,u*.57,.62,.38)
        end
    end)
end
local function bar(x,y,w,h,c)
    vxl.rect(x-w/2-4,y-h/2-3,w+8,h+10,ink,16)
    vxl.rect(x-w/2,y-h/2,w,h,c,13)
end
function L.draw(s)
    local t=s.tick
    sky(t)
    if s.phase=="win" then
        local a=s.fighters[s.winner]
        stage(s,true)
        D.badge(cast[a.id].name.." WINS!",640,72,65,yellow)
        for i=0,66 do
            local x=(i*307+42*sin(t*.036+i))%1280
            local y=(i*173+t*(1.6+(i%3)*.3))%760-24
            vxl.push() vxl.translate(x,y) vxl.rotate(t*.04+i) vxl.rect(-4,-7,8,14,cast[i%4+1].ink) vxl.pop()
        end
        for i,k in s.fighters do
            local x=i%2==1 and 225 or 1055
            local y=i>2 and 398 or 285
            bar(x,y,268,70,cast[k.id].ink)
            D.word(cast[k.id].name,x-37,y,30,ink)
            vxl.circle(x+87,y,28,ink)
            vxl.text(tostring(k.score),x+87,y+12,36,cream,"center")
            D.badge(k.human and "P"..i or "CPU",x-96,y-36,16,cream)
        end
        vxl.rect(0,583,1280,137,ink)
        vxl.text(cast[a.id].motto,640,617,23,cream,"center")
        D.word("ENTER   REMATCH",420,668,28,yellow)
        D.word("X   PICK BOT",878,668,28,cream)
        return
    end
    stage(s,false)
    logo(t)
    for i,c in cast do
        local x=640-place(i)*720/7.84
        local selected=s.p1==i or s.p2==i
        if selected then
            for _,u in {-1,1} do
                star(x+126*u,289+cos(t*.074+u)*15,13+sin(t*.066)*4,cream,u*.2)
            end
        end
        bar(x,536,selected and 232 or 197,45,selected and yellow or ink)
        if selected then
            vxl.rect(x-111,518,55,36,ink,10)
            D.word(i==s.p1 and "P1" or "P2",x-83,536,20,yellow)
        end
        D.word(c.name,x+(selected and 24 or 0),536,27,selected and ink or cream)
        vxl.text(c.trait.." "..c.species,x,589,21,ink,"center")
    end
    vxl.rect(0,610,1280,110,ink)
    vxl.rect(0,610,1280,6,"#EF5140")
    D.word("PICK YOUR BOT",238,652,22,cream)
    vxl.text("Left / Right",238,691,21,"#98EADC","center")
    bar(640,665,344,62,yellow)
    vxl.rect(486,645,126,40,ink,10)
    D.word("ENTER",549,665,19,cream)
    D.word("FIGHT!",702,665,28,ink)
    D.word(s.p2==0 and "P2   JOIN" or "P2   PICK",1040,652,22,cream)
    vxl.text(s.p2==0 and "Press F or A on pad 2" or "A / D     G to leave",1040,691,21,"#98EADC","center")
end
return L

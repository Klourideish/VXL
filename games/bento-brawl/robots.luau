-- Local +Z is the face. The chassis pivots at belt level. One unit is a glove diameter.
local Kit=require("pose-kit")
local Motion=require("motion")
local K=require("spatial-surface")
local C=require("spatial-construction")
local Shop=require("./shop")
local cast=require("./cast")
local R={}
local white,ink,slate,gold,pink="#FFFAE8","#171837","#414876","#FFD442","#FF7095"
local cos,sin,pi,abs=math.cos,math.sin,math.pi,math.abs
local sides={-1,1}
local tags={"port","star"}
local function build(name,recipe) return Shop.make("robots",name,recipe) end
local function face(b,c)
    b:oval(c.trim,0,-.045,-.055,.986,.693,.759,32,.54)
    b:oval(c.paint,0,.02,0,.995,.701,.75,36,.55)
    -- Raised ivory lip and smoked faceplate.
    b:oval(white,0,-.008,.412,.926,.61,.427,32,.52)
    b:oval("#343566",0,-.014,.51,.844,.529,.37,32,.55)
    b:oval("#111631",0,-.017,.558,.802,.485,.35,36,.58)
    b:oval("#313559",0,-.02,-.743,.59,.316,.057,24,.59)
    b:oval(c.trim,0,-.02,-.758,.564,.287,.058,24,.59)
    for _,u in sides do
        local side={u,0,0}
        b:disc(ink,{u*.91,0,0},side,.382,.133,24)
        b:disc(white,{u*1.014,0,0},side,.32,.12,24)
        b:disc(c.paint,{u*1.097,0,0},side,.246,.083,24)
        b:disc(c.trim,{u*1.167,0,0},side,.137,.022,24)
        b:disc(gold,{u*1.18,0,0},side,.073,.024,16)
        b:oval(white,u*.68,.456,.617,.084,.036,.033,12)
    end
    for i=-1,1 do
        b:oval(ink,i*.197,-.018,-.82,.058,.164,.019,12,.52)
        b:oval(i==0 and gold or white,i*.197,-.006,-.833,.037,.124,.012,12,.57)
    end
    -- Thin specular dashes, individually inset status lamps.
    b:oval("#596490",.464,.342,.875,.091,.019,.014,12)
    b:oval("#596490",.316,.358,.892,.029,.018,.014,10)
    b:oval(white,.06,.662,.4,.21,.022,.037,16)
    if c.species=="cat" then
        for _,u in sides do
            for i=1,2 do
                local y=-.172-i*.091
                b:rod(gold,{u*.708,y,.758},{u*.875,y-.028,.664},.027,8)
            end
        end
    elseif c.species=="panda" then
        for j=0,4 do
            local t=j*pi*.4
            b:oval(pink,.691+sin(t)*.16,.467+cos(t)*.16,.618,.114,.12,.098,14)
        end
        b:oval(gold,.691,.467,.718,.092,.092,.071,12)
    elseif c.species=="bunny" then
        for i=0,2 do b:rod(white,{-.53+i*.155,.539,.639},{-.46+i*.155,.64,.494},.045,8) end
    end
end
local function ear(b,c)
    if c.species=="cat" then
        b:turn(c.trim,{0,0,0},K.Y,{{0,0},{0,.335},{.15,.343,c.paint},{.48,.178,c.paint},{.64,.073,c.paint},{.664,0}},20)
        b:turn("#FFB487",{0,.145,.151},K.Y,{{0,0},{0,.197},{.18,.122},{.37,0}},16)
    elseif c.species=="frog" then
        b:oval(c.paint,0,.149,0,.347,.354,.34,24)
        b:disc(white,{0,.179,.191},K.Z,.242,.116,24)
        b:disc(ink,{0,.182,.294},K.Z,.135,.033,16)
        b:disc(gold,{0,.182,.326},K.Z,.069,.014,12)
    elseif c.species=="bunny" then
        b:oval(ink,0,.049,0,.22,.22,.202,18)
        b:oval(c.paint,0,.572,0,.264,.613,.196,24,.69)
        b:oval(white,0,.599,.095,.19,.48,.141,20,.69)
        b:oval("#FF856B",0,.605,.184,.112,.403,.092,20,.72)
        b:oval(c.trim,0,.124,0,.265,.081,.2,16,.5)
    else
        b:disc(ink,{0,.146,-.191},K.Z,.381,.35,28)
        b:disc(c.trim,{0,.146,.154},K.Z,.273,.05,24)
        b:disc(pink,{0,.146,.203},K.Z,.182,.03,20)
    end
end
local function body(b,c)
    b:oval(ink,0,0,0,.557,.559,.44,20,.68)
    b:oval(white,0,.071,.059,.604,.463,.477,24,.68)
    b:oval(c.trim,0,-.266,-.023,.547,.147,.467,20,.6)
    b:oval(c.paint,0,.368,0,.632,.129,.518,20,.65)
    b:oval(c.paint,0,.027,-.421,.459,.423,.229,20,.59)
    b:oval(ink,0,.026,-.589,.36,.286,.099,20,.56)
    for i=-1,1 do b:oval(gold,0,i*.124+.026,-.684,.231,.034,.024,12,.6) end
    b:disc(ink,{0,.053,.481},K.Z,.232,.106,24)
    b:disc(gold,{0,.053,.577},K.Z,.169,.043,24)
    b:oval(white,.038,.1,.622,.059,.051,.014,10)
    for _,u in sides do
        b:disc(slate,{.44*u,.12,0},{u,0,0},.235,.25,16)
        b:oval(ink,u*.311,-.424,0,.18,.232,.185,16)
    end
end
local function glove(b,c)
    b:disc(ink,{0,0,-.465},K.Z,.295,.288,24)
    b:disc(white,{0,0,-.418},K.Z,.339,.16,24)
    b:disc(gold,{0,0,-.313},K.Z,.351,.057,24)
    b:oval(c.trim,0,-.039,0,.425,.412,.41,24,.7)
    b:oval(c.paint,0,.047,.044,.437,.407,.415,24,.69)
    b:oval(c.paint,-.322,-.18,.007,.199,.208,.258,16,.78)
    b:oval("#FFEDD2",.089,.383,.272,.108,.033,.032,14)
    b:oval("#FFEDD2",.244,.337,.304,.043,.041,.027,12)
    b:oval(c.trim,0,-.03,.448,.168,.108,.029,16)
    for i=-1,1 do b:oval(c.trim,.134*i,.115-.025*abs(i),.449,.052,.053,.022,10) end
end
local function boot(b,c)
    b:disc(ink,{0,.07,0},K.Y,.149,.306,14)
    b:oval(c.trim,0,-.016,.03,.294,.223,.39,18,.65)
    b:oval(c.paint,0,.046,.036,.296,.221,.4,20,.65)
    b:oval(white,0,.062,.293,.258,.146,.199,18,.65)
    b:disc(ink,{0,-.249,0},K.Y,.254,.132,20)
    b:disc(gold,{0,-.283,0},K.Y,.218,.074,20)
    b:disc(ink,{0,-.304,0},K.Y,.167,.043,18)
end
local function piston(b)
    b:disc(ink,{0,0,0},K.Z,.134,1,12)
    for i=1,5 do b:disc(slate,{0,0,i*.151},K.Z,.154,.077,14) end
end
local function eyes(b,expression)
    local function line(x,y,w,h,r)
        Shop.stripe(b,"#FFFFFF",{x,y,0},{w,h,0},r)
    end
    if expression=="ouch" then
        line(-.119,-.12,.119,.12,.048) line(.119,-.12,-.119,.12,.048)
    elseif expression=="glee" then
        line(-.121,-.023,0,.118,.047) line(.121,-.023,0,.118,.047)
    elseif expression=="sleep" then
        line(-.122,0,0,-.044,.043) line(.122,0,0,-.044,.043)
    elseif expression=="fierce" then
        line(-.127,-.035,.125,.094,.065)
    elseif expression=="star" then
        for j=0,3 do
            local t=j*pi*.5+.785
            line(0,0,.163*sin(t),.163*cos(t),.052)
        end
        line(0,-.195,0,.195,.044)
    else b:oval("#FFFFFF",0,0,0,.102,.192,.047,18,.68) end
end
local expressions={"bright","fierce","glee","sleep","star","ouch"}
local function rig(id)
    local c=cast[id]
    local nodes,parts={},{}
    local materials={{name="shell",detail_px=0,light=1,roughness=.32,specular=.42},{name="blush",detail_px=0,light=0},{name="burn",detail_px=0,light=0}}
    local function node(name,parent,model,mesh,material)
        table.insert(nodes,{name=name,parent=parent,model=model})
        if mesh then table.insert(parts,{name=name,node=name,geometry=mesh,material=material or "shell"}) end
    end
    local function part(key,make)
        return build(c.species..key,function(b) make(b,c) end)
    end
    node("core",nil,nil,part("chest",body))
    node("dome","core",nil,part("helmet",face))
    local cap=part("ear",ear)
    local hand=part("mitt",glove)
    local foot=part("shoe",boot)
    local link=build("piston",piston)
    local blush=build("cheek",function(b) b:oval(pink,0,0,0,.104,.043,.023,12) end)
    local jet=build("flame",function(b)
        b:turn("#FFFCD1",{0,0,0},{0,-1,0},{{0,0},{0,.134},{.16,.132},{.38,.074,"#FFF152"},{.57,0,"#FF7043"}},14)
    end)
    for _,ex in expressions do table.insert(materials,{name=ex,detail_px=0,color=c.led,light=0}) end
    for i,u in sides do
        local tag=tags[i]
        node(tag.."Ear","dome",nil,cap)
        node(tag.."Arm","core",nil,link)
        node(tag.."Hand","core",nil,hand)
        node(tag.."Foot","core",nil,foot)
        node(tag.."Jet",tag.."Foot",nil,jet,"burn")
        node(tag.."Cheek","dome",{x=.511*u,y=-.141,z=.889,yaw=u*.144},blush,"blush")
        node(tag.."Eye","dome")
        for _,ex in expressions do
            node(tag..ex,tag.."Eye",nil,build(ex,function(b) eyes(b,ex) end),ex)
        end
    end
    local function smile(b)
        for _,u in sides do
            local p={0,-.018,0}
            for i=1,4 do
                local q={i*.031*u,-.018+(i*.25)^2*.074,0}
                b:rod("#FFF3D4",p,q,.023,8)
                b:oval("#FFF3D4",q[1],q[2],0,.023,.023,.023,8)
                p=q
            end
        end
    end
    node("mouth","dome",nil,build("grin",smile),"blush")
    local template=Kit.new({nodes=nodes,parts=parts,materials=materials})
    return {actor=template:instance(),history=Kit.history(34),read=template:request({
        parts={"portFoot","starFoot","dome","portHand","starHand"},
        sockets={port={node="portFoot",offset={0,-.34,0}},star={node="starFoot",offset={0,-.34,0}},
            tray={node="portHand",offset={0,.56,0}},glove={node="starHand",offset={0,0,.46}},
            crown={node="dome",offset={0,1,0}}}
    })}
end
local jab=Motion.track({{0,0,0},{3,-.21,-.18},{6,1.17,.112},{9,1.1,.1},{15,.04,0},{19,-.056,0},{24,0,0}},{names={"reach","twist"}})
local toss=Motion.track({{0,0,0},{6,-.52,.65},{9,.55,.17},{13,.62,-.04},{23,0,0},{28,0,0}},{names={"reach","lift"}})
local function act(a,t,show)
    local id=a.id
    if a.stun>0 or a.out>0 then return "ouch" end
    if a.happy>0 and (a.connected or a.action=="") then return id==4 and "star" or "glee" end
    if a.dash>0 and id==3 then return "glee" end
    if a.action~="" or a.dash>0 then return "fierce" end
    if not show and id==2 and t%213<83 then return "sleep" end
    if show then
        local beat=(t+id*33)%210
        if id==1 then return (beat>105 and beat<168) and "glee" or "bright" end
        if id==2 then return beat<150 and "sleep" or "bright" end
        if id==3 then return beat<120 and "glee" or "bright" end
        if id==4 then return beat<145 and "star" or "bright" end
    end
    return "bright"
end
function R.pose(a,t,stage)
    local id=a.id
    if stage and stage.win then
        a=table.clone(a)
        for _,h in {"roll","neck","knee","flop"} do a[h]={x=0} end
        a.action="" a.dash=0 a.flash=0
    end
    local bot=R[id]
    local rate=({.101,.063,.158,.08})[id]
    local wave=sin(t*rate+id)
    local expr=stage and stage.win and "glee" or act(a,t,stage)
    local speed=stage and 0 or math.min(1,math.sqrt(a.vx^2+a.vz^2)/7)
    local tilt=stage and 0 or a.pitch.x
    local bob=wave*(id==3 and .079 or .045)+.045*speed*cos(a.step*2)
    local rise=stage and id==3 and .075*wave or 0
    local hit=expr=="ouch"
    local smile=expr=="glee" or expr=="star"
    local blinks=(t+id*47)%173
    local blink=(blinks<6 and not hit) and .16 or 1
    local j=a.action=="jab" and jab:sample(a.age) or {reach=0,twist=0}
    local lob=a.action=="toss" and toss:sample(a.age) or {reach=0,lift=0}
    local yaw=stage and stage.yaw or a.yaw
    local scale=stage and stage.scale or 1
    local root=stage or a
    local locals={
        core={y=1.075+bob+rise+math.min(0,a.knee.x)*.13+(stage and 0 or .161),
            roll=a.roll.x+j.twist*a.arm,pitch=tilt+.117*speed+j.twist+(stage and 0 or a.tumble)},
        dome={y=.99+.026*wave,z=.008,pitch=-.13-.19*speed+a.neck.x+(expr=="sleep" and .19 or 0),
            yaw=stage and .121*cos(t*.054+id) or .054*wave,
            roll=-a.roll.x*.31+(stage and .115 or .039)*wave+(id==4 and -.1 or 0)},
        mouth={y=-.144,z=.916,roll=(hit or expr=="fierce") and pi or 0,sy=smile and 1.51 or 1,sx=expr=="sleep" and .62 or 1},
    }
    local styles={shell={detail_px=0,emissive=a.flash>2 and .58 or 0},burn={visible=a.out==0}}
    for _,ex in expressions do styles[ex]={visible=ex==expr} end
    for i,u in sides do
        local tag=tags[i]
        local earRoll=(id==3 and (.195+.117*wave) or .197)+a.neck.x*.39
        locals[tag.."Ear"]={x=u*(id==3 and .4 or .61),y=.523,z=-.024,pitch=-.124+a.neck.x*.46,roll=-u*earRoll}
        locals[tag.."Eye"]={x=.339*u+.035*sin(t*.04),y=.063,z=.908,sx=u,sy=blink}
        local stride=u*sin(a.step)*speed
        locals[tag.."Foot"]={x=.343*u,y=-.676+stride*.09+abs(a.knee.x)*.121,z=.018+stride*.187+a.knee.x*.37,
            pitch=.237*stride+a.knee.x+.51*speed,roll=.107*u+u*a.flop.x*.52}
        locals[tag.."Jet"]={y=-.307,sy=(a.dash>0 and 2.1 or .47+speed*.59)+.139*sin(t*.73+i)}
        local carry=u==-1 and a.food>0 and not stage
        local swing=(a.food>0 and 1 or a.arm)==u and j.reach or 0
        local extend=swing+(u==-1 and lob.reach or 0)
        local hx=.957+(carry and .303 or 0)+a.flop.x*.42-extend*.217
        local hy=.013+u*wave*.118+(carry and .21 or 0)+a.flop.x*.307+.135*extend
        local hz=.64+extend-.11*stride
        if u==-1 then hy+=lob.lift end
        if stage then
            if stage.win then hx,hy,hz=1.256,.87+.21*wave,.244
            elseif id==1 then
                if u==1 then hx,hy,hz=.972,.29+.076*wave,1.136 else hy=.12 end
            elseif id==2 then hy=-.252 hz=.39
            elseif id==3 then hx,hy,hz=1.16,.61+wave*.184,.54
            else hx,hy,hz=1.268,.185-u*.371,.36 end
        end
        local ax,ay=hx-.533,hy-.125
        local length=math.sqrt(ax*ax+ay*ay+hz*hz)
        locals[tag.."Arm"]={x=u*.533,y=.125,yaw=math.atan2(ax*u,hz),pitch=-math.asin(ay/length),sz=length}
        locals[tag.."Hand"]={x=u*hx,y=hy,z=hz,sx=u,pitch=(carry and -.3 or -.14)+a.flop.x*.64,
            yaw=-.225*u,roll=.168*u+u*a.flop.x}
    end
    bot.actor:prepare({x=root.x,y=root.y,z=root.z,yaw=yaw,sx=scale,sy=scale,sz=scale},locals,nil,styles)
    bot.snapshot=bot.read(bot.actor)
    bot.points=bot.snapshot.points
    if not stage then
        local cut=bot.generation~=a.generation or a.out>0
        bot.history:push(t,bot.points,cut)
        bot.generation=a.generation
    else bot.history:clear() end
end
function R.warm()
    for i=1,4 do R[i]=rig(i) end
end
return R

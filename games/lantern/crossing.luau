-- One immutable 32 m crossing. Houses use solid colour masses, with the Phase 01
-- roofs, trim and street furniture providing detail. No game entities here.
local G=require("./assets/general/catalogue")
local pi,half=math.pi,math.pi/2
local palettes={
    {"#FFE1A6","#FFAD71","#F9EFC8","#FF6850","#418F8B","pantile","#A8CF80"},
    {"#9FE1CB","#FEEBCB","#88C9D0","#138C92","#EA704D","zinc","#9ECD86"},
    {"#F0BBA5","#FFC68B","#FCEDC9","#DE5348","#466E8F","slate","#B5D883"},
    {"#A3C5DA","#FBE3A8","#FAAD87","#3B7993","#E49640","pantile","#A5CC7B"},
}
local function prepare(id,proxy)
    local scene=G.world()
    local p=palettes[math.ceil(id/2)]
    local function put(key,x,z,y,r,w,h,d,style)
        G.place(scene,key,{x=x,z=z,y=y or 0,yaw=r or 0,sx=w or 1,sy=h or 1,sz=d or 1},
            if type(style)=="string" then {plain=true,color=style} else style)
    end
    local function slab(x,z,y,w,h,d,color)
        put("floor",x,z,y,0,w/2,h/.15,d/2,color)
    end
    slab(0,0,0,32,.16,32,"#55697B")
    for _,a in {-1,1} do
        -- The lane marks survive the distant representation.
        for n=0,2 do
            local q=a*(6.9+n*3.6)
            put("sheet",q,0,.012,0,1.69,1,.13,"#FFE8A2")
            put("sheet",0,q,.012,0,.13,1,1.69,"#FFE8A2")
        end
        if not proxy then
            for n=-3,3 do
                put("sheet",a*4.37,n*.84,.016,0,1.04,1,.38,"#F4ECD1")
                put("sheet",n*.84,a*4.37,.016,0,.38,1,1.04,"#F4ECD1")
            end
        end
    end
    local i=0
    for _,a in {-1,1} do for _,b in {-1,1} do
        i+=1
        local face=-b
        local r=if b>0 then pi else 0
        local ox,oz=10.06*a,10.06*b
        local function lot(key,x,z,y,rot,w,h,d,style)
            put(key,ox+face*x,oz+face*z,.15+(y or 0),r+(rot or 0),w,h,d,style)
        end
        local function box(x,z,y,w,h,d,color)
            lot("wall",x,z,y,0,w/2,h/3,d/.16,color)
        end
        slab(9.8*a,9.8*b,.15,12.4,.17,12.4,"#E6D8BD")
        slab(10.45*a,10.45*b,.17,11,.08,11,p[7])
        local park=(i-1)==id%4
        local shade=if (id+i)%2==0 then p[4] else p[5]
        local function tree(x,z,k)
            lot(if park or i%2==1 then "oak" else "poplar",x,z,.03,0,k,k,k,
                {colors={moss=if i==2 then "#57A363" else "#508953",lime=if id==3 then "#F6B84A" else "#97C75C"}})
            if not proxy then lot("shade-mark",x-.22,z-.16,.052,0,4*k,1,3.6*k,"#173F38A0") end
        end
        tree(-4.28,3.15,.9)
        if park then
            tree(3.5,-3.33,1.28)
            tree(-3.72,-3.83,1.1)
            -- Fountain with a gold finial.
            box(0,0,.03,5.65,.36,4.28,"#FFF0CD")
            box(0,0,.39,5.18,.03,3.83,"#47C9D7")
            lot("column",0,0,.42,0,1.21,.55,1.21,"#F7D59B")
            lot("ball",0,0,2,0,1.48,1.48,1.48,"#FFAF27")
            if not proxy then
                for _,s in {-1,1} do
                    lot("bench",3.87*s,0,.04,-s*half)
                    lot("path",0,s*3.83,.026,half,.836,1,2.3)
                    lot("hedge",s*3.66,4.41,.035,0,1.2,.7,1)
                    for n=0,3 do
                        lot("bush",s*(1.31+n*.94),-5.02,.036,0,.78,.85,.86)
                        lot("tulip",s*(1.18+n*.62),2.74,.03,0,.84,.97,.84)
                        lot("rock",s*(2.38+n*.32),-2.74,.03,0,.44,.46,.44)
                    end
                end
            end
        else
            local h=if (i+id)%3==0 then 3.38 elseif (i+id)%4==0 then 7.16 else 5.95
            local surface=p[1+(i+id)%3]
            box(0,-.66,.03,6.75,h,6.78,surface)
            for _,s in {-1,1} do
                lot("gable",3.31*s,-.66,h,half,1.72,1.01,1,surface)
                lot("roof",0,-.66+s*1.8,h-.18,half*s,1.8,1.13,3.69,{materials={surface=p[6]}})
            end
            lot("cap",0,-.66,h+1.88,half,1.05,1.05,3.74,"#733F35")
            if not proxy then
                lot("chimney",2.17,-1.43,h+.42,0,1,.98,1)
                box(0,-.66,.032,6.82,.44,6.86,shade)
                box(0,-.66,2.92,6.85,.16,6.89,"#FFF1C9")
                lot("door",0,2.87,.046,0,1,.98,1,{colors={leaf=shade}})
                lot("path",0,3.99,.026,half,1.19,1,1.76)
                for _,s in {-1,1} do
                    lot("window",s*2.11,2.78,.87,0,1.27,1,1,{colors={pane="#50788A"}})
                    lot("window",s*3.4,1.04,1.01,s*half,1.54,.89,1,{colors={pane="#73AEBA"}})
                    lot("bush",s*2.17,3.75,.04,0,.95,.67,.84)
                    lot("hedge",s*4.38,-1.98,.03,half,2.25,.87,.97)
                    lot("flower",s*1.23,3.66,.04,0,.98,.98,.98,{colors={petals=shade}})
                    if h>5 then
                        lot("window",s*1.69,2.8,h-2,0,1.15,.92,1)
                        lot("window",s*3.39,-1,h-2,s*half,1.35,.85,1)
                    else
                        lot("barrel",s*3.77,1.58,.04)
                        lot("grass",s*4.19,2.02,.04)
                    end
                end
                for n=-3,3 do
                    lot("awning",n*.89,2.78,2.31,0,.451,1,1,
                        if n%2==0 then shade else "#FFF1CD")
                end
            end
        end
        if not proxy then
            lot("lamp",4.95,5.53,0,0,.89,.9,.89,{colors={globe="#FFCA48",cap="#153C4A"}})
            lot("bench",2.6,5.48)
            lot("bin",1.24,5.51,0,0,.83,.83,.83)
            lot("sign",-1.89,5.47,0,0,.85,.85,.85,{colors={face=shade}})
        end
    end end
    return {scene=scene.scene:prepare(),n=scene.instances,parts=scene.parts}
end
return prepare

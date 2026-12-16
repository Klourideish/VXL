-- Shared cutting chart in the neutral torso coordinates. Copper piping,
-- laid-on ribbons and insignia use the native vector material rasteriser.
local M=require("spatial-material")
local T={}
function T.make(look)
    local id=look.pattern
    local a,b,c,d=table.unpack(look.cloth)
    local layers={{color="#FFFFFF"}}
    local function art(color,path,width,opacity)
        table.insert(layers,{color=color,opacity=opacity or 1,art={{path=path,width=width}}})
    end
    art(a,"M6 5 H378 V378 H6 Z")
    art(b,"M7 5 H377 V40 Q352 95 337 171 L275 90 L192 118 L109 90 L47 171 Q32 95 7 40 Z")
    local line
    if id==1 then
        line="M9 46 L192 138 L375 46"
        art(a,"M8 41 H376 V46 L192 138 L8 46 Z")
        art(c,line,13) art(b,line,8) art(d,line,2)
        art(d,"M7 60 L192 153 L377 60",2)
    elseif id==2 then
        line="M8 209 L375 39"
        art(c,"M8 161 L375 12 V59 L8 229 Z")
        art(d,line,4) art(a,"M8 219 L375 49",6)
        art(b,"M134 60 L192 110 L250 60",10)
    elseif id==3 then
        for i=0,2 do
            line=string.format("M9 %d Q192 %d 375 %d",48+i*16,211+i*17,48+i*16)
            art(if i==1 then c else d,line,if i==1 then 21 else 3)
        end
        art(d,"M192 89 V328",5)
        for i=0,6 do art(c,string.format("M192 %d l11 15 -11 15 -11 -15 Z",141+28*i)) end
    elseif id==4 then
        art(c,"M7 67 L123 120 L155 143 L119 138 L7 99 Z M377 67 L261 120 L229 143 L265 138 L377 99 Z")
        art(d,"M7 110 L126 151 M377 110 L258 151",4)
        art(c,"M154 85 L192 129 L230 85",5)
        art(b,"M192 130 V360",11) art(d,"M192 130 V360",2)
    elseif id==5 then
        art(c,"M48 80 L192 139 L336 80",34)
        art(b,"M48 83 L192 142 L336 83",19)
        art(d,"M48 83 L192 142 L336 83",3)
        art(b,"M192 140 V366",24) art(c,"M192 140 V366",2)
    else
        for i=0,14 do art(b,string.format("M%d 110 l17 233",20+i*23),1.5,.48) end
        art(c,"M8 55 Q122 154 192 113 Q262 154 376 55",27)
        art(d,"M8 59 Q122 158 192 117 Q262 158 376 59",3)
        art(b,"M192 130 V363",6)
    end
    local x,y=if id==2 then 133 else 192,if id==2 then 163 elseif id==1 or id==5 then 142 elseif id==4 then 133 else 119
    local function emblem(radius,fill,rays)
        local path={}
        for i=0,rays*2-1 do
            local u=math.pi*i/rays
            local r=if i%2==0 then radius else radius*.53
            path[i+1]=string.format("%s%.2f %.2f",if i==0 then "M" else "L",x+r*math.sin(u),y-r*math.cos(u))
        end
        art(fill,table.concat(path).." Z")
    end
    emblem(18,b,4) emblem(15,d,4) emblem(8,c,4)
    return M.bake({width=384,height=384,layers=layers})
end
return T

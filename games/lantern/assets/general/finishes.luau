-- One 128 px repeat per pattern, independent tints per placement.
local M=require("spatial-material")
local T={list={},byId={},patterns={},themes={"Original","Plain","Colour","Natural","Industrial","Medieval","Future"}}
local function finish(id,family,color,pattern,roughness)
    local row={id=id,family=family,color="#"..color,pattern=pattern,roughness=roughness or .7}
    table.insert(T.list,row)
    T.byId[id]=row
end
finish("oak","wood","D69654","grain")
finish("maple","wood","F1C892","grain")
finish("joinery","wood","BC7543","panelled")
finish("cooper","wood","B97947","staves")
finish("walnut","wood","87513E","grain")
finish("deck","wood","C98850","plank")
finish("bark","wood","7C4B39","bark")
finish("steel","metal","9EADB4","brush",.35)
finish("iron","metal","344356","brush",.46)
finish("brass","metal","FAB958","brush",.28)
finish("zinc","metal","91ACBA","rib",.4)
finish("hazard","metal","FFB735","stripe")
finish("panel","metal","D2E8EA","panel",.35)
finish("signal","metal","70F5E9","circuit",.27)
finish("granite","stone","999499","fleck")
finish("slate","stone","4C6176","tile")
finish("sandstone","stone","D1AC89","block")
finish("cobble","stone","979299","cobble")
finish("brick","brick","CB644B","brick")
finish("pantile","ceramic","E56A48","shingle")
finish("cement","concrete","BEC1BD","fleck")
finish("chalk","plaster","FFEBCB","lime")
finish("whitewash","plaster","FFF9ED","lime")
finish("lagoon","plastic","219F9A",nil,.36)
finish("poppy","plastic","F45643",nil,.36)
finish("sun","plastic","FFB937",nil,.36)
finish("navy","plastic","253857",nil,.4)
finish("rubber","rubber","25303C","tread")
finish("glass","glass","7EC6DD","glint",.16)
finish("canvas","fabric","E5C39B","weave")
finish("denim","fabric","386896","weave")
finish("linen","fabric","FFF1DB","check")
finish("velvet","fabric","B04558","weave")
finish("porcelain","ceramic","FFF9EF","tile",.23)
finish("clay","ceramic","C35C3B","lime")
finish("kraft","cardboard","CDA16E","tape")
finish("moss","foliage","549855","leaf")
finish("lime","foliage","9AC954","leaf")
finish("court","rubber","FFFFFF","court")
finish("spruce","foliage","237268","leaf")

local function recipe(name,options)
    local opts=options or {}
    local layers={{color=opts.base or "#FFFFFF",roughness=opts.roughness or .66}}
    local function coat(hex,opacity,height,mask,art,emission)
        table.insert(layers,{color=hex,opacity=opacity*(opts.contrast or 1),height=height,mask=mask,art=art,emission=emission})
    end
    local function noise(x,y,opacity,h,kind)
        coat("#48434A",opacity,h,{kind=kind or "noise",scale=x,scaleY=y,octaves=3,low=.28,high=.74})
    end
    local function lines(path,width,opacity,h)
        coat(opts.ink or "#2C2632",opacity,h,nil,{{path=path,width=width}})
    end
    local function grid(x,y,stagger,color)
        local path=""
        for j=0,128,y do
            path..="M0 "..j.."h128 "
            for i=if stagger and j/y%2==1 then x/2 else 0,128,x do path..="M"..i.." "..j.."v"..y.." " end
        end
        if color then coat(color,.8,-.16,nil,{{path=path,width=1.6}})
        else lines(path,1.4,.53,-.18) end
    end
    if name=="panelled" then
        noise(38,3,.26,.1) noise(78,5,.16,.06)
        for _,x in {13,69} do for _,y in {10,71} do
            local path=string.format("M%d %dh46v47h-46Z",x,y)
            lines(path,3,.64,-.22)
            coat("#FFF6D9",.49,.15,nil,{{path=string.format("M%d %dv42h42",x+2,y+2),width=1.9}})
            lines(string.format("M%d %dh34v35h-34Z",x+6,y+6),1,.37,.095)
        end end
    elseif name=="staves" then
        noise(51,3,.34,.12)
        grid(8,128,false)
        coat("#343441",.91,.18,nil,{{path="M0 31H128 M0 97H128",width=7}})
        coat("#FFEFCC",.66,.25,nil,{{path="M0 28H128 M0 94H128",width=1}})
    elseif name=="court" then
        coat("#219D9C",1,0)
        coat("#E47A4B",1,0,nil,{{path="M41 4H87V42H41Z M41 86H87V124H41Z"}})
        coat("#FFFFEE",1,.015,nil,{{width=1.65,path="M5 4H123V124H5Z M5 64H123 M41 4V42H87V4 M41 124V86H87V124 M41 42Q64 64 87 42 M41 86Q64 64 87 86 M49 64C49 51 79 51 79 64C79 77 49 77 49 64Z"}})
    elseif name=="plank" or name=="grain" then
        noise(3,38,.29,.13) noise(6,81,.19,.08)
        lines("M0 37 Q32 37 49 31 T88 31 Q106 37 128 37 M52 36 Q69 28 87 36 Q69 44 52 36 Z M0 95 Q16 89 50 95 T128 95",1.3,.17,.06)
        if name=="plank" then grid(128,32,true) end
    elseif name=="bark" then noise(27,3,.43,.24) noise(64,4,.19,.13)
    elseif name=="brush" then noise(4,110,.2,.02)
    elseif name=="rib" then grid(16,128,false) noise(20,2,.23,.18)
    elseif name=="stripe" then
        local path=""
        for x=-128,128,32 do path..="M"..x.." 0l128 128h16L"..(x+16).." 0Z " end
        lines(path,nil,.97,.045)
    elseif name=="panel" or name=="circuit" then
        lines("M2 13 L13 2 H115 L126 13 V115 L115 126 H13 L2 115 Z M24 9H104 M24 119H104",2,.64,-.23)
        lines("M12 18h2 M114 18h2 M12 110h2 M114 110h2",4,.75,-.25)
        if name=="circuit" then
            lines("M0 64H38L53 49H75L90 64H128 M0 75H38L53 90H75L90 75H128",13,.96,-.08)
            coat("#FFFFFF",1,.04,nil,{{path="M0 64H38L53 49H75L90 64H128",width=4}},1.45)
        end
    elseif name=="brick" or name=="block" then
        noise(19,24,.25,.09) noise(4,8,.19,.12)
        grid(if name=="brick" then 32 else 64,if name=="brick" then 16 else 32,true,if name=="brick" then "#FFF3DA" else nil)
    elseif name=="cobble" then noise(6,7,.42,.35,"cells") noise(28,29,.26,.08)
    elseif name=="tile" then grid(64,64,false) noise(4,4,.09,.13)
    elseif name=="shingle" then
        grid(16,32,true) noise(8,2,.28,.18)
        lines("M0 2h128 M0 34h128 M0 66h128 M0 98h128",3,.3,-.16)
    elseif name=="fleck" or name=="lime" then
        noise(32,33,if name=="lime" then .083 else .28,.12) noise(6,6,.09,.06)
    elseif name=="glint" then
        coat("#6189AB",.52,.01,nil,{{path="M0 0H78L0 87Z M0 103L94 0H105L0 115Z M55 128L128 46V128Z"}})
    elseif name=="weave" or name=="check" then
        noise(64,4,.16,.12) noise(4,64,.19,.1)
        if name=="check" then
            for _,p in {"M32 0V128M96 0V128","M0 32H128M0 96H128"} do coat("#BC3542",.52,.01,nil,{{path=p,width=31}}) end
        end
    elseif name=="tread" then
        local path=""
        for j=-32,128,16 do path..="M0 "..j.."l64 14 64 -14 " end
        lines(path,6,.61,-.27)
    elseif name=="tape" then
        noise(59,61,.16,.06)
        lines("M64 0V128",26,.25,.06)
        lines("M64 0V128 M8 8H120V120H8Z",1.4,.46,-.03)
    elseif name=="leaf" then noise(7,8,.33,.18,"cells") noise(4,5,.24,.1) end
    return {width=128,height=128,seed=opts.seed or 71,relief=opts.relief or 1.5,layers=layers}
end
T.recipe=recipe
function T.prepare(id)
    local p=T.byId[id].pattern
    if p and not T.patterns[p] then T.patterns[p]=M.bake(recipe(p)) end
end
local swaps={
    [3]={"lagoon","sun","navy","poppy","whitewash"},
    [4]={"oak","maple","walnut","moss","canvas"},
    [5]={"zinc","steel","iron","hazard","cement"},
    [6]={"deck","sandstone","walnut","brass","brick"},
    [7]={"panel","whitewash","navy","signal","steel"},
}
function T.resolve(id,theme)
    if not swaps[theme] or id=="glass" then return id end
    local family=T.byId[id].family
    local slot=if id=="iron" or id=="walnut" or id=="navy" or id=="rubber" then 3
        elseif id=="brass" or id=="poppy" or id=="sun" or id=="hazard" then 4
        elseif id=="maple" or id=="whitewash" or id=="chalk" then 2
        elseif family=="stone" or family=="fabric" or family=="concrete" then 5 else 1
    return swaps[theme][slot]
end
return T


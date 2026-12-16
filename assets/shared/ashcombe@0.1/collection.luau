local C=require("spatial-construction")
local S=require("spatial-render")
local M=require("spatial-material")
local P=require("./assets/ashcombe/parts")
local recipes=require("./assets/ashcombe/finishes")
local seat=require("./assets/ashcombe/seating")
local wood=require("./assets/ashcombe/woodwork")
local fittings=require("./assets/ashcombe/fittings")
local textiles=require("./assets/ashcombe/textiles")
local A={}
-- Bounds are nominal widths, heights and depths in metres. +Z is the front.
A.items={
    coffee_table={wood.coffee_table,"woodwork",1.12,.42,.598,{oak="#DEB180"}},
    side_table={wood.side_table,"woodwork",.46,.571,.46,{oak="#AC7855"}},
    tv_cabinet={wood.tv_cabinet,"woodwork",1.6,.54,.4395,{oak="#D7A072"}},
    bookshelf={wood.bookshelf,"woodwork",.945,1.8785,.36,{paint="#708278",oak="#D9B18A"}},
    tv={fittings.tv,"fittings",1.228,.7845,.292,{}},
    floor_lamp={fittings.floor_lamp,"fittings",.442,1.6045,.442,{}},
    table_lamp={fittings.table_lamp,"fittings",.344,.535,.344,{glaze="#387575"}},
    radiator={fittings.radiator,"fittings",1.34,.735,.132,{enamel="#FAF8EE"}},
    curtains={textiles.curtains,"textiles",2.953,2.42434,.26629,{linen="#E7CDA8"}},
    rug={textiles.rug,"textiles",2.486,.0135,1.601,{}},
    sofa={seat.sofa,"seating",2.1495,.90094,.90719,{cloth="#6E9390",accent="#D87D4D"}},
    armchair={seat.armchair,"seating",.794,.96209,.80562,{cloth="#C3754F"}},
}
A.order={"sofa","armchair","coffee_table","side_table","tv_cabinet","bookshelf","tv","floor_lamp","table_lamp","radiator","curtains","rug"}
local stock={}
local types={accent="cloth"}
local settings={kilim={.12,.9},linen={.2,.86},rail={.67,.34},screen={.73,.18},glaze={.9,.21},enamel={.35,.39},shade={.1,.91},brass={.87,.23},paint={.32,.47},oak={.41,.4},cloth={.14,.86},stripe={.15,.86}}
function A.prepare(id,options)
    local item=assert(A.items[id],"Unknown Ashcombe asset "..id)
    local data={id=id,width=item[3],height=item[4],depth=item[5],parts={},triangles=0,vertices=0}
    for _,group in item[1]() do
        local slot,build=group[1],group[2]
        if options and options.omit and options.omit[slot] then continue end
        local key=types[slot] or slot
        local label="assets/cooked/ashcombe/"..id.."-"..slot..".vxc"
        local folder="assets/ashcombe/"
        local mesh,nt,nv=S.prepared_mesh(label,1,"m",{
            folder.."parts.luau",folder..item[2]..".luau"
        },function()
            local d=P.blank()
            build(d)
            local r=C.inspect(d,{check_uv=true})
            assert(r.verified and r.ok,label.." "..(if r.ok then "incomplete" else vxl.json_encode(r.issues[1])))
            return C.mesh(d)
        end)
        local alt=options and options.finishes and options.finishes[slot]
        if not alt and recipes[key] and not stock[key] then stock[key]=recipes[key]() end
        local material=alt or stock[key]
        local handle=if material then M.bind(mesh,material) else mesh
        local spec=settings[key] or {.28,.55}
        local options={light=1,specular=spec[1],roughness=spec[2],color=item[6][slot] or "#FFFFFF"}
        table.insert(data.parts,{slot=slot,finish=if alt then "custom" elseif stock[key] then key else "vertex",
            handle=handle,options=options,triangles=nt,vertices=nv})
        data.triangles+=nt data.vertices+=nv
    end
    return data
end
-- Dimensions are final spans. Height includes the clearance under the curtain hem.
function A.pose(asset,x,y,z,yaw,size)
    local s=size or {}
    local sx=(s.width or asset.width)/asset.width
    local sy=(s.height or asset.height)/asset.height
    local sz=(s.depth or asset.depth)/asset.depth
    assert(sx>0 and sy>0 and sz>0,"Ashcombe dimensions must be positive")
    return {x=x or 0,y=y or 0,z=z or 0,yaw=yaw or 0,sx=sx,sy=sy,sz=sz}
end
function A.draw(asset,pose,tint)
    for _,part in asset.parts do
        local style=part.options
        if tint and tint[part.slot] then
            style=table.clone(style)
            style.color=tint[part.slot]
        end
        S.draw(part.handle,pose,style)
    end
end
return A

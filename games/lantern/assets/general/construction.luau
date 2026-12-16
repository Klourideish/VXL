-- 2 m bay, 3 m storey. Slabs and foundations meet y=0 on top.
return function(asset,part,box,joint,anchor,collider)
    local function stock(id,title,key,mat,w,h,d,below)
        local a=asset(id,title)
        if below then a.origin="top" end
        part(key,"surface",mat,0,if below then -h/2 else h/2,0,w,h,d)
    end
    stock("wall","Wall bay","box","brick",2,3,.16)
    stock("soft-wall","Chamfer wall","chamfer","chalk",2,3,.16)
    stock("parapet","Parapet","box","sandstone",2,.9,.24)
    box("coping","granite",0,.95,0,2,.1,.31)
    stock("partition","Partition","box","whitewash",1,3,.09)
    stock("floor","Floor tile","box","deck",2,.15,2,true)
    asset("sheet","Ground marking").origin="plane"
    part("patch","surface","whitewash",0,0,0,1,1,1)
    asset("shade-mark","Contact shadow").origin="plane"
    part("shadow","surface","navy",0,0,0,1,1,1)
    stock("ceiling","Ceiling panel","box","whitewash",2,.09,2)
    stock("footing","Strip footing","box","cement",2,.55,.48,true)
    stock("pad","Pier footing","chamfer","cement",.82,.36,.82,true)
    stock("beam","Beam","box","oak",2,.22,.18)
    stock("pillar","Square post","box","walnut",.18,3,.18)
    asset("column","Round column")
    part("post","shaft","sandstone",0,1.5,0,.32,.32,2.7,nil,0,math.pi/2)
    for _,y in {.075,2.925} do box("base","chalk",0,y,0,.5,.15,.5) end
    asset("girder","Steel I beam")
    for _,y in {.025,.365} do box("flange","steel",0,y,0,2,.05,.26) end
    box("web","iron",0,.195,0,2,.29,.06)
    asset("elbow","Inside corner")
    part("corner","return","chalk",0,1.5,0,1.067,1.067,3,nil,0,math.pi/2)
    collider(0,1.5,-.453,1.067,3,.16) collider(-.453,1.5,.08,.16,3,.907)
    anchor("endX",.5335,0,-.4535) anchor("endZ",-.4535,0,.5335)
    asset("tee","T junction")
    box("run","brick",0,1.5,0,2,3,.16) box("stub","chalk",0,1.5,.54,.16,3,.92)
    collider(0,1.5,0,2,3,.16) collider(0,1.5,.54,.16,3,.92)
    stock("gable","Gable end","gable","chalk",4,1.82,.16)
    stock("roof","Pitched roof","slope","pantile",2,2,2)
    anchor("ridge",1,2,0) anchor("eave",-1,.18,0)
    stock("cap","Ridge cap","gable","clay",.42,.25,2)
    stock("canopy","Flat canopy","box","zinc",2,.13,1.2)
    box("fascia","iron",0,.018,.63,2,.165,.06)
    stock("ramp","Access ramp","wedge","cement",3,1,2)
    anchor("landing",1.5,1,0)
    stock("stairs","Eight steps","stairs","oak",2,1.5,1.2)
    for i=1,8 do collider(-1+(i-.5)/4,i*.09375,0,.25,i*.1875,1.2) end
    anchor("landing",1,1.5,0)
    asset("deck","Raised platform")
    box("top","deck",0,.93,0,2,.14,2)
    for _,x in {-.86,.86} do for _,z in {-.86,.86} do box("pile","walnut",x,.43,z,.17,.86,.17) end end
    asset("brace","Knee brace")
    part("wedge","strut","walnut",0,.4,0,.8,.8,.14,nil,math.pi)
    asset("truss","Roof truss")
    box("chord","iron",0,.06,0,4,.12,.15)
    for _,s in {-1,1} do box("rafter","oak",s,.55,0,2.23,.125,.15,nil,-s*.464) end
    box("king","iron",0,.54,0,.12,.84,.12)
    stock("splice","Splice plate","chamfer","panel",.45,.28,.04)
    stock("sill","Threshold","chamfer","granite",1.2,.065,.33)
    asset("opening","Doorway bay")
    for _,s in {-1,1} do
        box("face","chalk",s*.8,1.2,0,.4,2.4,.16)
        collider(s*.8,1.2,0,.4,2.4,.16)
    end
    box("face","chalk",0,2.7,0,2,.6,.16) collider(0,2.7,0,2,.6,.16)
    anchor("door",0,0,0)
    asset("window-bay","Window bay")
    for _,s in {-1,1} do
        box("face","chalk",s*.85,1.6,0,.3,1.4,.16)
        collider(s*.85,1.6,0,.3,1.4,.16)
    end
    box("face","chalk",0,.45,0,2,.9,.16) box("face","chalk",0,2.65,0,2,.7,.16)
    collider(0,.45,0,2,.9,.16) collider(0,2.65,0,2,.7,.16)
    anchor("window",0,.9,0)
    stock("curb","Kerb stone","chamfer","cement",2,.16,.26)
    stock("path","Paving slab","box","cobble",2,.06,1)
    asset("dock","Loading dock")
    box("plinth","cement",0,.46,0,2,.92,2) box("edge","hazard",0,.96,0,2,.08,2)
end

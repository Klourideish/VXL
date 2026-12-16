-- Neutral stock. Geometry carries the small colour changes between boards.
-- Draw tints select the actual dye, timber stain or painted colour.
local M=require("spatial-material")
local F={}
local function noise(u,v,seed,low,high,oct)
    return {kind="noise",scale=u,scaleY=v,seed=seed,low=low or .24,high=high or .79,octaves=oct or 2}
end
function F.oak()
    local arcs={}
    for i=0,2 do
        local x=39+i*86
        for k=1,13 do
            local r=2.83*k
            local p={}
            for j=0,24 do
                local a=j*math.pi/12
                local y=44+(6+k*2.62)*math.cos(a)
                local u=x+math.sin(a)*r*(.96+.11*math.sin(a*2)) + 4*math.sin(y*.071+i)+.57*math.cos(y*.33)
                table.insert(p,string.format(if j==0 then "M%.2f %.2f" else "L%.2f %.2f",u,y))
            end
            table.insert(arcs,{path=table.concat(p).."Z",width=.64+k%3*.18})
        end
    end
    return M.bake({name="Quartered honey oak",width=256,height=88,relief=1.6,layers={
        {color="#FAE9D6",roughness=.38},
        {color="#986948",opacity=.49,mask=noise(10,3,28)},
        {color="#A76C3A",opacity=.44,mask=noise(67,4,93,.34,.82)},
        {color="#775239",opacity=.41,art=arcs,mask=noise(5,4,44,.12,.73),height=-.043},
        {color="#795039",opacity=.53,mask=noise(112,16,4,.54,.8),roughness=.54,height=-.061},
        {color="#FFF4DD",opacity=.26,mask=noise(83,13,77,.43,.92)}
    }})
end
local function tweed(stripe)
    local l={{color="#F2EDE5",roughness=.89},
        {color="#A49E94",opacity=.26,mask=noise(8,6,54,.24,.92,3)}}
    if stripe then
        table.insert(l,{color="#355958",opacity=.94,art={{path="M12 -1V130 M116 -1V130",width=7},
            {path="M20 -1V130 M108 -1V130",width=2},{path="M48 -1V130 M80 -1V130",width=1.5}}})
        table.insert(l,{color="#B05934",art={{path="M61 -1V130 M67 -1V130",width=2.3}}})
    end
    for _,axis in {{57,10,7},{11,57,13}} do
        table.insert(l,{color="#6D6962",opacity=.31,mask=noise(axis[1],axis[2],axis[3],.37,.73,1),height=-.042})
    end
    table.insert(l,{color="#FFFAEA",opacity=.37,mask=noise(102,99,37,.44,.83),height=.09})
    return M.bake({name=if stripe then "Selvedge" else "Herring fleck",width=128,height=128,relief=1.8,layers=l})
end
function F.cloth() return tweed(false) end
function F.stripe() return tweed(true) end
function F.vent()
    return M.bake({name="Powder coated vent",width=48,height=12,relief=3,layers={
        {color="#EDE8DC",roughness=.47},
        {color="#4B5251",roughness=.77,height=-.48,art={{path="M7 6H41",width=7}}}
    }})
end
function F.glaze()
    return M.bake({name="Celadon slip",width=64,height=64,relief=1.7,layers={
        {color="#FBF8EB",roughness=.177},
        {color="#70B4A7",opacity=.63,mask=noise(21,2,38),height=.032},
        {color="#35454A",opacity=.47,mask=noise(53,55,7,.65,.82),height=-.06}
    }})
end
function F.screen()
    -- Soft reflected daylight in an idle, smoked panel. Keep lettering off.
    return M.bake({name="Smoked glass",width=128,height=64,layers={
        {color="#141A20",roughness=.23},
        {color="#29323B",opacity=.46,art={{path="M0 64H128V59L0 37Z"}}},
        {color="#343E4B",opacity=.48,art={{path="M-3 25L22 30V66H-3Z M24 30L35 32V66H24Z"}}},
        {color="#C2D3D8",opacity=.075,art={{path="M19 23V65",width=1.3}}}
    }})
end
function F.shade()
    return M.bake({name="Warm linen diffuser",width=96,height=64,relief=.68,layers={
        {color="#F7DEAF",roughness=.94,emission=.24},
        {color="#C3935E",opacity=.41,mask=noise(43,5,34),height=-.14},
        {color="#FFFAE4",opacity=.53,mask=noise(71,57,25),height=.13}
    }})
end
function F.linen()
    return M.bake({name="Natural flax with a woven hem",width=88,height=192,relief=1.2,layers={
        {color="#F9F2E2",roughness=.86},
        {color="#B69165",opacity=.35,mask=noise(36,3,58),height=-.025},
        {color="#795332",opacity=.26,mask=noise(66,108,47),height=-.08},
        {color="#CAA879",opacity=.66,art={{path="M0 6H88 M0 184H88",width=2}}},
        {color="#7E6747",opacity=.57,art={{path="M0 9H88 M0 11H88 M0 182H88",width=1}},height=-.09}
    }})
end
function F.kilim()
    -- Loom coordinates. A stepped lozenge is repeated at three scales.
    local cream,brick,teal,ochre,black="#E9D7AD","#B85F43","#466765","#C08B4B","#3F4644"
    local l={{color=cream,roughness=.9}}
    local function band(c,w,paths)
        local art={}
        for _,path in paths do table.insert(art,{path=path,width=w}) end
        table.insert(l,{color=c,art=art,height=.054})
    end
    local function jewel(x,y,r)
        local p={}
        local x1,y1=0,-4
        for k=1,4 do
            local a,b=if k==1 or k==4 then 1 else -1,if k<=2 then 1 else -1
            for j=1,4 do
                table.insert(p,string.format(if #p==0 then "M%.2f %.2f" else "L%.2f %.2f",x+x1*r,y+y1*r))
                x1+=a
                table.insert(p,string.format("H%.2f",x+x1*r))
                y1+=b
            end
        end
        return table.concat(p).."Z"
    end
    local function rim(c,w,m)
        band(c,w,{string.format("M%d %dH%dV%dH%dZ",m,m,288-m,192-m,m)})
    end
    rim(brick,5,5) rim(teal,2,10) rim(ochre,2,21) rim(black,1,24)
    local border={}
    for i=1,22 do
        for _,y in {15.5,176.5} do table.insert(border,jewel(6+i*12,y,1)) end
    end
    for i=1,12 do
        for _,x in {15.5,272.5} do table.insert(border,jewel(x,18+i*12,1)) end
    end
    band(brick,nil,border)
    local outlines,inner,heart,pips={},{},{},{}
    for _,x in {66,144,222} do
        table.insert(outlines,jewel(x,96,9))
        table.insert(inner,jewel(x,96,6.6))
        table.insert(heart,jewel(x,96,4.4))
        table.insert(pips,jewel(x,96,2.2))
    end
    band(teal,nil,outlines)
    band(brick,nil,{jewel(144,96,9)})
    band(cream,nil,inner)
    band(ochre,nil,heart)
    band(black,nil,pips)
    local ends,dots={},{}
    for i=0,5 do
        for _,y in {43,149} do
            table.insert(ends,jewel(46.5+i*39,y,4.1))
            table.insert(dots,jewel(46.5+i*39,y,1.65))
        end
    end
    band(brick,nil,ends) band(cream,nil,dots)
    local edges,stars={},{}
    for x=27,261,78 do
        for _,y in {66,126} do
            if x>27 and x<261 then
                table.insert(stars,jewel(x,y,5.8))
                table.insert(edges,jewel(x,y,3.5))
            end
        end
    end
    band(black,nil,stars) band(cream,nil,edges)
    band(ochre,1.5,{"M32 34H256 M32 158H256"})
    table.insert(l,{color="#FFEDC8",opacity=.18,mask=noise(8,32,19),height=.017})
    table.insert(l,{color="#653A25",opacity=.24,mask=noise(119,101,51),height=-.121})
    return M.bake({name="Dales wool flatweave",width=288,height=192,relief=1.8,layers=l})
end
return F

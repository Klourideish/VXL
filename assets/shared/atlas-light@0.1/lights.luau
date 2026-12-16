-- Positions in metres. Direction points towards the principal source.
local L={}
local sin,cos=math.sin,math.cos
L.rigs={
    {name="Studio",key="#FFF1DC",sky="#D5E3FF",floor="#F0B8A1",rim="#FFE0B8",fill="#BCDFFF",
        level=1.62,ambient=.53,returnLight=.57,rimPower=1.5,angle=-.71,alt=.46,size=.19,back={"#657780","#2C3741"}},
    {name="Daylight",key="#FFF3CE",sky="#8CC6FF",floor="#DAB67E",rim="#D0F5FF",fill="#99CDFF",
        level=2.24,ambient=.88,returnLight=.58,rimPower=1.85,angle=.83,alt=.84,size=.038,back={"#80B7D4","#DADABF"}},
    {name="Interior",cast={255,231,214},ink={.17,.29,.12},key="#FFA669",sky="#FFBC84",floor="#FD855D",rim="#FFE9A4",fill="#98A9E1",
        level=2.27,ambient=.36,returnLight=.37,rimPower=1.73,angle=-.94,alt=.27,size=.16,back={"#95604F","#3D2930"}},
    {name="Chiaroscuro",cast={248,221,211},ink={.38,.39,.16},key="#FFE6CA",sky="#7979A7",floor="#885D6B",rim="#81B6E9",fill="#ADA8EC",
        level=2.87,ambient=.15,returnLight=.095,rimPower=1.2,angle=1.31,alt=.32,size=.016,back={"#2C303F","#101522"}},
    {name="Nocturne",cast={215,217,255},ink={.012,.46,.17},key="#71DDFF",sky="#9285FB",floor="#ED4595",rim="#FF438F",fill="#BD87FF",
        level=2.43,ambient=.34,returnLight=.57,rimPower=3.4,angle=-1.12,alt=.21,size=.095,back={"#513661","#122239"}},
}
function L.sample(index,phase,swing)
    local rig=L.rigs[index]
    local az=rig.angle+swing+1.25*sin(phase)
    local alt=rig.alt+.15*sin(phase*2)
    return {rig=rig,dir={sin(az)*cos(alt),sin(alt),cos(az)*cos(alt)},angle=az}
end
function L.camera(view,light,style,d,height)
    local r=light.rig
    local axis=light.dir
    local co,si=cos(view.angle),sin(view.angle)
    local cp,sp=cos(view.pitch),sin(view.pitch)
    local x,y,z=si*cp,sp,co*cp
    local range=math.max(1.06,view.span*2.9)
    local o=view.target
    local camera={eye={o[1]+x*range,o[2]+y*range,o[3]+z*range},forward={-x,-y,-z},
        focal=range*height/view.span,near=.02,far=16,wireframe=if view.edges then "#152235A0" else false}
    local soft=d.softness
    if style==3 then
        camera.shading="cel" camera.light_dir=axis camera.light_color=r.key
        camera.light_intensity=(.54+.28*r.level)*d.energy
        return camera
    end
    local center=view.center
    local function lamp(angle,h,color,power,radius)
        return {position={center[1]+1.38*sin(angle),center[2]+h,center[3]+1.38*cos(angle)},
            range=4.85,color=color,intensity=power,shape="sphere",radius=radius,shadow=false}
    end
    -- Keep the off-axis rim continuous even as the key sweeps through
    -- zero. Bias it towards the opposite cheek for side lighting.
    local side=sin(light.angle)
    local rim=light.angle+math.pi-.32*side/math.sqrt(.0144+side*side)
    camera.lights={
        lamp(-light.angle*.63,.16,r.fill,r.returnLight*(.84+.69*soft),.32+.55*soft),
        lamp(rim,.49,r.rim,r.rimPower,.09+soft*.27),
    }
    local fill=(if style==2 then 1.34 else 1)*(.61+soft*.7)
    camera.lighting={profile="balanced",samples=4,exposure=d.energy,sky=r.sky,skyIntensity=fill*r.ambient,
        ground=r.floor,groundIntensity=fill*r.ambient*.64,contact=0,skyVisibility=0,
        sun={direction=axis,color=r.key,intensity=r.level*(if style==2 then .84 else 1),
            radius=math.min(.48,.005+r.size*(.24+1.62*soft))}}
    return camera
end
return L

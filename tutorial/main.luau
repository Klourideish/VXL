-- Tide Run. Thread the three pennants before the light fades.
local V = require("vector-assembly")
local s = state or {x = 640, next = 1, time = 8, phase = "ready"}
local flags = {850, 430, 1040}
local boat
local function prepare()
    boat = V.prepared_assembly("assets/cooked/skiff.vxc", 1, "", {"main.luau"}, function()
        return V.compile({
            {path="M-50 0 L54 0 L31 19 H-33 Z", color="#162E45"},
            {path="M-4 -72 V-7 H-43 Z", color="#FCF1D8"},
            {path="M3 -63 L42 -7 H3 Z", color="#FF6C41"},
        })
    end)
    return true
end

local function update(dt)
    if s.phase ~= "sailing" then
        if vxl.pressed(1,"a") then
            s.x, s.next, s.time, s.phase = 640, 1, 8, "sailing"
        end
        return
    end
    s.time = math.max(0, s.time - dt)
    s.x = math.clamp(s.x + 420 * dt * vxl.axis(1,"x"), 60, 1220)
    if math.abs(s.x - flags[s.next]) <= 22 then
        s.next += 1
        if s.next > #flags then s.phase = "home" end
    end
    if s.time == 0 and s.phase == "sailing" then s.phase = "late" end
end

local function draw()
    vxl.gradient_rect(0,0,1280,720,"#68BABC","#F8D391")
    vxl.circle(950,292,105,"#FFF3C7")
    vxl.rect(0,420,1280,300,"#187787")
    for i=1,42 do
        vxl.rect((i*169 + s.time*20)%1280,438+i*11%151,20+i%4*23,3,"#6EC6B7",1)
    end
    local title = ({ready="TIDE RUN", sailing=string.format("%.1f s",s.time),
                    home="HOME IN TIME", late="TIDE MISSED"})[s.phase]
    vxl.text(title,640,126,54,"#162E45","center")
    local target = flags[s.next]
    if target then
        vxl.rect(target-3,340,6,110,"#162E45")
        vxl.rect(target,340,40,26,"#FF522C")
        vxl.circle(target,450,12,"#FFF3C7")
    end
    vxl.push()
    vxl.translate(s.x,443 + 4*math.sin(s.time*4))
    boat:draw()
    vxl.pop()
    local hint = if s.phase == "sailing" then "Left / Right    |    Reach flag "..s.next.." of 3" else "Z   |   Start a run"
    vxl.text(hint,640,638,28,"#FFF3C7","center")
end
return {state=s, prepare=prepare, update=update, draw=draw}

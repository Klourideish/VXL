--!strict

export type View = {
    x: number, y: number, width: number, height: number,
    center_x: number, center_y: number, zoom: number?, angle: number?,
}

export type Follow = {
    left: number, top: number, right: number, bottom: number,
    dead_x: number?, dead_y: number?, response_x: number?, response_y: number?,
}

local function zoomAt(view: View): number
    local zoom = view.zoom or 1
    assert(zoom > 0 and zoom <= 1000, "camera zoom must be greater than zero and at most 1000")
    return zoom
end

local function draw(view: View, render: () -> ())
    local zoom = zoomAt(view)
    vxl.push()
    local success, result = pcall(function()
        vxl.clip(view.x, view.y, view.width, view.height)
        vxl.translate(view.x + view.width * 0.5, view.y + view.height * 0.5)
        vxl.scale(zoom)
        vxl.rotate(view.angle or 0)
        vxl.translate(-view.center_x, -view.center_y)
        render()
    end)
    vxl.pop()
    if not success then error(result, 2) end
end

local function worldToScreen(view: View, x: number, y: number): (number, number)
    local angle = view.angle or 0
    local zoom = zoomAt(view)
    local dx, dy = x - view.center_x, y - view.center_y
    local cosine, sine = math.cos(angle), math.sin(angle)
    return view.x + view.width * 0.5 + (dx * cosine - dy * sine) * zoom,
        view.y + view.height * 0.5 + (dx * sine + dy * cosine) * zoom
end

local function screenToWorld(view: View, x: number, y: number): (number, number)
    local angle = -(view.angle or 0)
    local zoom = zoomAt(view)
    local dx = (x - view.x - view.width * 0.5) / zoom
    local dy = (y - view.y - view.height * 0.5) / zoom
    local cosine, sine = math.cos(angle), math.sin(angle)
    return view.center_x + dx * cosine - dy * sine, view.center_y + dx * sine + dy * cosine
end

local function halfExtents(view: View): (number, number)
    local angle = view.angle or 0
    local cosine, sine = math.abs(math.cos(angle)), math.abs(math.sin(angle))
    local factor = 0.5 / zoomAt(view)
    return (view.width * cosine + view.height * sine) * factor,
        (view.width * sine + view.height * cosine) * factor
end

local function bounds(view: View): (number, number, number, number)
    local halfX, halfY = halfExtents(view)
    return view.center_x - halfX, view.center_y - halfY,
        view.center_x + halfX, view.center_y + halfY
end

local function trackAxis(center: number, target: number, dt: number, dead: number,
    response: number, minimum: number, maximum: number, half: number): number
    if maximum - minimum <= half * 2 then return (minimum + maximum) * 0.5 end
    local shift = target - center
    local distance = shift - math.clamp(shift, -dead, dead)
    return math.clamp(center + distance * (1 - math.exp(-response * dt)), minimum + half, maximum - half)
end

local function follow(view: View, targetX: number, targetY: number, dt: number, settings: Follow)
    local halfX, halfY = halfExtents(view)
    view.center_x = trackAxis(view.center_x, targetX, dt, settings.dead_x or 0,
        settings.response_x or 8, settings.left, settings.right, halfX)
    view.center_y = trackAxis(view.center_y, targetY, dt, settings.dead_y or 0,
        settings.response_y or 8, settings.top, settings.bottom, halfY)
end

return table.freeze({
    draw = draw,
    world_to_screen = worldToScreen,
    screen_to_world = screenToWorld,
    bounds = bounds,
    follow = follow,
})

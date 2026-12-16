--!strict

export type CameraOptions = {
    x: number, y: number, z: number,
    yaw: number?, pitch: number?, roll: number?,
    viewport_x: number?, viewport_y: number?, width: number, height: number,
    fov_y: number?, near: number?, center_x: number?, center_y: number?,
}

export type Camera = {
    x: number, y: number, z: number,
    right_x: number, right_y: number, right_z: number,
    up_x: number, up_y: number, up_z: number,
    forward_x: number, forward_y: number, forward_z: number,
    viewport_x: number, viewport_y: number, width: number, height: number,
    center_x: number, center_y: number, focal: number, near: number,
    scratch: {number},
}

local function camera(options: CameraOptions, reuse: Camera?): Camera
    local vx, vy = options.viewport_x or 0, options.viewport_y or 0
    local width, height = options.width, options.height
    local near = options.near or 0.5
    local fov = options.fov_y or math.pi / 3
    assert(width > 0 and height > 0 and width < math.huge and height < math.huge,
        "perspective viewport requires positive finite dimensions")
    assert(near > 0 and near < math.huge, "perspective near plane must be positive and finite")
    assert(fov > 0 and fov < math.pi, "perspective vertical field of view must be between zero and pi")

    local yaw, pitch, roll = options.yaw or 0, options.pitch or 0, options.roll or 0
    local sy, cy = math.sin(yaw), math.cos(yaw)
    local sp, cp = math.sin(pitch), math.cos(pitch)
    local sr, cr = math.sin(roll), math.cos(roll)
    local upX, upZ = -sy * sp, -cy * sp

    local view = reuse or ({scratch = {}} :: Camera)
    view.x, view.y, view.z = options.x, options.y, options.z
    view.right_x, view.right_y, view.right_z = cy * cr + upX * sr, cp * sr, -sy * cr + upZ * sr
    view.up_x, view.up_y, view.up_z = upX * cr - cy * sr, cp * cr, upZ * cr + sy * sr
    view.forward_x, view.forward_y, view.forward_z = sy * cp, sp, cy * cp
    view.viewport_x, view.viewport_y, view.width, view.height = vx, vy, width, height
    view.center_x, view.center_y = options.center_x or vx + width * 0.5, options.center_y or vy + height * 0.5
    view.focal, view.near = height * 0.5 / math.tan(fov * 0.5), near
    return view
end

local function toCamera(view: Camera, x: number, y: number, z: number): (number, number, number)
    local dx, dy, dz = x - view.x, y - view.y, z - view.z
    return dx * view.right_x + dy * view.right_y + dz * view.right_z,
        dx * view.up_x + dy * view.up_y + dz * view.up_z,
        dx * view.forward_x + dy * view.forward_y + dz * view.forward_z
end

local function toWorld(view: Camera, x: number, y: number, z: number): (number, number, number)
    return view.x + x * view.right_x + y * view.up_x + z * view.forward_x,
        view.y + x * view.right_y + y * view.up_y + z * view.forward_y,
        view.z + x * view.right_z + y * view.up_z + z * view.forward_z
end

local function projectCamera(view: Camera, x: number, y: number, z: number): (number?, number?, number)
    if z < view.near then return nil, nil, z end
    local scale = view.focal / z
    return view.center_x + x * scale, view.center_y - y * scale, z
end

local function project(view: Camera, x: number, y: number, z: number): (number?, number?, number)
    return projectCamera(view, toCamera(view, x, y, z))
end

local function screenRay(view: Camera, x: number, y: number): (number, number, number)
    local cx, cy = (x - view.center_x) / view.focal, (view.center_y - y) / view.focal
    local normalize = 1 / math.sqrt(cx * cx + cy * cy + 1)
    return (cx * view.right_x + cy * view.up_x + view.forward_x) * normalize,
        (cx * view.right_y + cy * view.up_y + view.forward_y) * normalize,
        (cx * view.right_z + cy * view.up_z + view.forward_z) * normalize
end

local function clipSegment(view: Camera, x1: number, y1: number, z1: number, x2: number, y2: number, z2: number):
    (number?, number?, number?, number?, number?, number?)
    local near = view.near
    if z1 < near then
        if z2 < near then return nil, nil, nil, nil, nil, nil end
        local t = (near - z1) / (z2 - z1)
        return x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, near, x2, y2, z2
    elseif z2 < near then
        local t = (near - z2) / (z1 - z2)
        return x1, y1, z1, x2 + (x1 - x2) * t, y2 + (y1 - y2) * t, near
    end
    return x1, y1, z1, x2, y2, z2
end

-- Clip one edge of the screen rectangle, using alternate output buffers.
local function clipEdge(input: {number}, output: {number}, axis: number, boundary: number, sign: number)
    table.clear(output)
    local n = #input
    if n == 0 then return end
    local lastX, lastY = input[n - 1], input[n]
    local lastGap = (input[n - 2 + axis] - boundary) * sign
    local count = 0
    for i = 1, n, 2 do
        local x, y = input[i], input[i + 1]
        local gap = (input[i - 1 + axis] - boundary) * sign
        if (lastGap < 0) ~= (gap < 0) and lastGap ~= 0 and gap ~= 0 then
            local t = lastGap / (lastGap - gap)
            output[count + 1] = if axis == 1 then boundary else lastX + (x - lastX) * t
            output[count + 2] = if axis == 2 then boundary else lastY + (y - lastY) * t
            count += 2
        end
        if gap >= 0 then
            output[count + 1], output[count + 2] = x, y
            count += 2
        end
        lastX, lastY, lastGap = x, y, gap
    end
end

local function projectPolygon(view: Camera, vertices: {number}, output: {number}): number?
    local n = #vertices
    assert(n >= 9 and n % 3 == 0 and vertices ~= output, "perspective polygon requires distinct arrays and flat x,y,z triples")
    table.clear(output)

    local near, focal, ox, oy = view.near, view.focal, view.center_x, view.center_y
    local lastX, lastY, lastZ = vertices[n - 2], vertices[n - 1], vertices[n]
    local depth, count = 0, 0
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    for i = 1, n, 3 do
        local x, y, z = vertices[i], vertices[i + 1], vertices[i + 2]
        if (lastZ < near) ~= (z < near) and lastZ ~= near and z ~= near then
            local t, scale = (near - lastZ) / (z - lastZ), focal / near
            local sx = ox + (lastX + (x - lastX) * t) * scale
            local sy = oy - (lastY + (y - lastY) * t) * scale
            output[count + 1], output[count + 2] = sx, sy
            minX, minY = math.min(minX, sx), math.min(minY, sy)
            maxX, maxY = math.max(maxX, sx), math.max(maxY, sy)
            depth, count = depth + near, count + 2
        end
        if z >= near then
            local scale = focal / z
            local sx, sy = ox + x * scale, oy - y * scale
            output[count + 1], output[count + 2] = sx, sy
            minX, minY = math.min(minX, sx), math.min(minY, sy)
            maxX, maxY = math.max(maxX, sx), math.max(maxY, sy)
            depth, count = depth + z, count + 2
        end
        lastX, lastY, lastZ = x, y, z
    end

    local left, top = view.viewport_x, view.viewport_y
    local right, bottom = left + view.width, top + view.height
    if count < 6 or maxX <= left or minX >= right or maxY <= top or minY >= bottom then
        table.clear(output)
        return nil
    end

    local source, target = output, view.scratch
    if minX < left then
        clipEdge(source, target, 1, left, 1)
        source, target = target, source
    end
    if maxX > right then
        clipEdge(source, target, 1, right, -1)
        source, target = target, source
    end
    if minY < top then
        clipEdge(source, target, 2, top, 1)
        source, target = target, source
    end
    if maxY > bottom then
        clipEdge(source, target, 2, bottom, -1)
        source = target
    end
    if #source < 6 then
        table.clear(output)
        return nil
    end
    if source ~= output then
        table.clear(output)
        table.move(source, 1, #source, 1, output)
    end
    return depth * 2 / count
end

return table.freeze({
    camera = camera,
    to_camera = toCamera,
    to_world = toWorld,
    project = project,
    project_camera = projectCamera,
    project_polygon = projectPolygon,
    clip_segment = clipSegment,
    screen_ray = screenRay,
})
